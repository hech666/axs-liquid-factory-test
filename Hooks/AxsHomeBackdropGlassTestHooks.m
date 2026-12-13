#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

/* Each (class, selector) owns its saved IMP and replacement block. Never resolve
   an original by object_getClass(self): an override calling super would recurse. */
typedef struct {
    const char *className;
    const char *selectorName;
    BOOL rootScan;
    Class ownerClass;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
} AxsHomeBackdropGlassTestHookSlot;
#define AxsHomeBackdropGlassTestHostSlots(name) \
    {name,"layoutSubviews",NO,Nil,NULL,NULL,NULL,NO}, \
    {name,"didMoveToWindow",NO,Nil,NULL,NULL,NULL,NO}, \
    {name,"didMoveToSuperview",NO,Nil,NULL,NULL,NULL,NO}, \
    {name,"traitCollectionDidChange:",NO,Nil,NULL,NULL,NULL,NO}
static AxsHomeBackdropGlassTestHookSlot AxsHomeBackdropGlassTestHookSlots[] = {
    AxsHomeBackdropGlassTestHostSlots("MTMaterialView"),
    AxsHomeBackdropGlassTestHostSlots("UIVisualEffectView"),
    {"SBDockView","layoutSubviews",YES,Nil,NULL,NULL,NULL,NO},
    {"SBFloatingDockPlatterView","layoutSubviews",YES,Nil,NULL,NULL,NULL,NO},
    {"CSQuickActionsButton","layoutSubviews",YES,Nil,NULL,NULL,NULL,NO},
    {"NCNotificationShortLookView","layoutSubviews",YES,Nil,NULL,NULL,NULL,NO},
    {"NCNotificationListView","layoutSubviews",YES,Nil,NULL,NULL,NULL,NO},
    {"SBFolderScrollAccessoryView","layoutSubviews",YES,Nil,NULL,NULL,NULL,NO}
};
#undef AxsHomeBackdropGlassTestHostSlots
static const NSUInteger AxsHomeBackdropGlassTestHookCount =
    sizeof(AxsHomeBackdropGlassTestHookSlots)/sizeof(AxsHomeBackdropGlassTestHookSlots[0]);
static const NSUInteger AxsHomeBackdropGlassTestRootScanBudget = 96;
static const NSUInteger AxsHomeBackdropGlassTestMaximumInstallEvents = 10;
static NSUInteger AxsHomeBackdropGlassTestInstallAttempts;
static BOOL AxsHomeBackdropGlassTestScannedExistingHosts;
static BOOL AxsHomeBackdropGlassTestInstallQueued;
static __thread BOOL AxsHomeBackdropGlassTestReconciling;
static NSMutableArray *AxsHomeBackdropGlassTestInstallObservers;

static BOOL AxsHomeBackdropGlassTestIsUIViewClass(Class cls) {
    for (Class c=cls;c;c=class_getSuperclass(c)) if (c==UIView.class) return YES;
    return NO;
}
static void AxsHomeBackdropGlassTestAfterOriginal(UIView *view, Class owner, BOOL rootScan) {
    if (!NSThread.isMainThread) {
        __weak UIView *weakView=view;
        dispatch_async(dispatch_get_main_queue(),^{
            UIView *strongView=weakView;
            if (strongView) AxsHomeBackdropGlassTestAfterOriginal(strongView,owner,rootScan);
        });
        return;
    }
    if (AxsHomeBackdropGlassTestReconciling || !view) return;
    /* Only the two exact material/effect classes are direct hosts. The six
       known root classes may have subclasses, but never authorize new routes. */
    /* Hooks installed on a base class also run for legitimate runtime subclasses;
       route matching below, not isa equality, decides whether to touch them. */
    if (!rootScan && owner && ![view isKindOfClass:owner]) return;
    AxsHomeBackdropGlassTestReconciling=YES;
    @try {
        if (rootScan) AxsHomeBackdropGlassTestReconcileSubtree(view,AxsHomeBackdropGlassTestRootScanBudget);
        else if (!view.window) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(view);
        else AxsHomeBackdropGlassTestReconcileDockMaterial(view);
    } @finally {
        AxsHomeBackdropGlassTestReconciling=NO;
    }
}
static IMP AxsHomeBackdropGlassTestUnwrapInheritedIMP(IMP candidate,SEL selector) {
    /* A child inheriting one of our replacements should save that replacement's
       native original, not call a wrapper which dynamically resolves itself. */
    for (NSUInteger depth=0;depth<AxsHomeBackdropGlassTestHookCount;++depth) {
        BOOL changed=NO;
        for (NSUInteger i=0;i<AxsHomeBackdropGlassTestHookCount;++i) {
            AxsHomeBackdropGlassTestHookSlot *prior=&AxsHomeBackdropGlassTestHookSlots[i];
            if (prior->installed && prior->selector==selector && prior->replacement==candidate) {
                candidate=prior->original; changed=YES; break;
            }
        }
        if (!changed) return candidate;
    }
    return NULL;
}
static BOOL AxsHomeBackdropGlassTestInstallMethod(AxsHomeBackdropGlassTestHookSlot *slot) {
    if (slot->installed) return YES;
    Class cls=objc_getClass(slot->className);
    if (!cls || !AxsHomeBackdropGlassTestIsUIViewClass(cls)) return NO;
    SEL selector=sel_registerName(slot->selectorName);
    Method method=class_getInstanceMethod(cls,selector);
    if (!method) return NO;
    BOOL trait=selector==@selector(traitCollectionDidChange:);
    char result[16]={0}, argument[16]={0};
    method_getReturnType(method,result,sizeof(result));
    if (result[0]!='v' || method_getNumberOfArguments(method)!=(trait?3:2)) return NO;
    if (trait) {
        method_getArgumentType(method,2,argument,sizeof(argument));
        if (argument[0]!='@') return NO;
    }
    IMP prior=AxsHomeBackdropGlassTestUnwrapInheritedIMP(method_getImplementation(method),selector);
    const char *types=method_getTypeEncoding(method);
    if (!prior || !types) return NO;
    slot->ownerClass=cls; slot->selector=selector; slot->original=prior;
    IMP replacement;
    if (trait) replacement=imp_implementationWithBlock(^(__unsafe_unretained UIView *view,UITraitCollection *previous) {
        ((void(*)(id,SEL,UITraitCollection *))slot->original)(view,slot->selector,previous);
        AxsHomeBackdropGlassTestAfterOriginal(view,slot->ownerClass,slot->rootScan);
    });
    else replacement=imp_implementationWithBlock(^(__unsafe_unretained UIView *view) {
        ((void(*)(id,SEL))slot->original)(view,slot->selector);
        AxsHomeBackdropGlassTestAfterOriginal(view,slot->ownerClass,slot->rootScan);
    });
    if (!replacement) return NO;
    slot->replacement=replacement;
    /* class_addMethod materializes an inherited method on THIS class. Never
       method_setImplementation on the Method returned from a superclass. */
    if (!class_addMethod(cls,selector,replacement,types)) {
        IMP actual=class_replaceMethod(cls,selector,replacement,types);
        if (actual && actual!=replacement)
            slot->original=AxsHomeBackdropGlassTestUnwrapInheritedIMP(actual,selector) ?: prior;
    }
    slot->installed=YES;
    return YES;
}

static void AxsHomeBackdropGlassTestInitialScanIfReady(void) {
    if (AxsHomeBackdropGlassTestScannedExistingHosts) return;
    BOOL hostReady=NO;
    for (NSUInteger i=0;i<8;++i) if (AxsHomeBackdropGlassTestHookSlots[i].installed) hostReady=YES;
    if (!hostReady) return;
    BOOL hasWindow=NO;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:UIWindowScene.class] && ((UIWindowScene *)scene).windows.count) {
            hasWindow=YES; break;
        }
    }
    if (!hasWindow) return;
    AxsHomeBackdropGlassTestScannedExistingHosts=YES;
    (void)AxsHomeBackdropGlassTestScanDockMaterials(objc_getClass("MTMaterialView") ?: UIVisualEffectView.class);
}
static void AxsHomeBackdropGlassTestTryInstall(void) {
    NSCAssert(NSThread.isMainThread,@"Install only on main thread");
    BOOL complete=YES;
    for (NSUInteger i=0;i<AxsHomeBackdropGlassTestHookCount;++i)
        if (!AxsHomeBackdropGlassTestHookSlots[i].installed) complete=NO;
    if (!complete && AxsHomeBackdropGlassTestInstallAttempts<AxsHomeBackdropGlassTestMaximumInstallEvents) {
        ++AxsHomeBackdropGlassTestInstallAttempts;
        for (NSUInteger i=0;i<AxsHomeBackdropGlassTestHookCount;++i)
            AxsHomeBackdropGlassTestInstallMethod(&AxsHomeBackdropGlassTestHookSlots[i]);
    }
    AxsHomeBackdropGlassTestInitialScanIfReady();
}
static void AxsHomeBackdropGlassTestQueueInstallEvent(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        if (AxsHomeBackdropGlassTestInstallQueued) return;
        AxsHomeBackdropGlassTestInstallQueued=YES;
        dispatch_async(dispatch_get_main_queue(),^{
            AxsHomeBackdropGlassTestInstallQueued=NO;
            AxsHomeBackdropGlassTestTryInstall();
        });
    });
}
__attribute__((constructor)) static void AxsHomeBackdropGlassTestInitialize(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        AxsHomeBackdropGlassTestStartPreferenceObserver();
        AxsHomeBackdropGlassTestInstallObservers=[NSMutableArray array];
        for (NSNotificationName event in @[UIApplicationDidFinishLaunchingNotification,
             UIApplicationDidBecomeActiveNotification,NSBundleDidLoadNotification]) {
            id token=[NSNotificationCenter.defaultCenter addObserverForName:event object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    AxsHomeBackdropGlassTestQueueInstallEvent();
                }];
            [AxsHomeBackdropGlassTestInstallObservers addObject:token];
        }
        /* Initial install plus real launch/activation/bundle-load events only.
           Missing classes do not schedule a half-second retry or a frame timer. */
        AxsHomeBackdropGlassTestTryInstall();
    });
}

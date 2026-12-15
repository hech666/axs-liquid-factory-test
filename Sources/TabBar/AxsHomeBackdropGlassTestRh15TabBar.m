#import "AxsHomeBackdropGlassTestRh15TabBar.h"
#import "AxsHomeBackdropGlassTestRh23TabBarContent.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <objc/runtime.h>

@interface AxsHomeBackdropGlassTestRh23TabBarChildJournal : NSObject
@property(nonatomic,strong) UIView *view;
@property(nonatomic) BOOL originalHidden;
@end
@implementation AxsHomeBackdropGlassTestRh23TabBarChildJournal @end
@interface AxsHomeBackdropGlassTestRh23TabBarHostState : NSObject
@property(nonatomic,strong) AxsHomeBackdropGlassTestRh23TabBarView *port;
@property(nonatomic,strong) UIColor *savedColor;
@property(nonatomic,strong) UIColor *writtenColor;
@property(nonatomic) BOOL savedBackground;
@property(nonatomic) BOOL reconciling;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestRh23TabBarChildJournal *> *children;
@end
@implementation AxsHomeBackdropGlassTestRh23TabBarHostState
- (instancetype)init { if ((self=[super init])) _children=[NSMutableArray array]; return self; }
@end
static unsigned char AxsHomeBackdropGlassTestRh23TabBarStateKey;
static IMP AxsHomeBackdropGlassTestRh23TabBarOriginalLayout, AxsHomeBackdropGlassTestRh23TabBarOriginalPoint, AxsHomeBackdropGlassTestRh23TabBarOriginalHit;
static IMP AxsHomeBackdropGlassTestRh23TabBarLayoutHook, AxsHomeBackdropGlassTestRh23TabBarHookedPoint, AxsHomeBackdropGlassTestRh23TabBarHookedHit;
static Method AxsHomeBackdropGlassTestRh23TabBarLayoutMethod, AxsHomeBackdropGlassTestRh23TabBarPointMethod, AxsHomeBackdropGlassTestRh23TabBarHitMethod;
static NSHashTable<UITabBar *> *AxsHomeBackdropGlassTestRh23TabBarHosts;
static id AxsHomeBackdropGlassTestRh23TabBarPreferenceObserver;
static BOOL AxsHomeBackdropGlassTestRh23TabBarInstalled;

static BOOL AxsHomeBackdropGlassTestRh23TabBarExcluded(void) {
    NSString *identifier=NSBundle.mainBundle.bundleIdentifier;
    for (NSString *name in @[@"com.tencent.xin",@"com.xingin.discover"])
        if ([identifier isEqualToString:name] || [identifier hasPrefix:[name stringByAppendingString:@"."]]) return YES;
    return NO;
}
static AxsHomeBackdropGlassTestRh23TabBarHostState *AxsHomeBackdropGlassTestRh23TabBarState(UITabBar *bar,BOOL create) {
    AxsHomeBackdropGlassTestRh23TabBarHostState *state=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarStateKey);
    if (!state && create) {
        state=[AxsHomeBackdropGlassTestRh23TabBarHostState new];
        objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestRh23TabBarHosts addObject:bar];
    }
    return state;
}
static UITabBarController *AxsHomeBackdropGlassTestRh23TabBarOwner(UITabBar *bar) {
    for (UIResponder *cursor=bar.nextResponder;cursor;cursor=cursor.nextResponder)
        if ([cursor isKindOfClass:UITabBarController.class] && ((UITabBarController *)cursor).tabBar==bar) return (id)cursor;
    return nil;
}
UITabBarController *AxsHomeBackdropGlassTestRh23TabBarControllerForBar(UITabBar *bar) { return AxsHomeBackdropGlassTestRh23TabBarOwner(bar); }
UIView *AxsHomeBackdropGlassTestRh23TabBarPortForBar(UITabBar *bar) { return AxsHomeBackdropGlassTestRh23TabBarState(bar,NO).port; }
static void AxsHomeBackdropGlassTestRh23TabBarRestoreChildren(AxsHomeBackdropGlassTestRh23TabBarHostState *state) {
    for (AxsHomeBackdropGlassTestRh23TabBarChildJournal *entry in state.children)
        if (entry.view.hidden) entry.view.hidden=entry.originalHidden;
    [state.children removeAllObjects];
}
static void AxsHomeBackdropGlassTestRh23TabBarRestore(UITabBar *bar,AxsHomeBackdropGlassTestRh23TabBarHostState *state,BOOL remove,BOOL restoreColor) {
    if (!state) return;
    state.port.hidden=YES;
    AxsHomeBackdropGlassTestRh23TabBarResetTracking(bar);
    AxsHomeBackdropGlassTestRh23TabBarRestoreChildren(state);
    if (restoreColor && state.savedBackground && bar &&
        (bar.backgroundColor==state.writtenColor || [bar.backgroundColor isEqual:state.writtenColor]))
        bar.backgroundColor=state.savedColor;
    state.savedBackground=NO; state.savedColor=nil; state.writtenColor=nil;
    if (remove) { [state.port removeFromSuperview]; state.port=nil; }
}
static BOOL AxsHomeBackdropGlassTestRh23TabBarEligible(UITabBar *bar,UITabBarController *owner) {
    if (!bar || !owner || AxsHomeBackdropGlassTestRh23TabBarExcluded()) return NO;
    Class actual=object_getClass(bar);
    if (class_getMethodImplementation(actual,@selector(pointInside:withEvent:))!=AxsHomeBackdropGlassTestRh23TabBarHookedPoint ||
        class_getMethodImplementation(actual,@selector(hitTest:withEvent:))!=AxsHomeBackdropGlassTestRh23TabBarHookedHit) return NO;
    NSArray<UITabBarItem *> *items=bar.items?:@[]; NSArray<UIViewController *> *controllers=owner.viewControllers?:@[];
    if (items.count<2 || items.count>5 || controllers.count!=items.count) return NO;
    Class button=NSClassFromString(@"UITabBarButton"),background=NSClassFromString(@"_UIBarBackground");
    if (!button || !background) return NO;
    NSUInteger count=0; BOOL hasBackground=NO;
    for (UIView *child in bar.subviews) {
        if ([child isKindOfClass:AxsHomeBackdropGlassTestRh23TabBarView.class]) continue;
        if (object_getClass(child)==button) { count++; continue; }
        if ([child isKindOfClass:background]) { hasBackground=YES; continue; }
        return NO;
    }
    if (count!=items.count || !hasBackground) return NO;
    for (NSUInteger i=0;i<items.count;i++) if (controllers[i].tabBarItem!=items[i]) return NO;
    return YES;
}
static AxsHomeBackdropGlassTestRh23TabBarChildJournal *AxsHomeBackdropGlassTestRh23TabBarJournal(AxsHomeBackdropGlassTestRh23TabBarHostState *state,UIView *view) {
    for (AxsHomeBackdropGlassTestRh23TabBarChildJournal *entry in state.children) if (entry.view==view) return entry;
    AxsHomeBackdropGlassTestRh23TabBarChildJournal *entry=[AxsHomeBackdropGlassTestRh23TabBarChildJournal new];
    entry.view=view; entry.originalHidden=view.hidden; [state.children addObject:entry]; return entry;
}
static void AxsHomeBackdropGlassTestRh23TabBarReconcileOne(UITabBar *bar) {
    if (!bar || !NSThread.isMainThread || !AxsHomeBackdropGlassTestRh23TabBarInstalled) return;
    AxsHomeBackdropGlassTestRh23TabBarHostState *state=AxsHomeBackdropGlassTestRh23TabBarState(bar,YES);
    if (state.reconciling) return;
    state.reconciling=YES;
    @try {
        UITabBarController *owner=AxsHomeBackdropGlassTestRh23TabBarOwner(bar);
        if (!AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled") || !owner ||
            !AxsHomeBackdropGlassTestRh23TabBarEligible(bar,owner)) {
            AxsHomeBackdropGlassTestRh23TabBarRestore(bar,state,YES,YES); return;
        }
        AxsHomeBackdropGlassTestRh23TabBarView *port=state.port;
        if (!port) {
            for (UIView *child in bar.subviews) if ([child isKindOfClass:AxsHomeBackdropGlassTestRh23TabBarView.class]) return;
            port=[[AxsHomeBackdropGlassTestRh23TabBarView alloc] initWithFrame:bar.bounds]; state.port=port;
        }
        [port AxsHomeBackdropGlassTestRh23TabBarSetController:owner];
        port.frame=bar.bounds;
        NSArray<UIView *> *controls=AxsHomeBackdropGlassTestRh23TabBarCreateContentControls(owner);
        AxsHomeBackdropGlassTestRh23TabBarUpdateContentControls(controls,owner);
        [port AxsHomeBackdropGlassTestRh23TabBarSetContentControls:controls];
        [port AxsHomeBackdropGlassTestRh23TabBarSynchronize];
        NSError *error=[port AxsHomeBackdropGlassTestRh23TabBarRenderError];
        if (error) { NSLog(@"[RH23 TabBar] Native renderer not ready; retaining native tab bar: %@",error); AxsHomeBackdropGlassTestRh23TabBarRestore(bar,state,YES,YES); return; }

        // The real two-surface CA/backdrop/mesh readiness check occurs before
        // any native content, background color, or hit testing is changed.
        if (!state.savedBackground) { state.savedColor=bar.backgroundColor; state.writtenColor=UIColor.clearColor; state.savedBackground=YES; }
        bar.backgroundColor=state.writtenColor;
        if (port.superview!=bar) [bar insertSubview:port atIndex:0];
        port.frame=bar.bounds; port.hidden=NO;
        Class button=NSClassFromString(@"UITabBarButton"),background=NSClassFromString(@"_UIBarBackground");
        for (UIView *child in bar.subviews) if ((button && [child isKindOfClass:button]) || (background && [child isKindOfClass:background])) {
            AxsHomeBackdropGlassTestRh23TabBarJournal(state,child);
            child.hidden=YES;
        }
        [port AxsHomeBackdropGlassTestRh23TabBarSynchronize];
        error=[port AxsHomeBackdropGlassTestRh23TabBarRenderError];
        if (error) { NSLog(@"[RH23 TabBar] Post-attach native readiness failed: %@",error); AxsHomeBackdropGlassTestRh23TabBarRestore(bar,state,YES,YES); return; }
        [port layoutIfNeeded];
    } @catch (NSException *exception) {
        NSLog(@"[RH23 TabBar] Reconcile exception; restoring native tab bar: %@",exception.reason);
        AxsHomeBackdropGlassTestRh23TabBarRestore(bar,state,YES,YES);
    } @finally { state.reconciling=NO; }
}
void AxsHomeBackdropGlassTestRh23TabBarReconcile(UITabBar *bar) {
    NSCAssert(NSThread.isMainThread,@"TabBar reconciliation requires main thread");
    if (bar) { AxsHomeBackdropGlassTestRh23TabBarReconcileOne(bar); return; }
    for (UITabBar *host in AxsHomeBackdropGlassTestRh23TabBarHosts.allObjects) AxsHomeBackdropGlassTestRh23TabBarReconcileOne(host);
}
void AxsHomeBackdropGlassTestRh23TabBarInstall(void) {
    NSCAssert(NSThread.isMainThread,@"TabBar hooks require main thread");
    if (AxsHomeBackdropGlassTestRh23TabBarInstalled || AxsHomeBackdropGlassTestRh23TabBarExcluded()) return;
    AxsHomeBackdropGlassTestUIKitStartPreferences();
    Class cls=UITabBar.class;
    SEL layout=@selector(layoutSubviews),point=@selector(pointInside:withEvent:),hit=@selector(hitTest:withEvent:);
    Method lm=class_getInstanceMethod(cls,layout),pm=class_getInstanceMethod(cls,point),hm=class_getInstanceMethod(cls,hit);
    if (!lm || !pm || !hm) return;
    AxsHomeBackdropGlassTestRh23TabBarOriginalLayout=method_getImplementation(lm);
    AxsHomeBackdropGlassTestRh23TabBarOriginalPoint=method_getImplementation(pm);
    AxsHomeBackdropGlassTestRh23TabBarOriginalHit=method_getImplementation(hm);
    AxsHomeBackdropGlassTestRh23TabBarHosts=[NSHashTable weakObjectsHashTable];
    IMP layoutHook=imp_implementationWithBlock(^(UITabBar *bar) {
        ((void(*)(id,SEL))AxsHomeBackdropGlassTestRh23TabBarOriginalLayout)(bar,layout);
        AxsHomeBackdropGlassTestRh23TabBarReconcileOne(bar);
    });
    AxsHomeBackdropGlassTestRh23TabBarHookedPoint=imp_implementationWithBlock(^BOOL(UITabBar *bar,CGPoint p,UIEvent *event) {
        AxsHomeBackdropGlassTestRh23TabBarView *port=AxsHomeBackdropGlassTestRh23TabBarState(bar,NO).port;
        if (port && !port.hidden && [port pointInside:[bar convertPoint:p toView:port] withEvent:event]) return YES;
        return ((BOOL(*)(id,SEL,CGPoint,id))AxsHomeBackdropGlassTestRh23TabBarOriginalPoint)(bar,point,p,event);
    });
    AxsHomeBackdropGlassTestRh23TabBarHookedHit=imp_implementationWithBlock(^UIView *(UITabBar *bar,CGPoint p,UIEvent *event) {
        UIView *prior=((id(*)(id,SEL,CGPoint,id))AxsHomeBackdropGlassTestRh23TabBarOriginalHit)(bar,hit,p,event);
        AxsHomeBackdropGlassTestRh23TabBarView *port=AxsHomeBackdropGlassTestRh23TabBarState(bar,NO).port;
        if (!port || (prior && prior!=bar && ![prior isDescendantOfView:port]) || port.hidden || bar.hidden ||
            bar.alpha<0.01 || !bar.userInteractionEnabled) return prior;
        UIView *result=[port hitTest:[bar convertPoint:p toView:port] withEvent:event];
        return result && result!=port ? result : prior;
    });
    if (!layoutHook || !AxsHomeBackdropGlassTestRh23TabBarHookedPoint || !AxsHomeBackdropGlassTestRh23TabBarHookedHit) return;
    if (!class_addMethod(cls,layout,layoutHook,method_getTypeEncoding(lm))) {
        AxsHomeBackdropGlassTestRh23TabBarLayoutMethod=class_getInstanceMethod(cls,layout);
        AxsHomeBackdropGlassTestRh23TabBarOriginalLayout=method_setImplementation(AxsHomeBackdropGlassTestRh23TabBarLayoutMethod,layoutHook);
    } else AxsHomeBackdropGlassTestRh23TabBarLayoutMethod=class_getInstanceMethod(cls,layout);
    if (!class_addMethod(cls,point,AxsHomeBackdropGlassTestRh23TabBarHookedPoint,method_getTypeEncoding(pm))) {
        AxsHomeBackdropGlassTestRh23TabBarPointMethod=class_getInstanceMethod(cls,point);
        AxsHomeBackdropGlassTestRh23TabBarOriginalPoint=method_setImplementation(AxsHomeBackdropGlassTestRh23TabBarPointMethod,AxsHomeBackdropGlassTestRh23TabBarHookedPoint);
    } else AxsHomeBackdropGlassTestRh23TabBarPointMethod=class_getInstanceMethod(cls,point);
    if (!class_addMethod(cls,hit,AxsHomeBackdropGlassTestRh23TabBarHookedHit,method_getTypeEncoding(hm))) {
        AxsHomeBackdropGlassTestRh23TabBarHitMethod=class_getInstanceMethod(cls,hit);
        AxsHomeBackdropGlassTestRh23TabBarOriginalHit=method_setImplementation(AxsHomeBackdropGlassTestRh23TabBarHitMethod,AxsHomeBackdropGlassTestRh23TabBarHookedHit);
    } else AxsHomeBackdropGlassTestRh23TabBarHitMethod=class_getInstanceMethod(cls,hit);
    AxsHomeBackdropGlassTestRh23TabBarLayoutHook=layoutHook;
    AxsHomeBackdropGlassTestRh23TabBarInstalled=YES;
    AxsHomeBackdropGlassTestRh23TabBarPreferenceObserver=[NSNotificationCenter.defaultCenter addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
        for (UITabBar *bar in AxsHomeBackdropGlassTestRh23TabBarHosts.allObjects) { AxsHomeBackdropGlassTestRh23TabBarReconcileOne(bar); [bar setNeedsLayout]; }
    }];
}
void AxsHomeBackdropGlassTestRh23TabBarUninstall(void) {
    NSCAssert(NSThread.isMainThread,@"TabBar uninstall requires main thread");
    AxsHomeBackdropGlassTestRh23TabBarInstalled=NO;
    if (AxsHomeBackdropGlassTestRh23TabBarPreferenceObserver) { [NSNotificationCenter.defaultCenter removeObserver:AxsHomeBackdropGlassTestRh23TabBarPreferenceObserver]; AxsHomeBackdropGlassTestRh23TabBarPreferenceObserver=nil; }
    for (UITabBar *bar in AxsHomeBackdropGlassTestRh23TabBarHosts.allObjects) {
        AxsHomeBackdropGlassTestRh23TabBarRestore(bar,AxsHomeBackdropGlassTestRh23TabBarState(bar,NO),YES,YES);
        objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
#define RH23_RESTORE(method, hook, original) do { if ((method) && method_getImplementation(method)==(hook)) { method_setImplementation((method),(original)); imp_removeBlock((hook)); } } while (0)
    RH23_RESTORE(AxsHomeBackdropGlassTestRh23TabBarLayoutMethod,AxsHomeBackdropGlassTestRh23TabBarLayoutHook,AxsHomeBackdropGlassTestRh23TabBarOriginalLayout);
    RH23_RESTORE(AxsHomeBackdropGlassTestRh23TabBarPointMethod,AxsHomeBackdropGlassTestRh23TabBarHookedPoint,AxsHomeBackdropGlassTestRh23TabBarOriginalPoint);
    RH23_RESTORE(AxsHomeBackdropGlassTestRh23TabBarHitMethod,AxsHomeBackdropGlassTestRh23TabBarHookedHit,AxsHomeBackdropGlassTestRh23TabBarOriginalHit);
#undef RH23_RESTORE
    AxsHomeBackdropGlassTestRh23TabBarHosts=nil;
    AxsHomeBackdropGlassTestRh23TabBarLayoutMethod=NULL; AxsHomeBackdropGlassTestRh23TabBarPointMethod=NULL; AxsHomeBackdropGlassTestRh23TabBarHitMethod=NULL;
    AxsHomeBackdropGlassTestRh23TabBarLayoutHook=NULL; AxsHomeBackdropGlassTestRh23TabBarHookedPoint=NULL; AxsHomeBackdropGlassTestRh23TabBarHookedHit=NULL;
    AxsHomeBackdropGlassTestRh23TabBarOriginalLayout=NULL; AxsHomeBackdropGlassTestRh23TabBarOriginalPoint=NULL; AxsHomeBackdropGlassTestRh23TabBarOriginalHit=NULL;
}
void AxsHomeBackdropGlassTestRh15TabBarInstall(void) { AxsHomeBackdropGlassTestRh23TabBarInstall(); }
void AxsHomeBackdropGlassTestRh15TabBarUninstall(void) { AxsHomeBackdropGlassTestRh23TabBarUninstall(); }
void AxsHomeBackdropGlassTestRh15TabBarReconcile(UITabBar *bar) { AxsHomeBackdropGlassTestRh23TabBarReconcile(bar); }
NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh15TabBarStatus(void) {
    NSUInteger active=0,ready=0; NSArray<UITabBar *> *hosts=AxsHomeBackdropGlassTestRh23TabBarHosts.allObjects ?: @[];
    for (UITabBar *bar in hosts) { AxsHomeBackdropGlassTestRh23TabBarHostState *state=AxsHomeBackdropGlassTestRh23TabBarState(bar,NO);
        if (state.port.superview==bar && !state.port.hidden) active++;
        if (state.port && ![state.port AxsHomeBackdropGlassTestRh23TabBarRenderError]) ready++;
    }
    return @{@"installed":@(AxsHomeBackdropGlassTestRh23TabBarInstalled),@"featureEnabled":@(AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled")),@"trackedTabBars":@(hosts.count),@"activeTabBars":@(active),@"readyTabBars":@(ready)};
}

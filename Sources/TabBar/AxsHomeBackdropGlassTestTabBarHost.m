#import "AxsHomeBackdropGlassTestTabBar.h"
#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import "AxsHomeBackdropGlassTestTabBarDependencies.h"
#import <objc/runtime.h>
#import <objc/message.h>

/* Host route recovered from LiquidGlassKeyboard.dylib 0x3dffc..0x3f93c.
 * ARC functional port: no original image dependency and no Dock backend.
 * Independent-plugin feature preferences gate the host; original Liquidify's
 * authentication data/provider is evidence only and is never consulted here.
 * The actual renderer/view remains a strong peer-module dependency.
 */
@interface AxsHomeBackdropGlassTestTabBarHostState : NSObject
@property(nonatomic,strong) AxsHomeBackdropGlassTestTabBarView *AxsHomeBackdropGlassTestTabBarPort;
@property(nonatomic,strong) UIColor *AxsHomeBackdropGlassTestTabBarSavedColor;
@property(nonatomic,strong) UIColor *AxsHomeBackdropGlassTestTabBarWrittenColor;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestTabBarSavedBackground;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestTabBarReconciling;
@end
@implementation AxsHomeBackdropGlassTestTabBarHostState
@end
static unsigned char AxsHomeBackdropGlassTestTabBarStateKey;
static unsigned char AxsHomeBackdropGlassTestTabBarChildHiddenKey;
static IMP AxsHomeBackdropGlassTestTabBarOriginalLayout;
static IMP AxsHomeBackdropGlassTestTabBarOriginalPoint;
static IMP AxsHomeBackdropGlassTestTabBarOriginalHit;
static IMP AxsHomeBackdropGlassTestTabBarHookedPoint;
static IMP AxsHomeBackdropGlassTestTabBarHookedHit;
static NSHashTable<UITabBar *> *AxsHomeBackdropGlassTestTabBarHosts;
static id AxsHomeBackdropGlassTestTabBarPreferenceObserver;

static BOOL AxsHomeBackdropGlassTestTabBarExcluded(void) {
    NSString *identifier=NSBundle.mainBundle.bundleIdentifier;
    for (NSString *name in @[@"com.tencent.xin",@"com.xingin.discover"])
        if ([identifier isEqualToString:name] || [identifier hasPrefix:[name stringByAppendingString:@"."]]) return YES;
    return NO;
}
static AxsHomeBackdropGlassTestTabBarHostState *AxsHomeBackdropGlassTestTabBarState(UITabBar *bar,BOOL create) {
    AxsHomeBackdropGlassTestTabBarHostState *state=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestTabBarStateKey);
    if (!state && create) {
        state=[AxsHomeBackdropGlassTestTabBarHostState new];
        objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestTabBarStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestTabBarHosts addObject:bar];
    }
    return state;
}
static void AxsHomeBackdropGlassTestTabBarRestoreChildren(UITabBar *bar) {
    /* Original 0x3f7f0: only children carrying the saved-hidden key are touched.
     * Port adaptation: don't overwrite a third party's change away from YES. */
    for (UIView *child in bar.subviews) {
        NSNumber *saved=objc_getAssociatedObject(child,&AxsHomeBackdropGlassTestTabBarChildHiddenKey);
        if (!saved) continue;
        if (child.hidden) child.hidden=saved.boolValue;
        objc_setAssociatedObject(child,&AxsHomeBackdropGlassTestTabBarChildHiddenKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
static void AxsHomeBackdropGlassTestTabBarRestore(UITabBar *bar,AxsHomeBackdropGlassTestTabBarHostState *state,BOOL remove,BOOL restoreHostColor) {
    if (!state) return;
    state.AxsHomeBackdropGlassTestTabBarPort.hidden=YES;
    AxsHomeBackdropGlassTestTabBarRestoreChildren(bar);
    if (restoreHostColor && state.AxsHomeBackdropGlassTestTabBarSavedBackground &&
        (bar.backgroundColor==state.AxsHomeBackdropGlassTestTabBarWrittenColor ||
         [bar.backgroundColor isEqual:state.AxsHomeBackdropGlassTestTabBarWrittenColor])) {
        bar.backgroundColor=state.AxsHomeBackdropGlassTestTabBarSavedColor;
        state.AxsHomeBackdropGlassTestTabBarSavedBackground=NO;
        state.AxsHomeBackdropGlassTestTabBarSavedColor=nil;
        state.AxsHomeBackdropGlassTestTabBarWrittenColor=nil;
    }
    if (!remove) return;
    [state.AxsHomeBackdropGlassTestTabBarPort removeFromSuperview];
    state.AxsHomeBackdropGlassTestTabBarPort=nil;
    state.AxsHomeBackdropGlassTestTabBarSavedColor=nil;
    state.AxsHomeBackdropGlassTestTabBarWrittenColor=nil;
    state.AxsHomeBackdropGlassTestTabBarSavedBackground=NO;
}
static UITabBarController *AxsHomeBackdropGlassTestTabBarController(UITabBar *bar) {
    for (UIResponder *cursor=bar.nextResponder;cursor;cursor=cursor.nextResponder)
        if ([cursor isKindOfClass:UITabBarController.class] && ((UITabBarController *)cursor).tabBar==bar)
            return (UITabBarController *)cursor;
    return nil;
}
UITabBarController *AxsHomeBackdropGlassTestTabBarControllerForBar(UITabBar *bar) {
    return AxsHomeBackdropGlassTestTabBarController(bar);
}
UIView *AxsHomeBackdropGlassTestTabBarPortForBar(UITabBar *bar) {
    return AxsHomeBackdropGlassTestTabBarState(bar,NO).AxsHomeBackdropGlassTestTabBarPort;
}
static BOOL AxsHomeBackdropGlassTestTabBarEligible(UITabBar *bar,UITabBarController *controller) {
    /* Original excludes subclasses implementing either interaction selector.
     * UITabBar now contains our replacements, so compare against those IMPs. */
    Class actual=object_getClass(bar);
    if (class_getMethodImplementation(actual,@selector(pointInside:withEvent:))!=AxsHomeBackdropGlassTestTabBarHookedPoint ||
        class_getMethodImplementation(actual,@selector(hitTest:withEvent:))!=AxsHomeBackdropGlassTestTabBarHookedHit) return NO;
    NSArray<UITabBarItem *> *items=bar.items;
    NSUInteger count=items.count;
    if (count<2 || count>5 || controller.viewControllers.count!=count) return NO;
    Class button=NSClassFromString(@"UITabBarButton"),background=NSClassFromString(@"_UIBarBackground");
    if (!button) return NO;
    NSUInteger buttons=0;
    for (UIView *child in bar.subviews) {
        if ([child isKindOfClass:AxsHomeBackdropGlassTestTabBarView.class]) continue;
        if (object_getClass(child)==button) { ++buttons; continue; }
        if (!background || ![child isKindOfClass:background]) return NO;
    }
    if (buttons!=count) return NO;
    for (NSUInteger index=0;index<count;++index)
        if (controller.viewControllers[index].tabBarItem!=items[index]) return NO;
    return YES;
}
static void AxsHomeBackdropGlassTestTabBarReconcile(UITabBar *bar) {
    AxsHomeBackdropGlassTestTabBarHostState *state=AxsHomeBackdropGlassTestTabBarState(bar,YES);
    if (state.AxsHomeBackdropGlassTestTabBarReconciling) return;
    state.AxsHomeBackdropGlassTestTabBarReconciling=YES;
    @try {
        if (!AxsHomeBackdropGlassTestAdditionsFeatureEnabled(@"LiquidifyTabBarEnabled") || AxsHomeBackdropGlassTestTabBarExcluded()) {
            AxsHomeBackdropGlassTestTabBarRestore(bar,state,YES,YES); return;
        }
        UITabBarController *controller=AxsHomeBackdropGlassTestTabBarController(bar);
        if (!controller) return; /* Original no-owner path is no-op, not teardown. */
        if (!AxsHomeBackdropGlassTestTabBarEligible(bar,controller)) {
            AxsHomeBackdropGlassTestTabBarRestore(bar,state,YES,YES); return;
        }
        AxsHomeBackdropGlassTestTabBarView *port=state.AxsHomeBackdropGlassTestTabBarPort;
        if (!port) {
            for (UIView *child in bar.subviews)
                if ([child isKindOfClass:AxsHomeBackdropGlassTestTabBarView.class]) return;
            port=[[AxsHomeBackdropGlassTestTabBarView alloc] initWithFrame:bar.bounds];
            [port AxsHomeBackdropGlassTestTabBarSetController:controller];
            state.AxsHomeBackdropGlassTestTabBarPort=port;
            id error=[port AxsHomeBackdropGlassTestTabBarRenderError];
            if (error) { port.hidden=YES; NSLog(@"[AxsHomeBackdropGlassTestTabBar] Keeping host bar: %@",error); return; }
        }
        id renderError=[port AxsHomeBackdropGlassTestTabBarRenderError];
        if (renderError) { AxsHomeBackdropGlassTestTabBarRestore(bar,state,NO,YES); return; }
        if (!bar.items.count) { AxsHomeBackdropGlassTestTabBarRestore(bar,state,NO,NO); return; }
        /* Render readiness precedes changing host color, attaching or hiding native content. */
        if (!state.AxsHomeBackdropGlassTestTabBarSavedBackground) {
            state.AxsHomeBackdropGlassTestTabBarSavedColor=bar.backgroundColor;
            state.AxsHomeBackdropGlassTestTabBarSavedBackground=YES;
            state.AxsHomeBackdropGlassTestTabBarWrittenColor=UIColor.clearColor;
            bar.backgroundColor=state.AxsHomeBackdropGlassTestTabBarWrittenColor;
        }
        if (port.superview!=bar) [bar insertSubview:port atIndex:0];
        port.hidden=NO;
        Class button=NSClassFromString(@"UITabBarButton"),background=NSClassFromString(@"_UIBarBackground");
        for (UIView *child in bar.subviews) {
            if (!((button && [child isKindOfClass:button]) || (background && [child isKindOfClass:background]))) continue;
            if (!objc_getAssociatedObject(child,&AxsHomeBackdropGlassTestTabBarChildHiddenKey))
                objc_setAssociatedObject(child,&AxsHomeBackdropGlassTestTabBarChildHiddenKey,@(child.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            child.hidden=YES;
        }
        [port AxsHomeBackdropGlassTestTabBarSetController:controller];
        port.frame=bar.bounds;
        NSArray<UIView *> *content=AxsHomeBackdropGlassTestTabBarCreateContentControls(controller);
        AxsHomeBackdropGlassTestTabBarUpdateContentControls(content,controller);
        [port AxsHomeBackdropGlassTestTabBarSetContentControls:content];
        [port AxsHomeBackdropGlassTestTabBarSynchronize];
        [port layoutIfNeeded];
    } @finally { state.AxsHomeBackdropGlassTestTabBarReconciling=NO; }
}

void AxsHomeBackdropGlassTestTabBarInstall(void) {
    NSCAssert(NSThread.isMainThread,@"TabBar hooks require main thread");
    static BOOL AxsHomeBackdropGlassTestTabBarInstalled=NO;
    if (AxsHomeBackdropGlassTestTabBarInstalled || AxsHomeBackdropGlassTestTabBarExcluded()) return;
    AxsHomeBackdropGlassTestAdditionsStartPreferences();
    Class cls=UITabBar.class;
    SEL layout=@selector(layoutSubviews),point=@selector(pointInside:withEvent:),hit=@selector(hitTest:withEvent:);
    Method lm=class_getInstanceMethod(cls,layout),pm=class_getInstanceMethod(cls,point),hm=class_getInstanceMethod(cls,hit);
    if (!lm || !pm || !hm) return;
    AxsHomeBackdropGlassTestTabBarOriginalLayout=method_getImplementation(lm);
    AxsHomeBackdropGlassTestTabBarOriginalPoint=method_getImplementation(pm);
    AxsHomeBackdropGlassTestTabBarOriginalHit=method_getImplementation(hm);
    AxsHomeBackdropGlassTestTabBarHosts=[NSHashTable weakObjectsHashTable];
    IMP replacementLayout=imp_implementationWithBlock(^(UITabBar *bar) {
        ((void(*)(id,SEL))AxsHomeBackdropGlassTestTabBarOriginalLayout)(bar,layout);
        AxsHomeBackdropGlassTestTabBarReconcile(bar);
    });
    AxsHomeBackdropGlassTestTabBarHookedPoint=imp_implementationWithBlock(^BOOL(UITabBar *bar,CGPoint p,UIEvent *event) {
        AxsHomeBackdropGlassTestTabBarView *port=AxsHomeBackdropGlassTestTabBarState(bar,NO).AxsHomeBackdropGlassTestTabBarPort;
        if (port && !port.hidden && [port pointInside:[bar convertPoint:p toView:port] withEvent:event]) return YES;
        return ((BOOL(*)(id,SEL,CGPoint,id))AxsHomeBackdropGlassTestTabBarOriginalPoint)(bar,point,p,event);
    });
    AxsHomeBackdropGlassTestTabBarHookedHit=imp_implementationWithBlock(^UIView *(UITabBar *bar,CGPoint p,UIEvent *event) {
        UIView *prior=((id(*)(id,SEL,CGPoint,id))AxsHomeBackdropGlassTestTabBarOriginalHit)(bar,hit,p,event);
        AxsHomeBackdropGlassTestTabBarView *port=AxsHomeBackdropGlassTestTabBarState(bar,NO).AxsHomeBackdropGlassTestTabBarPort;
        if (!port || (prior && prior!=bar && ![prior isDescendantOfView:port]) || port.hidden || bar.hidden ||
            !(bar.alpha>=0.01) || !bar.userInteractionEnabled) return prior;
        UIView *hit=[port hitTest:[bar convertPoint:p toView:port] withEvent:event];
        return (hit && hit!=port)?hit:prior;
    });
    /* Match 0x3e464: preserve previous IMP; materialize only on UITabBar. */
    if (!class_addMethod(cls,layout,replacementLayout,method_getTypeEncoding(lm))) method_setImplementation(lm,replacementLayout);
    if (!class_addMethod(cls,point,AxsHomeBackdropGlassTestTabBarHookedPoint,method_getTypeEncoding(pm))) method_setImplementation(pm,AxsHomeBackdropGlassTestTabBarHookedPoint);
    if (!class_addMethod(cls,hit,AxsHomeBackdropGlassTestTabBarHookedHit,method_getTypeEncoding(hm))) method_setImplementation(hm,AxsHomeBackdropGlassTestTabBarHookedHit);
    AxsHomeBackdropGlassTestTabBarInstalled=YES;
    AxsHomeBackdropGlassTestTabBarPreferenceObserver=[NSNotificationCenter.defaultCenter
        addObserverForName:AxsHomeBackdropGlassTestAdditionsPreferencesDidChangeNotification object:nil
        queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            for (UITabBar *bar in AxsHomeBackdropGlassTestTabBarHosts.allObjects) {
                AxsHomeBackdropGlassTestTabBarReconcile(bar);
                [bar setNeedsLayout];
            }
        }];
}

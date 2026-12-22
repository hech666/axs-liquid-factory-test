#import "AxsHomeBackdropGlassTestUIKitTabBar.h"
#import "../UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <string.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

static const void *AxsTabBarCapsuleKey = &AxsTabBarCapsuleKey;
static IMP AxsOriginalTabBarLayoutSubviews;
static BOOL AxsTabBarLayoutHookInstalled;
static BOOL AxsTabBarModuleInstalled;
static id AxsTabBarPreferenceObserver;

@interface AxsHomeBackdropGlassTestUIKitTabBarCapsule : UIView
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *renderer;
@property(nonatomic) BOOL hasPosition;
- (BOOL)refreshRenderer;
@end

@implementation AxsHomeBackdropGlassTestUIKitTabBarCapsule
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor;
        self.opaque=NO;
        self.userInteractionEnabled=NO;
        self.clipsToBounds=NO;
        _renderer=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:self.bounds];
        if (_renderer) {
            _renderer.userInteractionEnabled=NO;
            _renderer.backgroundColor=UIColor.clearColor;
            [self addSubview:_renderer];
        }
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.renderer.frame=self.bounds;
    self.layer.cornerRadius=CGRectGetHeight(self.bounds)*0.5;
    self.layer.cornerCurve=kCACornerCurveContinuous;
    self.renderer.layer.cornerRadius=self.layer.cornerRadius;
    self.renderer.layer.cornerCurve=kCACornerCurveContinuous;
    (void)[self refreshRenderer];
}
- (BOOL)refreshRenderer {
    if (!NSThread.isMainThread || !self.renderer || CGRectGetWidth(self.bounds)<2.0 || CGRectGetHeight(self.bounds)<2.0) return NO;
    self.renderer.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=@{
        @"blurRadius":@0.0,
        @"refractionStrength":@4.0,
        @"refractionEdgeDistance":@5.0,
        @"refractionOuterEdgeDistance":@2.0,
        @"meshCornerResolution":@12.0
    };
    self.renderer.glassFillColorOverride=UIColor.clearColor;
    [self.renderer axs_homeBackdropUpdateForHost:self.renderer style:1];
    BOOL ready=[self.renderer axs_homeBackdropNativeReady];
    if (!ready) ready=[self.renderer axs_homeBackdropRebuildForHost:self.renderer style:1];
    return ready;
}
@end

static BOOL AxsTabBarIsButton(UIView *view) {
    return [NSStringFromClass(object_getClass(view)) isEqualToString:@"UITabBarButton"];
}
static NSArray<UIView *> *AxsTabBarButtons(UITabBar *bar) {
    NSMutableArray<UIView *> *buttons=[NSMutableArray array];
    for (UIView *view in bar.subviews) if (AxsTabBarIsButton(view)) [buttons addObject:view];
    [buttons sortUsingComparator:^NSComparisonResult(UIView *a,UIView *b) {
        CGFloat x=CGRectGetMidX([a.superview convertRect:a.frame toView:bar]);
        CGFloat y=CGRectGetMidX([b.superview convertRect:b.frame toView:bar]);
        return x<y?NSOrderedAscending:(x>y?NSOrderedDescending:NSOrderedSame);
    }];
    return buttons;
}
static UIView *AxsTabBarSelectedButton(UITabBar *bar,NSArray<UIView *> *buttons) {
    if (!buttons.count) return nil;
    NSArray<UITabBarItem *> *items=bar.items;
    NSUInteger selected=bar.selectedItem ? [items indexOfObjectIdenticalTo:bar.selectedItem] : NSNotFound;
    if (selected!=NSNotFound && selected<buttons.count) return buttons[selected];
    for (UIView *button in buttons) {
        if ([button respondsToSelector:@selector(isSelected)] && ((UIControl *)button).isSelected) return button;
    }
    return nil;
}
static void AxsTabBarUpdate(UITabBar *bar,BOOL animated) {
    if (!bar || !NSThread.isMainThread) return;
    AxsHomeBackdropGlassTestUIKitTabBarCapsule *capsule=objc_getAssociatedObject(bar,AxsTabBarCapsuleKey);
    if (!AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled")) {
        [capsule removeFromSuperview];
        objc_setAssociatedObject(bar,AxsTabBarCapsuleKey,nil,OBJC_ASSOCIATION_ASSIGN);
        return;
    }
    NSArray<UIView *> *buttons=AxsTabBarButtons(bar);
    UIView *selected=AxsTabBarSelectedButton(bar,buttons);
    if (!selected || CGRectGetWidth(bar.bounds)<10.0 || CGRectGetHeight(bar.bounds)<10.0) return;
    if (!capsule) {
        capsule=[[AxsHomeBackdropGlassTestUIKitTabBarCapsule alloc] initWithFrame:CGRectZero];
        capsule.alpha=0.0;
        NSUInteger insertIndex=bar.subviews.count;
        for (NSUInteger i=0;i<bar.subviews.count;i++) if (AxsTabBarIsButton(bar.subviews[i])) { insertIndex=i; break; }
        [bar insertSubview:capsule atIndex:insertIndex];
        objc_setAssociatedObject(bar,AxsTabBarCapsuleKey,capsule,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGRect selectedFrame=[selected.superview convertRect:selected.frame toView:bar];
    CGFloat height=MIN(36.0,MAX(26.0,CGRectGetHeight(selectedFrame)*0.72));
    CGFloat width=MIN(64.0,MAX(46.0,CGRectGetWidth(selectedFrame)*0.76));
    CGRect target=CGRectMake(CGRectGetMidX(selectedFrame)-width*0.5,
        CGRectGetMidY(selectedFrame)-height*0.5,width,height);
    void (^apply)(void)=^{ capsule.frame=target; capsule.alpha=1.0; [capsule refreshRenderer]; };
    if (animated && capsule.hasPosition) [UIView animateWithDuration:0.20 delay:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionCurveEaseOut animations:apply completion:nil];
    else apply();
    capsule.hasPosition=YES;
}
static void AxsTabBarHookedLayout(UITabBar *self,SEL cmd) {
    if (AxsOriginalTabBarLayoutSubviews) ((void(*)(id,SEL))AxsOriginalTabBarLayoutSubviews)(self,cmd);
    AxsTabBarUpdate(self,YES);
}
static void AxsTabBarRefreshAll(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsTabBarRefreshAll(); }); return; }
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            NSMutableArray<UIView *> *stack=[NSMutableArray arrayWithObject:window];
            while (stack.count) {
                UIView *view=stack.lastObject; [stack removeLastObject];
                if ([view isKindOfClass:UITabBar.class]) AxsTabBarUpdate((UITabBar *)view,NO);
                [stack addObjectsFromArray:view.subviews];
            }
        }
    }
}
void AxsHomeBackdropGlassTestUIKitTabBarInstall(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestUIKitTabBarInstall(); }); return; }
    if (!AxsTabBarModuleInstalled) {
        AxsTabBarModuleInstalled=YES;
        Class cls=UITabBar.class; SEL selector=@selector(layoutSubviews);
        Method method=class_getInstanceMethod(cls,selector);
        if (method && !AxsTabBarLayoutHookInstalled) {
            IMP saved=NULL;
            MSHookMessageEx(cls,selector,(IMP)AxsTabBarHookedLayout,&saved);
            if (saved && saved!=(IMP)AxsTabBarHookedLayout) { AxsOriginalTabBarLayoutSubviews=saved; AxsTabBarLayoutHookInstalled=YES; }
        }
        AxsTabBarPreferenceObserver=[NSNotificationCenter.defaultCenter addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) { AxsTabBarRefreshAll(); }];
    }
    AxsTabBarRefreshAll();
}

#import "AxsHomeBackdropGlassTestRh15TabBar.h"
#import "../UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>

#if !__has_feature(objc_arc)
#error AxsHomeBackdropGlassTestRh15TabBar requires ARC
#endif

@interface AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal : NSObject
@property (nonatomic, strong) UIView *view;
@property (nonatomic) BOOL originalHidden;
@end
@implementation AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal
@end

@interface AxsHomeBackdropGlassTestRh15TabBarState : NSObject
@property (nonatomic, strong) AxsHomeBackdropGlassTestUIKitNativeView *glass;
@property (nonatomic, weak) UITabBarController *owner;
@property (nonatomic, copy) NSArray<AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *> *backgroundJournal;
@property (nonatomic) BOOL reconciling;
@property (nonatomic) BOOL ready;
@property (nonatomic) BOOL savedBarBackground;
@property (nonatomic, strong, nullable) UIColor *originalBarBackground;
@property (nonatomic, strong, nullable) UIColor *writtenBarBackground;
@end
@implementation AxsHomeBackdropGlassTestRh15TabBarState
@end

static unsigned char AxsHomeBackdropGlassTestRh15TabBarStateKey;
@interface AxsHomeBackdropGlassTestRh15TabBarHookToken : NSObject
@property (nonatomic) BOOL active;
@end
@implementation AxsHomeBackdropGlassTestRh15TabBarHookToken
@end
static AxsHomeBackdropGlassTestRh15TabBarHookToken *AxsHomeBackdropGlassTestRh15TabBarCurrentToken;
static IMP AxsHomeBackdropGlassTestRh15TabBarOriginalLayout;
static IMP AxsHomeBackdropGlassTestRh15TabBarLayoutHook;
static Method AxsHomeBackdropGlassTestRh15TabBarLayoutMethod;
static BOOL AxsHomeBackdropGlassTestRh15TabBarInstalled;
static NSHashTable<UITabBar *> *AxsHomeBackdropGlassTestRh15TabBarHosts;
static id AxsHomeBackdropGlassTestRh15TabBarPreferenceObserver;
static id AxsHomeBackdropGlassTestRh15TabBarActivationObserver;

static BOOL AxsHomeBackdropGlassTestRh15TabBarExcluded(void) {
    NSString *identifier = NSBundle.mainBundle.bundleIdentifier;
    if (![identifier isKindOfClass:NSString.class]) return NO;
    for (NSString *excluded in @[@"com.tencent.xin", @"com.xingin.discover"]) {
        if ([identifier isEqualToString:excluded] ||
            [identifier hasPrefix:[excluded stringByAppendingString:@"."]]) return YES;
    }
    return NO;
}

static AxsHomeBackdropGlassTestRh15TabBarState *AxsHomeBackdropGlassTestRh15TabBarGetState(UITabBar *bar, BOOL create) {
    AxsHomeBackdropGlassTestRh15TabBarState *state = objc_getAssociatedObject(bar, &AxsHomeBackdropGlassTestRh15TabBarStateKey);
    if (!state && create) {
        state = [AxsHomeBackdropGlassTestRh15TabBarState new];
        state.backgroundJournal = @[];
        objc_setAssociatedObject(bar, &AxsHomeBackdropGlassTestRh15TabBarStateKey,
                                 state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsHomeBackdropGlassTestRh15TabBarHosts addObject:bar];
    }
    return state;
}

static UITabBarController *AxsHomeBackdropGlassTestRh15TabBarOwner(UITabBar *bar) {
    for (UIResponder *cursor = bar.nextResponder; cursor; cursor = cursor.nextResponder) {
        if (![cursor isKindOfClass:UITabBarController.class]) continue;
        UITabBarController *controller = (UITabBarController *)cursor;
        if (controller.tabBar == bar) return controller;
    }
    return nil;
}

static BOOL AxsHomeBackdropGlassTestRh15TabBarEligible(UITabBar *bar, UITabBarController *controller) {
    if (!bar || !controller || AxsHomeBackdropGlassTestRh15TabBarExcluded()) return NO;
    NSArray<UITabBarItem *> *items = bar.items ?: @[];
    NSArray<UIViewController *> *controllers = controller.viewControllers ?: @[];
    NSUInteger count = items.count;
    if (count < 2 || count > 5 || controllers.count != count) return NO;
    // Keep the ordinary controller-to-item mapping intact; do not inspect or
    // depend on private tab-button classes or any other private subview tree.
    for (NSUInteger index = 0; index < count; index++) {
        if (![items[index] isKindOfClass:UITabBarItem.class] ||
            ![controllers[index] isKindOfClass:UIViewController.class] ||
            controllers[index].tabBarItem != items[index]) return NO;
    }
    return YES;
}

static NSArray<UIView *> *AxsHomeBackdropGlassTestRh15TabBarSystemBackgrounds(UITabBar *bar) {
    Class backgroundClass = NSClassFromString(@"_UIBarBackground");
    if (!backgroundClass) return nil;
    NSMutableArray<UIView *> *matches = [NSMutableArray array];
    // The sole private-class dependency is the exact system background being
    // temporarily hidden. Item/button views are neither inspected nor changed.
    for (UIView *subview in bar.subviews)
        if ([subview isKindOfClass:backgroundClass]) [matches addObject:subview];
    return matches.count ? [matches copy] : nil;
}

static AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *AxsHomeBackdropGlassTestRh15TabBarJournalForView(
    NSArray<AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *> *journals, UIView *view) {
    for (AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *entry in journals)
        if (entry.view == view) return entry;
    return nil;
}

static void AxsHomeBackdropGlassTestRh15TabBarRestoreState(UITabBar *bar,
                                                            AxsHomeBackdropGlassTestRh15TabBarState *state) {
    if (!state) return;
    @try { state.glass.hidden = YES; } @catch (__unused NSException *exception) {}
    @try { state.glass.layer.hidden = YES; } @catch (__unused NSException *exception) {}
    for (AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *entry in state.backgroundJournal) {
        UIView *background = entry.view;
        if (!background) continue;
        // Restore the exact pre-module hidden value on this specific object,
        // even if UIKit replaced or detached it while our capsule was active.
        @try { background.hidden = entry.originalHidden; } @catch (__unused NSException *exception) {}
    }
    if (state.savedBarBackground && bar) {
        @try {
            UIColor *current = bar.backgroundColor;
            if (current == state.writtenBarBackground || [current isEqual:state.writtenBarBackground])
                bar.backgroundColor = state.originalBarBackground;
        } @catch (__unused NSException *exception) {}
    }
    state.savedBarBackground = NO;
    state.originalBarBackground = nil;
    state.writtenBarBackground = nil;
    @try { [state.glass removeFromSuperview]; } @catch (__unused NSException *exception) {}
    state.glass = nil;
    state.owner = nil;
    state.backgroundJournal = @[];
    state.ready = NO;
    if (bar) {
        objc_setAssociatedObject(bar, &AxsHomeBackdropGlassTestRh15TabBarStateKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static BOOL AxsHomeBackdropGlassTestRh15TabBarSuppressBackgrounds(
    AxsHomeBackdropGlassTestRh15TabBarState *state, NSArray<UIView *> *backgrounds) {
    NSArray<AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *> *old = state.backgroundJournal ?: @[];
    NSMutableArray<AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *> *next = [NSMutableArray arrayWithCapacity:backgrounds.count];
    for (UIView *background in backgrounds) {
        AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *entry =
            AxsHomeBackdropGlassTestRh15TabBarJournalForView(old, background);
        if (!entry) {
            entry = [AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal new];
            entry.view = background;
            entry.originalHidden = background.hidden;
        }
        [next addObject:entry];
    }
    // Keep old and new entries journaled until every write and stale-object
    // restoration succeeds, so a failed swap can roll back the whole batch.
    NSMutableArray<AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *> *all = [old mutableCopy];
    for (AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *entry in next)
        if (![all containsObject:entry]) [all addObject:entry];
    state.backgroundJournal = [all copy];
    @try {
        for (AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *entry in next)
            entry.view.hidden = YES;
        for (AxsHomeBackdropGlassTestRh15TabBarBackgroundJournal *entry in old) {
            if (AxsHomeBackdropGlassTestRh15TabBarJournalForView(next, entry.view)) continue;
            entry.view.hidden = entry.originalHidden;
        }
        state.backgroundJournal = [next copy];
    } @catch (__unused NSException *exception) {
        return NO;
    }
    return YES;
}

static BOOL AxsHomeBackdropGlassTestRh15TabBarFiniteRect(CGRect rect) {
    return isfinite(rect.origin.x) && isfinite(rect.origin.y) &&
        isfinite(rect.size.width) && isfinite(rect.size.height);
}

static CGRect AxsHomeBackdropGlassTestRh15TabBarPillFrame(UITabBar *bar) {
    CGRect bounds = bar.bounds;
    if (!AxsHomeBackdropGlassTestRh15TabBarFiniteRect(bounds) ||
        bounds.size.width <= 32.0 || bounds.size.height <= 2.0) return CGRectZero;
    CGFloat safeBottom = bar.safeAreaInsets.bottom;
    if (!isfinite(safeBottom) || safeBottom < 0.0) safeBottom = 0.0;
    safeBottom = MIN(safeBottom, bounds.size.height);
    CGFloat contentHeight = bounds.size.height - safeBottom;
    CGFloat pillHeight = MIN(58.0, contentHeight - 8.0);
    if (!isfinite(pillHeight) || pillHeight <= 1.0) return CGRectZero;
    CGFloat horizontalInset = MIN(12.0, (bounds.size.width - 2.0) * 0.25);
    CGFloat width = bounds.size.width - 2.0 * horizontalInset;
    if (width <= 1.0) return CGRectZero;
    CGFloat y = bounds.origin.y + (contentHeight - pillHeight) * 0.5;
    return CGRectMake(bounds.origin.x + horizontalInset, y, width, pillHeight);
}

static void AxsHomeBackdropGlassTestRh15TabBarApplyConfiguration(
    AxsHomeBackdropGlassTestUIKitNativeView *glass, NSDictionary<NSString *, NSNumber *> *configuration) {
    if (![glass.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers isEqualToDictionary:configuration])
        glass.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers = configuration;
    NSNumber *blur = configuration[@"blurRadius"];
    NSNumber *strength = configuration[@"refractionStrength"];
    NSNumber *edge = configuration[@"refractionEdgeDistance"];
    if (![glass.blurRadiusOverride isEqual:blur]) glass.blurRadiusOverride = blur;
    if (![glass.refractionStrengthOverride isEqual:strength]) glass.refractionStrengthOverride = strength;
    if (![glass.refractionHeightOverride isEqual:edge]) glass.refractionHeightOverride = edge;
    glass.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled = YES;
    glass.AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled = YES;
}

static BOOL AxsHomeBackdropGlassTestRh15TabBarClearHostBackground(
    UITabBar *bar, AxsHomeBackdropGlassTestRh15TabBarState *state) {
    if (!state.savedBarBackground) {
        state.originalBarBackground = bar.backgroundColor;
        state.writtenBarBackground = UIColor.clearColor;
        state.savedBarBackground = YES;
    }
    @try {
        bar.backgroundColor = state.writtenBarBackground;
        return YES;
    } @catch (__unused NSException *exception) {
        return NO;
    }
}

static BOOL AxsHomeBackdropGlassTestRh15TabBarUpdateGlass(UITabBar *bar,
                                                          AxsHomeBackdropGlassTestRh15TabBarState *state,
                                                          CGRect frame) {
    AxsHomeBackdropGlassTestUIKitNativeView *glass = state.glass;
    if (!glass) {
        glass = [AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:frame];
        if (!glass) return NO;
        state.glass = glass;
    }
    NSDictionary<NSString *, NSNumber *> *configuration = AxsHomeBackdropGlassTestUIKitGlassConfiguration();
    if (!configuration) return NO;
    glass.userInteractionEnabled = NO;
    glass.isAccessibilityElement = NO;
    glass.accessibilityElementsHidden = YES;
    glass.backgroundColor = UIColor.clearColor;
    glass.opaque = NO;
    glass.clipsToBounds = NO;
    glass.overrideUserInterfaceStyle = bar.traitCollection.userInterfaceStyle;
    glass.semanticContentAttribute = bar.semanticContentAttribute;
    CGFloat scale = bar.window.screen.scale;
    if (!isfinite(scale) || scale <= 0.0) scale = bar.contentScaleFactor;
    if (!isfinite(scale) || scale <= 0.0) scale = UIScreen.mainScreen.scale;
    if (!isfinite(scale) || scale <= 0.0) scale = 1.0;
    glass.contentScaleFactor = scale;
    glass.layer.contentsScale = scale;
    glass.frame = frame;
    glass.bounds = (CGRect){CGPointZero, frame.size};
    glass.layer.cornerRadius = MIN(frame.size.width, frame.size.height) * 0.5;
    glass.layer.cornerCurve = kCACornerCurveContinuous;
    glass.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner |
                                kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    AxsHomeBackdropGlassTestRh15TabBarApplyConfiguration(glass, configuration);

    // RH15's factory update is the only renderer. It must pass structural
    // readiness before the stock background is suppressed.
    [glass axs_homeBackdropUpdateForHost:glass style:1];
    if (![glass axs_homeBackdropNativeReady]) return NO;

    if (glass.superview != bar || [bar.subviews indexOfObjectIdenticalTo:glass] != 0) {
        glass.layer.hidden = YES;
        [bar insertSubview:glass atIndex:0];
    }
    [glass axs_homeBackdropUpdateForHost:glass style:1];
    return [glass axs_homeBackdropNativeReady];
}

static void AxsHomeBackdropGlassTestRh15TabBarReconcileOne(UITabBar *bar) {
    if (!bar || !NSThread.isMainThread) return;
    if (AxsHomeBackdropGlassTestRh15TabBarHosts) [AxsHomeBackdropGlassTestRh15TabBarHosts addObject:bar];
    if (!AxsHomeBackdropGlassTestRh15TabBarInstalled) return;
    AxsHomeBackdropGlassTestRh15TabBarState *state = AxsHomeBackdropGlassTestRh15TabBarGetState(bar, NO);
    @try {
        BOOL enabled = AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled");
        UITabBarController *owner = AxsHomeBackdropGlassTestRh15TabBarOwner(bar);
        if (!enabled || AxsHomeBackdropGlassTestRh15TabBarExcluded() ||
            !AxsHomeBackdropGlassTestRh15TabBarEligible(bar, owner)) {
            AxsHomeBackdropGlassTestRh15TabBarRestoreState(bar, state);
            return;
        }
        if (state && state.owner != owner) {
            AxsHomeBackdropGlassTestRh15TabBarRestoreState(bar, state);
            state = nil;
        }
        if (!state) state = AxsHomeBackdropGlassTestRh15TabBarGetState(bar, YES);
        if (state.reconciling) return;
        state.reconciling = YES;
        state.owner = owner;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        @try {
            NSArray<UIView *> *backgrounds = AxsHomeBackdropGlassTestRh15TabBarSystemBackgrounds(bar);
            CGRect pill = AxsHomeBackdropGlassTestRh15TabBarPillFrame(bar);
            if (!backgrounds.count || CGRectIsEmpty(pill) || !AxsHomeBackdropGlassTestRh15TabBarFiniteRect(pill) ||
                !AxsHomeBackdropGlassTestRh15TabBarUpdateGlass(bar, state, pill) ||
                !AxsHomeBackdropGlassTestRh15TabBarClearHostBackground(bar, state) ||
                !AxsHomeBackdropGlassTestRh15TabBarSuppressBackgrounds(state, backgrounds)) {
                AxsHomeBackdropGlassTestRh15TabBarRestoreState(bar, state);
                return;
            }
            state.ready = YES;
        } @catch (__unused NSException *exception) {
            AxsHomeBackdropGlassTestRh15TabBarRestoreState(bar, state);
        } @finally {
            [CATransaction commit];
            state.reconciling = NO;
        }
    } @catch (__unused NSException *exception) {
        AxsHomeBackdropGlassTestRh15TabBarRestoreState(bar, state);
    }
}

static void AxsHomeBackdropGlassTestRh15TabBarLayout(UITabBar *bar, SEL selector, IMP original,
                                                        AxsHomeBackdropGlassTestRh15TabBarHookToken *token) {
    if (original) ((void (*)(id, SEL))original)(bar, selector);
    if (NSThread.isMainThread) {
        if (token.active && AxsHomeBackdropGlassTestRh15TabBarInstalled)
            AxsHomeBackdropGlassTestRh15TabBarReconcileOne(bar);
    } else {
        __weak UITabBar *weakBar = bar;
        dispatch_async(dispatch_get_main_queue(), ^{
            UITabBar *strongBar = weakBar;
            if (strongBar && token.active && AxsHomeBackdropGlassTestRh15TabBarInstalled)
                AxsHomeBackdropGlassTestRh15TabBarReconcileOne(strongBar);
        });
    }
}

void AxsHomeBackdropGlassTestRh15TabBarInstall(void) {
    NSCAssert(NSThread.isMainThread, @"RH15 TabBar hook installation is main-thread-only");
    if (AxsHomeBackdropGlassTestRh15TabBarInstalled || AxsHomeBackdropGlassTestRh15TabBarExcluded()) return;
    AxsHomeBackdropGlassTestUIKitStartPreferences();
    Class cls = UITabBar.class;
    SEL selector = @selector(layoutSubviews);
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) return;
    NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    if (!signature || signature.numberOfArguments != 2 || signature.methodReturnLength != 0 ||
        signature.methodReturnType[0] != 'v') return;
    IMP original = method_getImplementation(method);
    if (!original) return;

    AxsHomeBackdropGlassTestRh15TabBarHosts = [NSHashTable weakObjectsHashTable];
    AxsHomeBackdropGlassTestRh15TabBarOriginalLayout = original;
    AxsHomeBackdropGlassTestRh15TabBarCurrentToken = [AxsHomeBackdropGlassTestRh15TabBarHookToken new];
    AxsHomeBackdropGlassTestRh15TabBarCurrentToken.active = YES;
    AxsHomeBackdropGlassTestRh15TabBarHookToken *token = AxsHomeBackdropGlassTestRh15TabBarCurrentToken;
    AxsHomeBackdropGlassTestRh15TabBarLayoutHook = imp_implementationWithBlock(
        ^(UITabBar *bar) { AxsHomeBackdropGlassTestRh15TabBarLayout(bar, selector, original, token); });
    if (!AxsHomeBackdropGlassTestRh15TabBarLayoutHook) {
        AxsHomeBackdropGlassTestRh15TabBarOriginalLayout = NULL;
        return;
    }

    // Add an override to UITabBar if layoutSubviews is inherited. Otherwise
    // replace only UITabBar's own method; never mutate UIView's implementation.
    if (!class_addMethod(cls, selector, AxsHomeBackdropGlassTestRh15TabBarLayoutHook,
                         method_getTypeEncoding(method))) {
        AxsHomeBackdropGlassTestRh15TabBarLayoutMethod = class_getInstanceMethod(cls, selector);
        if (!AxsHomeBackdropGlassTestRh15TabBarLayoutMethod) {
            imp_removeBlock(AxsHomeBackdropGlassTestRh15TabBarLayoutHook);
            AxsHomeBackdropGlassTestRh15TabBarLayoutHook = NULL;
            AxsHomeBackdropGlassTestRh15TabBarOriginalLayout = NULL;
            return;
        }
        AxsHomeBackdropGlassTestRh15TabBarOriginalLayout = method_setImplementation(
            AxsHomeBackdropGlassTestRh15TabBarLayoutMethod, AxsHomeBackdropGlassTestRh15TabBarLayoutHook);
    } else {
        AxsHomeBackdropGlassTestRh15TabBarLayoutMethod = class_getInstanceMethod(cls, selector);
    }
    if (!AxsHomeBackdropGlassTestRh15TabBarOriginalLayout || !AxsHomeBackdropGlassTestRh15TabBarLayoutMethod) {
        if (AxsHomeBackdropGlassTestRh15TabBarLayoutMethod &&
            method_getImplementation(AxsHomeBackdropGlassTestRh15TabBarLayoutMethod) == AxsHomeBackdropGlassTestRh15TabBarLayoutHook)
            method_setImplementation(AxsHomeBackdropGlassTestRh15TabBarLayoutMethod, original);
        imp_removeBlock(AxsHomeBackdropGlassTestRh15TabBarLayoutHook);
        AxsHomeBackdropGlassTestRh15TabBarLayoutHook = NULL;
        AxsHomeBackdropGlassTestRh15TabBarOriginalLayout = NULL;
        return;
    }

    AxsHomeBackdropGlassTestRh15TabBarInstalled = YES;
    AxsHomeBackdropGlassTestRh15TabBarPreferenceObserver = [NSNotificationCenter.defaultCenter
        addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification
        object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            for (UITabBar *bar in AxsHomeBackdropGlassTestRh15TabBarHosts.allObjects)
                AxsHomeBackdropGlassTestRh15TabBarReconcileOne(bar);
        }];
    AxsHomeBackdropGlassTestRh15TabBarActivationObserver = [NSNotificationCenter.defaultCenter
        addObserverForName:UIApplicationDidBecomeActiveNotification object:nil
        queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            for (UITabBar *bar in AxsHomeBackdropGlassTestRh15TabBarHosts.allObjects)
                AxsHomeBackdropGlassTestRh15TabBarReconcileOne(bar);
        }];
}

void AxsHomeBackdropGlassTestRh15TabBarReconcile(UITabBar * _Nullable bar) {
    NSCAssert(NSThread.isMainThread, @"RH15 TabBar reconciliation is main-thread-only");
    if (!AxsHomeBackdropGlassTestRh15TabBarInstalled) return;
    if (bar) {
        AxsHomeBackdropGlassTestRh15TabBarReconcileOne(bar);
        return;
    }
    for (UITabBar *host in AxsHomeBackdropGlassTestRh15TabBarHosts.allObjects)
        AxsHomeBackdropGlassTestRh15TabBarReconcileOne(host);
}

void AxsHomeBackdropGlassTestRh15TabBarUninstall(void) {
    NSCAssert(NSThread.isMainThread, @"RH15 TabBar uninstall is main-thread-only");
    AxsHomeBackdropGlassTestRh15TabBarInstalled = NO;
    AxsHomeBackdropGlassTestRh15TabBarCurrentToken.active = NO;
    if (AxsHomeBackdropGlassTestRh15TabBarActivationObserver) {
        [NSNotificationCenter.defaultCenter removeObserver:AxsHomeBackdropGlassTestRh15TabBarActivationObserver];
        AxsHomeBackdropGlassTestRh15TabBarActivationObserver = nil;
    }
    if (AxsHomeBackdropGlassTestRh15TabBarPreferenceObserver) {
        [NSNotificationCenter.defaultCenter removeObserver:AxsHomeBackdropGlassTestRh15TabBarPreferenceObserver];
        AxsHomeBackdropGlassTestRh15TabBarPreferenceObserver = nil;
    }
    for (UITabBar *bar in AxsHomeBackdropGlassTestRh15TabBarHosts.allObjects) {
        AxsHomeBackdropGlassTestRh15TabBarRestoreState(bar,
            AxsHomeBackdropGlassTestRh15TabBarGetState(bar, NO));
    }
    [AxsHomeBackdropGlassTestRh15TabBarHosts removeAllObjects];
    BOOL detached = AxsHomeBackdropGlassTestRh15TabBarLayoutMethod &&
        method_getImplementation(AxsHomeBackdropGlassTestRh15TabBarLayoutMethod) == AxsHomeBackdropGlassTestRh15TabBarLayoutHook;
    if (detached) {
        method_setImplementation(AxsHomeBackdropGlassTestRh15TabBarLayoutMethod,
                                 AxsHomeBackdropGlassTestRh15TabBarOriginalLayout);
        imp_removeBlock(AxsHomeBackdropGlassTestRh15TabBarLayoutHook);
        AxsHomeBackdropGlassTestRh15TabBarCurrentToken = nil;
        AxsHomeBackdropGlassTestRh15TabBarOriginalLayout = NULL;
        AxsHomeBackdropGlassTestRh15TabBarLayoutHook = NULL;
        AxsHomeBackdropGlassTestRh15TabBarLayoutMethod = NULL;
    }
    // If another hook now wraps ours, leave its saved IMP callable. Our token
    // is inactive, so that chain still reaches its original without reconciling.
    AxsHomeBackdropGlassTestRh15TabBarHosts = nil;
}

NSDictionary<NSString *, id> *AxsHomeBackdropGlassTestRh15TabBarStatus(void) {
    NSCAssert(NSThread.isMainThread, @"RH15 TabBar status is main-thread-only");
    NSUInteger active = 0, ready = 0, journals = 0;
    NSArray<UITabBar *> *hosts = AxsHomeBackdropGlassTestRh15TabBarHosts.allObjects ?: @[];
    for (UITabBar *bar in hosts) {
        AxsHomeBackdropGlassTestRh15TabBarState *state = AxsHomeBackdropGlassTestRh15TabBarGetState(bar, NO);
        if (!state) continue;
        journals += state.backgroundJournal.count;
        BOOL nativeReady = NO;
        @try { nativeReady = state.glass && [state.glass axs_homeBackdropNativeReady]; }
        @catch (__unused NSException *exception) { nativeReady = NO; }
        if (state.glass.superview == bar) active++;
        if (state.ready && nativeReady) ready++;
    }
    return @{@"installed": @(AxsHomeBackdropGlassTestRh15TabBarInstalled),
             @"featureEnabled": @(AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled")),
             @"trackedTabBars": @(hosts.count),
             @"activeTabBars": @(active),
             @"readyTabBars": @(ready),
             @"journaledBackgrounds": @(journals)};
}

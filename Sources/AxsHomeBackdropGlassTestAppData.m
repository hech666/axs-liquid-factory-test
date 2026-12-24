// AppData panel integration: lives in the main tweak; no separate dylib.
#import "AxsHomeBackdropGlassTestAppData.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "../Sources/Native/AxsHomeBackdropGlassTestNativeView.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#include <stdatomic.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

typedef void (*AxsHomeBackdropGlassTestAppDataViewHook)(id, SEL);

@interface AxsHomeBackdropGlassTestAppDataState : NSObject
@property (nonatomic, weak) UIVisualEffectView *host;
@property (nonatomic, strong) AxsHomeBackdropGlassTestNativeView *glass;
@property (nonatomic, strong) UIVisualEffect *savedEffect;
@property (nonatomic) BOOL appDataPanel;
@end
@implementation AxsHomeBackdropGlassTestAppDataState
@end

static const void *AxsHomeBackdropGlassTestAppDataStateKey = &AxsHomeBackdropGlassTestAppDataStateKey;
static NSHashTable<UIVisualEffectView *> *AxsHomeBackdropGlassTestAppDataHosts;
static IMP AxsHomeBackdropGlassTestAppDataOriginalDidLoad;
static IMP AxsHomeBackdropGlassTestAppDataOriginalLayout;
static BOOL AxsHomeBackdropGlassTestAppDataHooksInstalled;
static _Atomic(BOOL) AxsHomeBackdropGlassTestAppDataInstallScheduled;

static BOOL AxsHomeBackdropGlassTestAppDataInSpringBoard(void) {
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"];
}

static UIVisualEffectView *AxsHomeBackdropGlassTestAppDataContent(UIViewController *controller) {
    if (!controller || ![controller respondsToSelector:NSSelectorFromString(@"contentView")]) return nil;
    id value = ((id (*)(id, SEL))objc_msgSend)(controller, NSSelectorFromString(@"contentView"));
    return [value isKindOfClass:UIVisualEffectView.class] ? (UIVisualEffectView *)value : nil;
}

static AxsHomeBackdropGlassTestAppDataState *AxsHomeBackdropGlassTestAppDataStateForHost(
        UIVisualEffectView *host, BOOL create) {
    AxsHomeBackdropGlassTestAppDataState *state =
        objc_getAssociatedObject(host, AxsHomeBackdropGlassTestAppDataStateKey);
    if (!state && create) {
        state = [AxsHomeBackdropGlassTestAppDataState new];
        state.host = host;
        objc_setAssociatedObject(host, AxsHomeBackdropGlassTestAppDataStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static void AxsHomeBackdropGlassTestAppDataRestore(UIVisualEffectView *host) {
    if (!host) return;
    AxsHomeBackdropGlassTestAppDataState *state =
        objc_getAssociatedObject(host, AxsHomeBackdropGlassTestAppDataStateKey);
    if (!state) return;
    [state.glass removeFromSuperview];
    state.glass = nil;
    if (state.savedEffect) host.effect = state.savedEffect;
    state.savedEffect = nil;
    /* Keep the state/host reference so either feature switch can re-enable
     * while its panel remains open. */
}

void AxsHomeBackdropGlassTestPanelGlassApplyHost(UIVisualEffectView *host, BOOL appDataPanel) {
    if (!host || !NSThread.isMainThread || !AxsHomeBackdropGlassTestAppDataInSpringBoard()) return;
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    BOOL featureEnabled = appDataPanel ? settings.appDataPanelEnabled : settings.gesturePanelEnabled;
    if (!settings.enabled || !featureEnabled) {
        AxsHomeBackdropGlassTestAppDataRestore(host);
        return;
    }

    if (!AxsHomeBackdropGlassTestAppDataHosts) {
        AxsHomeBackdropGlassTestAppDataHosts = [NSHashTable weakObjectsHashTable];
    }
    [AxsHomeBackdropGlassTestAppDataHosts addObject:host];

    AxsHomeBackdropGlassTestAppDataState *state =
        AxsHomeBackdropGlassTestAppDataStateForHost(host, YES);
    state.appDataPanel = appDataPanel;
    if (host.effect) state.savedEffect = host.effect;

    if (!state.glass) {
        AxsHomeBackdropGlassTestNativeView *glass =
            [AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:host.contentView.bounds];
        if (!glass) return;
        glass.userInteractionEnabled = NO;
        glass.backgroundColor = UIColor.clearColor;
        glass.opaque = NO;
        glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        glass.blurRadiusOverride = @5.0;
        glass.refractionStrengthOverride = @40.0;
        glass.AxsHomeBackdropGlassTestNative_configurationNumbers =
            @{@"refractionEdgeDistance": @5.0,
              @"refractionOuterEdgeDistance": @2.0,
              @"meshCornerResolution": @12.0};
        [host.contentView insertSubview:glass atIndex:0];
        state.glass = glass;
        [glass axs_homeBackdropRebuildForHost:glass style:1];
    }

    AxsHomeBackdropGlassTestNativeView *glass = state.glass;
    glass.frame = host.contentView.bounds;
    glass.layer.cornerRadius = host.layer.cornerRadius;
    glass.layer.cornerCurve = host.layer.cornerCurve;
    glass.layer.maskedCorners = host.layer.maskedCorners;
    glass.clipsToBounds = YES;
    glass.layer.masksToBounds = YES;
    [glass axs_homeBackdropUpdateForHost:glass style:1];
    if ([glass axs_homeBackdropNativeReady]) host.effect = nil;
}

static void AxsHomeBackdropGlassTestAppDataApplyController(UIViewController *controller) {
    if (!controller || !NSThread.isMainThread) return;
    UIVisualEffectView *host = AxsHomeBackdropGlassTestAppDataContent(controller);
    if (host) AxsHomeBackdropGlassTestPanelGlassApplyHost(host, YES);
}

void AxsHomeBackdropGlassTestAppDataRefresh(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            AxsHomeBackdropGlassTestAppDataRefresh();
        });
        return;
    }
    if (!AxsHomeBackdropGlassTestAppDataHosts) return;
    for (UIVisualEffectView *host in AxsHomeBackdropGlassTestAppDataHosts.allObjects) {
        AxsHomeBackdropGlassTestAppDataState *state =
            objc_getAssociatedObject(host, AxsHomeBackdropGlassTestAppDataStateKey);
        AxsHomeBackdropGlassTestPanelGlassApplyHost(host, state ? state.appDataPanel : YES);
    }
}

static void AxsHomeBackdropGlassTestAppDataDidLoad(id self, SEL _cmd) {
    ((AxsHomeBackdropGlassTestAppDataViewHook)AxsHomeBackdropGlassTestAppDataOriginalDidLoad)(self, _cmd);
    __weak id weakController = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        id controller = weakController;
        if (controller) AxsHomeBackdropGlassTestAppDataApplyController(controller);
    });
}

static void AxsHomeBackdropGlassTestAppDataDidLayout(id self, SEL _cmd) {
    ((AxsHomeBackdropGlassTestAppDataViewHook)AxsHomeBackdropGlassTestAppDataOriginalLayout)(self, _cmd);
    AxsHomeBackdropGlassTestAppDataApplyController(self);
}

static void AxsHomeBackdropGlassTestAppDataInstallHooks(void) {
    if (AxsHomeBackdropGlassTestAppDataHooksInstalled || !AxsHomeBackdropGlassTestAppDataInSpringBoard()) return;
    Class cls = objc_getClass("ADDataViewController");
    if (!cls) return;
    SEL loadSel = @selector(viewDidLoad);
    SEL layoutSel = @selector(viewDidLayoutSubviews);
    Method loadMethod = class_getInstanceMethod(cls, loadSel);
    Method layoutMethod = class_getInstanceMethod(cls, layoutSel);
    if (!loadMethod || !layoutMethod) return;
    MSHookMessageEx(cls, loadSel, (IMP)AxsHomeBackdropGlassTestAppDataDidLoad,
                    &AxsHomeBackdropGlassTestAppDataOriginalDidLoad);
    MSHookMessageEx(cls, layoutSel, (IMP)AxsHomeBackdropGlassTestAppDataDidLayout,
                    &AxsHomeBackdropGlassTestAppDataOriginalLayout);
    AxsHomeBackdropGlassTestAppDataHooksInstalled = YES;
}

static void AxsHomeBackdropGlassTestAppDataScheduleInstall(void) {
    if (AxsHomeBackdropGlassTestAppDataHooksInstalled) return;
    if (atomic_exchange(&AxsHomeBackdropGlassTestAppDataInstallScheduled, YES)) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        atomic_store(&AxsHomeBackdropGlassTestAppDataInstallScheduled, NO);
        AxsHomeBackdropGlassTestAppDataInstallHooks();
    });
}

static void AxsHomeBackdropGlassTestAppDataImageAdded(const struct mach_header *header,
                                                      intptr_t slide) {
    (void)header; (void)slide;
    if (objc_getClass("ADDataViewController")) AxsHomeBackdropGlassTestAppDataScheduleInstall();
}

__attribute__((constructor)) static void AxsHomeBackdropGlassTestAppDataInitialize(void) {
    if (!AxsHomeBackdropGlassTestAppDataInSpringBoard()) return;
    _dyld_register_func_for_add_image(AxsHomeBackdropGlassTestAppDataImageAdded);
    AxsHomeBackdropGlassTestAppDataScheduleInstall();
    for (NSUInteger delay = 2; delay <= 10; delay += 3) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            AxsHomeBackdropGlassTestAppDataInstallHooks();
        });
    }
}
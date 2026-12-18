#import "AxsIslandFolderLiquidAperture.h"
#import "AxsIslandFolderLiquidPreferences.h"
#import "AxsIslandFolderLiquidNativeView.h"
#import "AxsIslandFolderLiquidAperturePackageLayers.h"
#import "AxsIslandFolderLiquidApertureGlow.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

// Original-registration-only aperture adapter. It owns no media, timers,
// authorization, gain-map/package-layer blacking, or whole-island visibility changes.
typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidApertureArgKind) {
    AxsIslandFolderLiquidApertureArgNone,
    AxsIslandFolderLiquidApertureArgBool,
    AxsIslandFolderLiquidApertureArgCGFloat
};
typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidApertureEvent) {
    AxsIslandFolderLiquidApertureControllerEvent,
    AxsIslandFolderLiquidApertureContainerEvent,
    AxsIslandFolderLiquidApertureCurtainEvent
};
typedef void (*AxsIslandFolderLiquidApertureVoidIMP)(id, SEL);
typedef void (*AxsIslandFolderLiquidApertureBoolIMP)(id, SEL, BOOL);
typedef void (*AxsIslandFolderLiquidApertureCGFloatIMP)(id, SEL, CGFloat);

typedef struct {
    const char *className;
    const char *selectorName;
    AxsIslandFolderLiquidApertureArgKind argumentKind;
    AxsIslandFolderLiquidApertureEvent event;
    IMP original;
    IMP replacement;
    Class owner;
    SEL selector;
    BOOL installed;
} AxsIslandFolderLiquidApertureHookSlot;

#define AXS_AP_HOOK(c,s,k,e) { c, s, k, e, NULL, NULL, Nil, NULL, NO }
static AxsIslandFolderLiquidApertureHookSlot AxsIslandFolderLiquidApertureHooks[] = {
    AXS_AP_HOOK("SBSystemApertureViewController", "viewDidLayoutSubviews",
        AxsIslandFolderLiquidApertureArgNone, AxsIslandFolderLiquidApertureControllerEvent),
    AXS_AP_HOOK("SBSystemApertureContainerView", "didMoveToWindow",
        AxsIslandFolderLiquidApertureArgNone, AxsIslandFolderLiquidApertureContainerEvent),
    AXS_AP_HOOK("SBSystemApertureContainerView", "layoutSubviews",
        AxsIslandFolderLiquidApertureArgNone, AxsIslandFolderLiquidApertureContainerEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "didMoveToWindow",
        AxsIslandFolderLiquidApertureArgNone, AxsIslandFolderLiquidApertureCurtainEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "layoutSubviews",
        AxsIslandFolderLiquidApertureArgNone, AxsIslandFolderLiquidApertureCurtainEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "setHidden:",
        AxsIslandFolderLiquidApertureArgBool, AxsIslandFolderLiquidApertureCurtainEvent),
    AXS_AP_HOOK("_SBSystemApertureMagiciansCurtainView", "setAlpha:",
        AxsIslandFolderLiquidApertureArgCGFloat, AxsIslandFolderLiquidApertureCurtainEvent)
};
#undef AXS_AP_HOOK
static const NSUInteger AxsIslandFolderLiquidApertureHookCount =
    sizeof(AxsIslandFolderLiquidApertureHooks) / sizeof(AxsIslandFolderLiquidApertureHooks[0]);
static const NSUInteger AxsIslandFolderLiquidApertureMaximumInstallEvents = 10;
static NSUInteger AxsIslandFolderLiquidApertureInstallEvents;
static char AxsIslandFolderLiquidApertureStateKey;
static NSHashTable<UIView *> *AxsIslandFolderLiquidApertureContainers;
static BOOL AxsIslandFolderLiquidApertureReconciling;
static BOOL AxsIslandFolderLiquidApertureDraining;
static BOOL AxsIslandFolderLiquidApertureDrainScheduled;
static NSMutableArray *AxsIslandFolderLiquidApertureFollowups;
static const NSUInteger AxsIslandFolderLiquidApertureFollowupCapacity = 32;
static const NSUInteger AxsIslandFolderLiquidApertureDrainLimit = 32;

typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidApertureWorkKind) {
    AxsIslandFolderLiquidApertureDispatchWork,
    AxsIslandFolderLiquidApertureApplyWork
};
@interface AxsIslandFolderLiquidApertureWork : NSObject
@property(nonatomic) AxsIslandFolderLiquidApertureWorkKind kind;
@property(nonatomic, weak) id object;
@property(nonatomic, weak) UIView *container;
@property(nonatomic, weak) UIView *root;
@property(nonatomic, weak) UIView *background;
@property(nonatomic, weak) UIView *subbackground;
@property(nonatomic) AxsIslandFolderLiquidApertureEvent event;
@end
@implementation AxsIslandFolderLiquidApertureWork
@end

static void AxsIslandFolderLiquidApertureApplySafe(
    UIView *container, UIView *root, UIView *background, UIView *subbackground);
static void AxsIslandFolderLiquidApertureDispatchNow(
    id object, AxsIslandFolderLiquidApertureEvent event);
static void AxsIslandFolderLiquidApertureScheduleDrain(void);

typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidApertureChangeKind) {
    AxsIslandFolderLiquidApertureChangeHidden,
    AxsIslandFolderLiquidApertureChangeNeutralization,
    AxsIslandFolderLiquidApertureChangeHostAppearance
};

@interface AxsIslandFolderLiquidApertureChange : NSObject
@property(nonatomic, weak) UIView *target;
@property(nonatomic, weak) CALayer *layer;
@property(nonatomic) AxsIslandFolderLiquidApertureChangeKind kind;
@property(nonatomic) BOOL originalViewHidden;
@property(nonatomic) BOOL originalLayerHidden;
@property(nonatomic) BOOL appliedViewHidden;
@property(nonatomic) BOOL appliedLayerHidden;
@property(nonatomic) BOOL originalOpaque;
@property(nonatomic) BOOL appliedOpaque;
@property(nonatomic, strong, nullable) UIColor *originalViewBackgroundColor;
@property(nonatomic, strong, nullable) UIColor *appliedViewBackgroundColor;
@property(nonatomic, strong, nullable) UIColor *originalLayerBackgroundColor;
@property(nonatomic, strong, nullable) NSArray *originalFilters;
@property(nonatomic, strong, nullable) NSArray *originalBackgroundFilters;
@property(nonatomic) BOOL viewOpaqueOwned;
@property(nonatomic) BOOL viewBackgroundOwned;
@property(nonatomic) BOOL layerBackgroundOwned;
@property(nonatomic) BOOL filtersOwned;
@property(nonatomic) BOOL backgroundFiltersOwned;
@property(nonatomic) BOOL originalHostClipsToBounds;
@property(nonatomic) BOOL appliedHostClipsToBounds;
@property(nonatomic) BOOL originalHostMasksToBounds;
@property(nonatomic) BOOL appliedHostMasksToBounds;
@property(nonatomic) CGFloat originalHostBorderWidth;
@property(nonatomic) CGFloat appliedHostBorderWidth;
@property(nonatomic, strong, nullable) UIColor *originalHostBorderColor;
@property(nonatomic, strong, nullable) UIColor *appliedHostBorderColor;
@property(nonatomic) BOOL installed;
@end
@implementation AxsIslandFolderLiquidApertureChange
@end

@interface AxsIslandFolderLiquidApertureState : NSObject
@property(nonatomic, weak) UIView *container;
@property(nonatomic, weak) UIView *rootParent;
@property(nonatomic, weak) UIView *backgroundParent;
@property(nonatomic, weak) UIView *subbackgroundParent;
@property(nonatomic, weak) UIView *host;
@property(nonatomic, weak) UIWindow *window;
@property(nonatomic, strong, nullable) AxsIslandFolderLiquidNativeView *glass;
@property(nonatomic, strong) NSMutableArray<AxsIslandFolderLiquidApertureChange *> *changes;
@property(nonatomic) BOOL pendingRestore;
@end
@implementation AxsIslandFolderLiquidApertureState
@end

static BOOL AxsIslandFolderLiquidApertureIsUIView(id _Nullable value) {
    @try { return [value isKindOfClass:UIView.class]; }
    @catch (__unused NSException *exception) { return NO; }
}
static const char *AxsIslandFolderLiquidApertureUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsIslandFolderLiquidApertureObjectGetterABI(id owner, SEL selector) {
    if (!owner || !selector) return NO;
    @try {
        NSMethodSignature *sig = [owner methodSignatureForSelector:selector];
        if (!sig || sig.numberOfArguments != 2 || sig.methodReturnLength != sizeof(id)) return NO;
        const char *ret = AxsIslandFolderLiquidApertureUnqualify(sig.methodReturnType);
        const char *selfType = AxsIslandFolderLiquidApertureUnqualify([sig getArgumentTypeAtIndex:0]);
        const char *cmdType = AxsIslandFolderLiquidApertureUnqualify([sig getArgumentTypeAtIndex:1]);
        return ret && ret[0] == '@' && selfType && selfType[0] == '@' && cmdType && cmdType[0] == ':';
    } @catch (__unused NSException *exception) { return NO; }
}
static UIView * _Nullable AxsIslandFolderLiquidApertureReadObjectGetter(id owner, SEL selector) {
    if (!AxsIslandFolderLiquidApertureObjectGetterABI(owner, selector)) return nil;
    @try {
        id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id value = send(owner, selector);
        return AxsIslandFolderLiquidApertureIsUIView(value) ? (UIView *)value : nil;
    } @catch (__unused NSException *exception) { return nil; }
}
static UIView * _Nullable AxsIslandFolderLiquidApertureReadIvar(id owner,
        const char *firstName, const char *secondName) {
    if (!owner) return nil;
    Class cls = object_getClass(owner);
    Ivar ivar = firstName ? class_getInstanceVariable(cls, firstName) : NULL;
    if (!ivar && secondName) ivar = class_getInstanceVariable(cls, secondName);
    if (!ivar) return nil;
    const char *encoding = AxsIslandFolderLiquidApertureUnqualify(ivar_getTypeEncoding(ivar));
    if (!encoding || encoding[0] != '@') return nil;
    @try {
        id value = object_getIvar(owner, ivar);
        return AxsIslandFolderLiquidApertureIsUIView(value) ? (UIView *)value : nil;
    } @catch (__unused NSException *exception) { return nil; }
}
static UIView * _Nullable AxsIslandFolderLiquidApertureReadRouteValue(
        id owner, const char *ivar, const char *ivarFallback, const char *selectorName) {
    UIView *value = AxsIslandFolderLiquidApertureReadIvar(owner, ivar, ivarFallback);
    if (value) return value;
    SEL selector = sel_registerName(selectorName);
    return [owner respondsToSelector:selector]
        ? AxsIslandFolderLiquidApertureReadObjectGetter(owner, selector) : nil;
}

// Exact original 0x2c658 traversal contract: descendant-only pre-order DFS.
static UIView * _Nullable AxsIslandFolderLiquidApertureFindDescendant(
        UIView *root, Class target, NSUInteger depth) {
    if (!root || !target || depth == 0) return nil;
    NSArray<UIView *> *children = nil;
    @try { children = [root.subviews copy]; }
    @catch (__unused NSException *exception) { return nil; }
    for (UIView *child in children) {
        if ([child isKindOfClass:target]) return child;
        UIView *found = AxsIslandFolderLiquidApertureFindDescendant(child, target, depth - 1);
        if (found) return found;
    }
    return nil;
}
static UIView * _Nullable AxsIslandFolderLiquidApertureFindContainer(UIView *root) {
    Class target = objc_getClass("SBSystemApertureContainerView");
    if (!root || !target) return nil;
    if ([root isKindOfClass:target]) return root;
    return AxsIslandFolderLiquidApertureFindDescendant(root, target, 6);
}
static UIView * _Nullable AxsIslandFolderLiquidApertureFindMaterial(UIView *root) {
    Class target = NSClassFromString(@"MTMaterialView");
    return root && target ? AxsIslandFolderLiquidApertureFindDescendant(root, target, 6) : nil;
}
static UIView * _Nullable AxsIslandFolderLiquidApertureFindClippingHost(UIView *container,
        UIView *oldGlass) {
    SEL getter = sel_registerName("contentClippingView");
    UIView *candidate = [container respondsToSelector:getter]
        ? AxsIslandFolderLiquidApertureReadObjectGetter(container, getter) : nil;
    if (!candidate) candidate = AxsIslandFolderLiquidApertureReadIvar(
        container, "_contentClippingView", "contentClippingView");
    if (candidate && candidate != oldGlass &&
        (candidate == container || [candidate isDescendantOfView:container])) return candidate;

    Class scalingClass = NSClassFromString(@"_SBSystemApertureContainerViewScalingContentView");
    UIView *firstEligible = nil;
    NSArray<UIView *> *children = nil;
    @try { children = [container.subviews copy]; }
    @catch (__unused NSException *exception) { children = @[]; }
    for (UIView *child in children) {
        if (child == oldGlass) continue;
        CALayer *layer = child.layer;
        if (!layer.masksToBounds || !isfinite(layer.cornerRadius) || layer.cornerRadius <= 0.5) continue;
        if (!firstEligible) firstEligible = child;
        if (scalingClass && AxsIslandFolderLiquidApertureFindDescendant(child, scalingClass, 3))
            return child;
    }
    if (firstEligible) return firstEligible;
    return container; // Original orchestration falls back to the container itself.
}

static AxsIslandFolderLiquidApertureState * _Nullable
AxsIslandFolderLiquidApertureGetState(UIView *container, BOOL create) {
    if (!container) return nil;
    AxsIslandFolderLiquidApertureState *state = objc_getAssociatedObject(
        container, &AxsIslandFolderLiquidApertureStateKey);
    if (!state && create) {
        state = [AxsIslandFolderLiquidApertureState new];
        state.container = container;
        state.changes = [NSMutableArray array];
        objc_setAssociatedObject(container, &AxsIslandFolderLiquidApertureStateKey,
                                 state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (state) {
        if (!AxsIslandFolderLiquidApertureContainers)
            AxsIslandFolderLiquidApertureContainers = [NSHashTable weakObjectsHashTable];
        [AxsIslandFolderLiquidApertureContainers addObject:container];
    }
    return state;
}
static BOOL AxsIslandFolderLiquidApertureLiveInContainer(
        AxsIslandFolderLiquidApertureState *state, UIView *target) {
    UIView *container = state.container;
    return target && container && (target == container || [target isDescendantOfView:container]);
}
static AxsIslandFolderLiquidApertureChange * _Nullable
AxsIslandFolderLiquidApertureChangeFor(AxsIslandFolderLiquidApertureState *state,
                                           UIView *target) {
    for (AxsIslandFolderLiquidApertureChange *change in state.changes)
        if (change.target == target && change.kind == AxsIslandFolderLiquidApertureChangeHidden &&
            change.installed) return change;
    return nil;
}
static BOOL AxsIslandFolderLiquidApertureObjectValuesEqual(id a, id b) {
    return a == b || (a && b && [a isEqual:b]);
}
static BOOL AxsIslandFolderLiquidApertureCGColorsEqual(CGColorRef a, CGColorRef b) {
    return a == b || (!a && !b) || (a && b && CGColorEqualToColor(a, b));
}
static AxsIslandFolderLiquidApertureChange * _Nullable
AxsIslandFolderLiquidApertureChangeForKind(AxsIslandFolderLiquidApertureState *state,
        UIView *target, AxsIslandFolderLiquidApertureChangeKind kind) {
    for (AxsIslandFolderLiquidApertureChange *change in state.changes)
        if (change.target == target && change.kind == kind && change.installed) return change;
    return nil;
}
static BOOL AxsIslandFolderLiquidApertureRestoreOne(
        AxsIslandFolderLiquidApertureState *state,
        AxsIslandFolderLiquidApertureChange *change) {
    if (!change.installed) return YES;
    // Only the live state's own entries may be restored; the target itself may
    // already be detached from the aperture and still needs exact restoration.
    if (!state || ![state.changes containsObject:change]) {
        change.installed = NO;
        return YES;
    }
    UIView *target = change.target;
    CALayer *layer = change.layer;
    if (!target || !layer || target.layer != layer) {
        // Both kinds restore the exact weakly journaled UIView, including an
        // evidenced sibling background parent or a view detached by replacement.
        // Per-property comparisons below still guard ownership.
        change.installed = NO;
        return YES;
    }
    @try {
        if (change.kind == AxsIslandFolderLiquidApertureChangeHostAppearance) {
            BOOL complete = YES;
            const BOOL liveClips = target.clipsToBounds;
            const BOOL liveMasks = layer.masksToBounds;
            const BOOL clipsOwned = liveClips == change.appliedHostClipsToBounds;
            const BOOL masksOwned = liveMasks == change.appliedHostMasksToBounds;
            const CGFloat liveBorderWidth = layer.borderWidth;
            CGColorRef liveBorderColor = layer.borderColor;
            const BOOL borderWidthOwned = liveBorderWidth == change.appliedHostBorderWidth;
            const BOOL borderColorOwned = AxsIslandFolderLiquidApertureCGColorsEqual(
                liveBorderColor, change.appliedHostBorderColor.CGColor);

            // UIView.clipsToBounds and layer.masksToBounds are coupled on UIKit.
            // Snapshot both live values; if restoring one setter mutates an
            // externally changed alias, put that external value back.
            if (clipsOwned) {
                target.clipsToBounds = change.originalHostClipsToBounds;
                if (target.clipsToBounds != change.originalHostClipsToBounds) complete = NO;
            }
            if (target.layer == layer) {
                if (masksOwned) {
                    layer.masksToBounds = change.originalHostMasksToBounds;
                    if (layer.masksToBounds != change.originalHostMasksToBounds) complete = NO;
                } else if (clipsOwned && layer.masksToBounds != liveMasks) {
                    layer.masksToBounds = liveMasks;
                    if (layer.masksToBounds != liveMasks) complete = NO;
                }
                if (!clipsOwned && masksOwned && target.clipsToBounds != liveClips) {
                    target.clipsToBounds = liveClips;
                    if (target.clipsToBounds != liveClips) complete = NO;
                }
            }
            if (borderWidthOwned) {
                layer.borderWidth = change.originalHostBorderWidth;
                if (layer.borderWidth != change.originalHostBorderWidth) complete = NO;
            }
            if (borderColorOwned) {
                CGColorRef original = change.originalHostBorderColor
                    ? change.originalHostBorderColor.CGColor : NULL;
                layer.borderColor = original;
                if (!AxsIslandFolderLiquidApertureCGColorsEqual(layer.borderColor, original))
                    complete = NO;
            }
            if (complete) change.installed = NO;
            return complete;
        }
        if (change.kind == AxsIslandFolderLiquidApertureChangeNeutralization) {
            BOOL complete = YES;
            UIColor *viewColorBefore = target.backgroundColor;
            BOOL viewColorOwned = AxsIslandFolderLiquidApertureObjectValuesEqual(
                viewColorBefore, change.appliedViewBackgroundColor);
            BOOL layerColorOwned = layer.backgroundColor == NULL;
            UIColor *layerColorBefore = layer.backgroundColor
                ? [UIColor colorWithCGColor:layer.backgroundColor] : nil;

            if (target.opaque == change.appliedOpaque) {
                target.opaque = change.originalOpaque;
                if (target.opaque != change.originalOpaque) complete = NO;
            }
            if (viewColorOwned) {
                target.backgroundColor = change.originalViewBackgroundColor;
                if (!AxsIslandFolderLiquidApertureObjectValuesEqual(
                        target.backgroundColor, change.originalViewBackgroundColor)) complete = NO;
            }
            // UIView.backgroundColor can mutate layer.backgroundColor as a side effect.
            if (target.layer == layer && (layerColorOwned || viewColorOwned)) {
                BOOL viewSetterChangedLayer = viewColorOwned &&
                    !AxsIslandFolderLiquidApertureObjectValuesEqual(
                        layer.backgroundColor ? [UIColor colorWithCGColor:layer.backgroundColor] : nil,
                        layerColorBefore);
                if (layerColorOwned || viewSetterChangedLayer) {
                    // If the layer color was externally non-null before the
                    // UIView setter, restore that live value rather than the
                    // older journal baseline. Otherwise restore our baseline.
                    CGColorRef original = layerColorOwned
                        ? (change.originalLayerBackgroundColor
                            ? (__bridge CGColorRef)change.originalLayerBackgroundColor : NULL)
                        : (layerColorBefore ? layerColorBefore.CGColor : NULL);
                    layer.backgroundColor = original;
                    if ((original == NULL) != (layer.backgroundColor == NULL) ||
                        (original && layer.backgroundColor &&
                         !CGColorEqualToColor(original, layer.backgroundColor))) complete = NO;
                }
            }
            if (change.filtersOwned) @try {
                id current = [layer valueForKey:@"filters"];
                if (current == nil && change.originalFilters) {
                    [layer setValue:change.originalFilters forKey:@"filters"];
                    if (!AxsIslandFolderLiquidApertureObjectValuesEqual(
                            [layer valueForKey:@"filters"], change.originalFilters)) complete = NO;
                }
            } @catch (__unused NSException *exception) { complete = NO; }
            if (change.backgroundFiltersOwned) @try {
                id current = [layer valueForKey:@"backgroundFilters"];
                if (current == nil && change.originalBackgroundFilters) {
                    [layer setValue:change.originalBackgroundFilters forKey:@"backgroundFilters"];
                    if (!AxsIslandFolderLiquidApertureObjectValuesEqual(
                            [layer valueForKey:@"backgroundFilters"], change.originalBackgroundFilters))
                        complete = NO;
                }
            } @catch (__unused NSException *exception) { complete = NO; }
            if (complete) change.installed = NO;
            return complete;
        }
        BOOL ownsView = target.hidden == change.appliedViewHidden;
        BOOL ownsLayer = layer.hidden == change.appliedLayerHidden;
        BOOL externalLayerValue = layer.hidden;
        if (ownsView) target.hidden = change.originalViewHidden;
        if (target.layer != layer) { change.installed = NO; return YES; }
        if (ownsLayer) layer.hidden = change.originalLayerHidden;
        else if (ownsView && layer.hidden != externalLayerValue)
            layer.hidden = externalLayerValue; // UIView.hidden also mutates its backing layer.
        BOOL viewRestored = !ownsView || target.hidden == change.originalViewHidden;
        BOOL layerRestored = ownsLayer ? layer.hidden == change.originalLayerHidden :
            layer.hidden == externalLayerValue;
        if (viewRestored && layerRestored) { change.installed = NO; return YES; }
    } @catch (__unused NSException *exception) { }
    return NO; // Keep both baselines so a later parent event can retry.
}
static BOOL AxsIslandFolderLiquidApertureRestoreChanges(
        AxsIslandFolderLiquidApertureState *state) {
    BOOL complete = YES;
    for (AxsIslandFolderLiquidApertureChange *change in state.changes.reverseObjectEnumerator)
        if (!AxsIslandFolderLiquidApertureRestoreOne(state, change)) complete = NO;
    NSMutableArray *pending = [NSMutableArray array];
    for (AxsIslandFolderLiquidApertureChange *change in state.changes)
        if (change.installed) [pending addObject:change];
    state.changes = pending;
    return complete && pending.count == 0;
}
static BOOL AxsIslandFolderLiquidApertureNeutralize(
        AxsIslandFolderLiquidApertureState *state, UIView *target) {
    if (!target || !AxsIslandFolderLiquidApertureLiveInContainer(state, target)) return NO;
    @try {
        CALayer *layer = target.layer;
        if (!layer) return NO;
        AxsIslandFolderLiquidApertureChange *change =
            AxsIslandFolderLiquidApertureChangeForKind(
                state, target, AxsIslandFolderLiquidApertureChangeNeutralization);
        BOOL opaque = target.opaque;
        UIColor *viewColor = target.backgroundColor;
        CGColorRef layerColor = layer.backgroundColor;
        // Snapshot baselines before mutation; a failed read aborts this target
        // before writes, rather than silently claiming a complete neutralization.
        id filters = [[layer valueForKey:@"filters"] copy];
        id backgroundFilters = [[layer valueForKey:@"backgroundFilters"] copy];
        if (!change) {
            if (state.changes.count >= 8) return NO;
            change = [AxsIslandFolderLiquidApertureChange new];
            change.kind = AxsIslandFolderLiquidApertureChangeNeutralization;
            change.target = target;
            change.layer = layer;
            change.originalOpaque = opaque;
            change.originalViewBackgroundColor = viewColor;
            if (layerColor) change.originalLayerBackgroundColor =
                CFBridgingRelease(CGColorCreateCopy(layerColor));
            change.originalFilters = filters;
            change.originalBackgroundFilters = backgroundFilters;
            change.filtersOwned = YES;
            change.backgroundFiltersOwned = YES;
            [state.changes addObject:change];
        } else {
            if (change.layer != layer) return NO; // Real identity change still fails closed.
            // UIKit may write the stock background again during a morph. The
            // original clears it on each event; this is not a renderer failure.
            // Rebase only a rewritten property; keep the earlier baseline for
            // values still equal to the last neutral write.
            if (opaque != change.appliedOpaque) change.originalOpaque = opaque;
            BOOL viewRewritten = !AxsIslandFolderLiquidApertureObjectValuesEqual(
                viewColor, change.appliedViewBackgroundColor);
            if (viewRewritten) change.originalViewBackgroundColor = viewColor;
            if (viewRewritten || layerColor != NULL)
                change.originalLayerBackgroundColor = layerColor
                    ? CFBridgingRelease(CGColorCreateCopy(layerColor)) : nil;
            if (!change.filtersOwned || filters != nil) change.originalFilters = filters;
            if (!change.backgroundFiltersOwned || backgroundFilters != nil)
                change.originalBackgroundFilters = backgroundFilters;
        }
        change.appliedOpaque = NO;
        change.appliedViewBackgroundColor = UIColor.clearColor;
        change.installed = YES;
        if (target.opaque) target.opaque = NO;
        if (!AxsIslandFolderLiquidApertureObjectValuesEqual(
                target.backgroundColor, UIColor.clearColor)) target.backgroundColor = UIColor.clearColor;
        if (target.layer != layer) return NO;
        if (layer.backgroundColor != NULL) layer.backgroundColor = NULL;
        // As in original 2e248, filter writes are best-effort and isolated per key;
        // opaque and color neutralization remain independently effective.
        @try { [layer setValue:nil forKey:@"filters"]; }
        @catch (__unused NSException *exception) { }
        @try { [layer setValue:nil forKey:@"backgroundFilters"]; }
        @catch (__unused NSException *exception) { }
        UIColor *appliedViewColor = target.backgroundColor;
        return !target.opaque && (!appliedViewColor ||
            AxsIslandFolderLiquidApertureObjectValuesEqual(appliedViewColor, UIColor.clearColor)) &&
            target.layer == layer && layer.backgroundColor == NULL;
    } @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsIslandFolderLiquidApertureApplyHostAppearance(
        AxsIslandFolderLiquidApertureState *state, UIView *host,
        BOOL inactive, BOOL dark, BOOL applyBorder) {
    if (!host || !AxsIslandFolderLiquidApertureLiveInContainer(state, host)) return NO;
    @try {
        CALayer *layer = host.layer;
        if (!layer) return NO;
        AxsIslandFolderLiquidApertureChange *change =
            AxsIslandFolderLiquidApertureChangeForKind(
                state, host, AxsIslandFolderLiquidApertureChangeHostAppearance);
        const BOOL clips = host.clipsToBounds;
        const BOOL masks = layer.masksToBounds;
        const CGFloat borderWidth = layer.borderWidth;
        CGColorRef borderColor = layer.borderColor;
        if (!change) {
            if (state.changes.count >= 8) return NO;
            change = [AxsIslandFolderLiquidApertureChange new];
            change.kind = AxsIslandFolderLiquidApertureChangeHostAppearance;
            change.target = host;
            change.layer = layer;
            change.originalHostClipsToBounds = clips;
            change.originalHostMasksToBounds = masks;
            change.originalHostBorderWidth = borderWidth;
            change.originalHostBorderColor = borderColor
                ? [UIColor colorWithCGColor:borderColor] : nil;
            // Border is still unmodified during the pre-render clip stage.
            change.appliedHostBorderWidth = borderWidth;
            change.appliedHostBorderColor = change.originalHostBorderColor;
            [state.changes addObject:change];
        } else {
            if (change.layer != layer) return NO;
            if (clips != change.appliedHostClipsToBounds ||
                masks != change.appliedHostMasksToBounds) {
                // A rewrite of either alias rebases the coupled pair together.
                change.originalHostClipsToBounds = clips;
                change.originalHostMasksToBounds = masks;
            }
            if (borderWidth != change.appliedHostBorderWidth)
                change.originalHostBorderWidth = borderWidth;
            if (!AxsIslandFolderLiquidApertureCGColorsEqual(
                    borderColor, change.appliedHostBorderColor.CGColor))
                change.originalHostBorderColor = borderColor
                    ? [UIColor colorWithCGColor:borderColor] : nil;
        }
        // Set intended values before setters so a partial write/exception can
        // still be recognized and restored by the journal.
        change.appliedHostClipsToBounds = YES;
        change.appliedHostMasksToBounds = YES;
        UIColor *border = nil;
        if (applyBorder) {
            border = [UIColor colorWithWhite:1.0 alpha:
                inactive ? 0.0 : (dark ? 0.24 : 0.34)];
            change.appliedHostBorderWidth = inactive ? 0.0 : 0.8;
            change.appliedHostBorderColor = border;
        }
        change.installed = YES;
        host.clipsToBounds = YES;
        if (host.layer != layer) return NO;
        layer.masksToBounds = YES;
        if (applyBorder) {
            layer.borderWidth = change.appliedHostBorderWidth;
            layer.borderColor = border.CGColor;
        }
        return host.layer == layer && host.clipsToBounds && layer.masksToBounds &&
            (!applyBorder || (layer.borderWidth == (inactive ? 0.0 : 0.8) &&
             AxsIslandFolderLiquidApertureCGColorsEqual(
                 layer.borderColor, change.appliedHostBorderColor.CGColor)));
    } @catch (__unused NSException *exception) { return NO; }
}
// Exact role predicates at 0x2a774..0x2a8e0: controller background parents
// are hidden unless identical to root; the selected MTMaterialView is hidden
// unless it is the aperture container. Protect the host/foreground and ancestors.
static BOOL AxsIslandFolderLiquidApertureBackgroundTargetAllowed(
        AxsIslandFolderLiquidApertureState *state, UIView *host, UIView *target) {
    if (!state || !target) return NO;
    UIView *container = state.container;
    if (!container || !host || target == host ||
        target == container || target == state.glass ||
        [container isDescendantOfView:target] || [host isDescendantOfView:target] ||
        (state.glass && [state.glass isDescendantOfView:target])) return NO;
    if (target == state.backgroundParent || target == state.subbackgroundParent)
        return target != state.rootParent;
    Class materialClass = NSClassFromString(@"MTMaterialView");
    return materialClass && [target isKindOfClass:materialClass];
}
static BOOL AxsIslandFolderLiquidApertureSetHidden(
        AxsIslandFolderLiquidApertureState *state, UIView *target) {
    if (!AxsIslandFolderLiquidApertureBackgroundTargetAllowed(state, state.host, target)) return NO;
    CALayer *layer = target.layer;
    if (!layer) return NO;
    AxsIslandFolderLiquidApertureChange *change =
        AxsIslandFolderLiquidApertureChangeFor(state, target);
    @try {
        BOOL viewValue = target.hidden;
        BOOL layerValue = layer.hidden;
        if (!change) {
            if (viewValue && layerValue) return YES;
            if (state.changes.count >= 8) return NO;
            change = [AxsIslandFolderLiquidApertureChange new];
            change.target = target;
            change.layer = layer;
            change.originalViewHidden = viewValue;
            change.originalLayerHidden = layerValue;
            [state.changes addObject:change];
        } else if (change.layer != layer || viewValue != change.appliedViewHidden ||
                   layerValue != change.appliedLayerHidden) {
            // UIKit changed one half of the pair; rebase both current values.
            change.layer = layer;
            change.originalViewHidden = viewValue;
            change.originalLayerHidden = layerValue;
        }
        change.appliedViewHidden = YES;
        change.appliedLayerHidden = YES;
        change.installed = YES;
        if (!target.hidden) target.hidden = YES;
        if (target.layer != layer) return NO;
        if (!layer.hidden) layer.hidden = YES;
        return target.hidden && layer.hidden;
    } @catch (__unused NSException *exception) { return NO; }
}
static void AxsIslandFolderLiquidApertureDetachGlass(
        AxsIslandFolderLiquidApertureState *state) {
    UIView *container = state.container;
    if (container) AxsIslandFolderLiquidApertureGlowRemove(container);
    [state.glass removeFromSuperview];
}
static void AxsIslandFolderLiquidApertureDropState(
        AxsIslandFolderLiquidApertureState *state) {
    UIView *container = state.container;
    AxsIslandFolderLiquidApertureDetachGlass(state);
    if (container) {
        objc_setAssociatedObject(container, &AxsIslandFolderLiquidApertureStateKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [AxsIslandFolderLiquidApertureContainers removeObject:container];
    }
}
static void AxsIslandFolderLiquidApertureRestoreState(
        AxsIslandFolderLiquidApertureState *state) {
    if (!state) return;
    AxsIslandFolderLiquidApertureDetachGlass(state);
    state.pendingRestore = !AxsIslandFolderLiquidApertureRestoreChanges(state);
    if (!state.pendingRestore) AxsIslandFolderLiquidApertureDropState(state);
}
static NSArray<UIView *> *AxsIslandFolderLiquidAperturePureBackgrounds(
        AxsIslandFolderLiquidApertureState *state, UIView *host) {
    // Original controller callback hides its two dedicated background parents
    // as well as the first material found in subbackground/background/root order.
    NSMutableArray<UIView *> *targets = [NSMutableArray array];
    for (UIView *parent in @[state.backgroundParent ?: (id)NSNull.null,
                             state.subbackgroundParent ?: (id)NSNull.null]) {
        if (parent == (id)NSNull.null) continue;
        if (AxsIslandFolderLiquidApertureBackgroundTargetAllowed(state, host, parent) &&
            ![targets containsObject:parent]) [targets addObject:parent];
    }
    UIView *material = AxsIslandFolderLiquidApertureFindMaterial(state.subbackgroundParent);
    if (!material) material = AxsIslandFolderLiquidApertureFindMaterial(state.backgroundParent);
    if (!material) material = AxsIslandFolderLiquidApertureFindMaterial(state.rootParent);
    if (AxsIslandFolderLiquidApertureBackgroundTargetAllowed(state, host, material) &&
        ![targets containsObject:material]) [targets addObject:material];
    return targets;
}
static void AxsIslandFolderLiquidApertureRestoreStaleBackgrounds(
        AxsIslandFolderLiquidApertureState *state, NSArray<UIView *> *keep) {
    for (AxsIslandFolderLiquidApertureChange *change in state.changes.copy) {
        UIView *target = change.target;
        if (target && [keep containsObject:target]) continue;
        (void)AxsIslandFolderLiquidApertureRestoreOne(state, change);
    }
    NSMutableArray *pending = [NSMutableArray array];
    for (AxsIslandFolderLiquidApertureChange *change in state.changes)
        if (change.installed) [pending addObject:change];
    state.changes = pending;
}
static BOOL AxsIslandFolderLiquidApertureHasPendingOutside(
        AxsIslandFolderLiquidApertureState *state, NSArray<UIView *> *keep) {
    for (AxsIslandFolderLiquidApertureChange *change in state.changes) {
        UIView *target = change.target;
        if (change.installed && (!target || ![keep containsObject:target])) return YES;
    }
    return NO;
}
static void AxsIslandFolderLiquidApertureApplyInner(
        UIView *container, UIView *root, UIView *background, UIView *subbackground) {
    AxsIslandFolderLiquidApertureState *state =
        AxsIslandFolderLiquidApertureGetState(container, YES);
    if (root) state.rootParent = root;
    if (background) state.backgroundParent = background;
    if (subbackground) state.subbackgroundParent = subbackground;

    AxsIslandFolderLiquidSettings settings = AxsIslandFolderLiquidCurrentSettings();
    if (!settings.enabled || !settings.dynamicIslandEnabled || !container.window) {
        AxsIslandFolderLiquidApertureRestoreState(state);
        return;
    }
    if (state.pendingRestore) {
        // Never rebuild over a partially restored transaction. Retry the exact
        // journaled writes first, keeping the glass detached until they settle.
        AxsIslandFolderLiquidApertureDetachGlass(state);
        if (!AxsIslandFolderLiquidApertureRestoreChanges(state)) return;
        state.pendingRestore = NO;
    }
    UIView *host = AxsIslandFolderLiquidApertureFindClippingHost(container, state.glass);
    CGRect bounds = host.bounds;
    CGFloat width = CGRectGetWidth(bounds), height = CGRectGetHeight(bounds);
    if (!host.window || !isfinite(width) || !isfinite(height) || width <= 1.0 || height <= 1.0 ||
        width > 4096.0 || height > 4096.0) {
        AxsIslandFolderLiquidApertureRestoreState(state);
        return;
    }

    NSArray<UIView *> *backgrounds = AxsIslandFolderLiquidAperturePureBackgrounds(state, host);
    NSMutableArray<UIView *> *ownedTargets = [NSMutableArray arrayWithObjects:container, host, nil];
    for (UIView *backgroundView in backgrounds)
        if (![ownedTargets containsObject:backgroundView]) [ownedTargets addObject:backgroundView];
    if (state.host != host) {
        AxsIslandFolderLiquidApertureDetachGlass(state);
        AxsIslandFolderLiquidApertureRestoreStaleBackgrounds(state, @[]);
        state.host = host;
    }
    AxsIslandFolderLiquidApertureRestoreStaleBackgrounds(state, ownedTargets);
    if (AxsIslandFolderLiquidApertureHasPendingOutside(state, ownedTargets)) {
        state.pendingRestore = YES;
        AxsIslandFolderLiquidApertureDetachGlass(state);
        return;
    }

    if (!state.glass) {
        state.glass = [AxsIslandFolderLiquidNativeView axs_homeBackdropCreateWithFrame:
            CGRectMake(0.0, 0.0, width, height)];
        if (!state.glass) {
            AxsIslandFolderLiquidApertureRestoreState(state);
            return;
        }
        // Select the recovered Aperture visibility ownership before any
        // override setter can synchronously invoke native rendering.
        state.glass.AxsIslandFolderLiquidNative_apertureOriginalSemantics = YES;
        state.glass.userInteractionEnabled = NO;
        state.glass.opaque = NO;
    }
    AxsIslandFolderLiquidNativeView *glass = state.glass;
    CGFloat heightScale = [NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:
        (NSOperatingSystemVersion){17, 0, 0}] ? 4.0 : 12.0;
    glass.blurRadiusOverride = @(heightScale * settings.blur);
    glass.refractionStrengthOverride = @(40.0 * settings.dispersion);
    glass.refractionHeightOverride = @(1.0 + 22.0 * settings.refractionThickness);

    @try {
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        glass.frame = CGRectMake(0.0, 0.0, width, height);
        glass.bounds = CGRectMake(0.0, 0.0, width, height);
        glass.contentScaleFactor = MAX(1.0, host.window.screen.scale);
        glass.layer.contentsScale = MAX(1.0, host.window.screen.scale);
        glass.layer.cornerRadius = MIN(MAX(0.0, host.layer.cornerRadius), MIN(width, height) * 0.5);
        glass.layer.cornerCurve = host.layer.cornerCurve ?: kCACornerCurveCircular;
        glass.layer.maskedCorners = host.layer.maskedCorners;
        // Original glass root is unclipped; only its content and the host clip.
        // A model-radius root clip would cut the copied presentation animation.
        glass.clipsToBounds = NO;
        BOOL success = YES;
        // Preserve the recovered inactive semantics for the rendered surface.
        BOOL inactive = container.hidden || container.alpha <= 0.01;
        if (!inactive) inactive = host.hidden || host.alpha <= 0.01;
        glass.hidden = inactive;
        glass.layer.mask = nil;
        if (success) {
            // Original 0x2bc10/0x2bc18 -> 0x2e248: these two views only, no recursion.
            success = AxsIslandFolderLiquidApertureNeutralize(state, container);
            if (success && host != container)
                success = AxsIslandFolderLiquidApertureNeutralize(state, host);
        }
        if (success) {
            // Preserve the original order: neutralize first, then add the
            // black soft-alpha Glow beneath the glass, without owning media.
            UIView *glow = AxsIslandFolderLiquidApertureGlowUpdate(
                container, host, inactive, settings.dynamicIslandGlowEnabled,
                1.0);
            // Original 0x2b684 uses insertSubview:atIndex:, not a layer-only mount.
            // Keep a directly mounted Glow at index 0 and place glass immediately above it.
            NSUInteger glassIndex = (glow && glow.superview == host) ? 1U : 0U;
            NSUInteger currentIndex = [host.subviews indexOfObjectIdenticalTo:glass];
            if (glass.superview != host || currentIndex != glassIndex)
                [host insertSubview:glass atIndex:glassIndex];
            success = glass.superview == host && glass.layer.superlayer == host.layer;
            if (success) {
                // Original 0x2c00c..0x2c01c clips the selected host before updating glass.
                success = AxsIslandFolderLiquidApertureApplyHostAppearance(
                    state, host, inactive, NO, NO);
            }
            if (success)
                success = [glass axs_homeBackdropUpdateApertureForHost:host style:1];
            success = success && glass.superview == host && glass.layer.superlayer == host.layer;
        }
        if (success) {
            for (UIView *material in backgrounds)
                if (!AxsIslandFolderLiquidApertureSetHidden(state, material)) success = NO;
            if (success) {
                BOOL dark = host.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
                success = AxsIslandFolderLiquidApertureApplyHostAppearance(
                    state, host, inactive, dark, YES);
            }
        }
        [CATransaction commit];
        if (!success) AxsIslandFolderLiquidApertureRestoreState(state);
        else {
            state.window = container.window;
            state.pendingRestore = NO;
        }
    } @catch (__unused NSException *exception) {
        @try { [CATransaction commit]; } @catch (__unused NSException *ignored) { }
        AxsIslandFolderLiquidApertureRestoreState(state);
    }
}
static void AxsIslandFolderLiquidApertureEnqueue(
        AxsIslandFolderLiquidApertureWork *work) {
    if (!work || !NSThread.isMainThread) return;
    if (!AxsIslandFolderLiquidApertureFollowups)
        AxsIslandFolderLiquidApertureFollowups = [NSMutableArray array];
    for (AxsIslandFolderLiquidApertureWork *queued in AxsIslandFolderLiquidApertureFollowups) {
        if (queued.kind != work.kind) continue;
        if (work.kind == AxsIslandFolderLiquidApertureDispatchWork) {
            if (queued.object == work.object && queued.event == work.event) return;
        } else if (queued.container == work.container) {
            // Keep the newest nonnil route evidence while preserving earlier inputs
            // when the nested caller only requested a container rescan.
            if (work.root) queued.root = work.root;
            if (work.background) queued.background = work.background;
            if (work.subbackground) queued.subbackground = work.subbackground;
            return;
        }
    }
    if (AxsIslandFolderLiquidApertureFollowups.count >=
        AxsIslandFolderLiquidApertureFollowupCapacity) {
        // A real cap: replace the oldest coalesced request rather than allowing
        // recursion to grow without bound or silently refusing the latest rescan.
        [AxsIslandFolderLiquidApertureFollowups removeObjectAtIndex:0];
    }
    [AxsIslandFolderLiquidApertureFollowups addObject:work];
}
static BOOL AxsIslandFolderLiquidApertureWasProcessed(
        NSArray<NSDictionary *> *seen, AxsIslandFolderLiquidApertureWorkKind kind,
        id object, AxsIslandFolderLiquidApertureEvent event) {
    for (NSDictionary *entry in seen) {
        if (entry[@"kind"] && [entry[@"kind"] unsignedIntegerValue] == kind &&
            entry[@"object"] == object &&
            (kind != AxsIslandFolderLiquidApertureDispatchWork ||
             [entry[@"event"] unsignedIntegerValue] == event)) return YES;
    }
    return NO;
}
static void AxsIslandFolderLiquidApertureDrain(void) {
    if (!NSThread.isMainThread || !AxsIslandFolderLiquidApertureDrainScheduled) return;
    AxsIslandFolderLiquidApertureDrainScheduled = NO;
    if (AxsIslandFolderLiquidApertureReconciling || AxsIslandFolderLiquidApertureDraining)
        return; // The active outer apply schedules one new drain from its finally block.
    AxsIslandFolderLiquidApertureDraining = YES;
    NSMutableArray<NSDictionary *> *seen = [NSMutableArray array];
    NSUInteger processed = 0;
    while (AxsIslandFolderLiquidApertureFollowups.count &&
           processed < AxsIslandFolderLiquidApertureDrainLimit) {
        AxsIslandFolderLiquidApertureWork *work =
            AxsIslandFolderLiquidApertureFollowups.firstObject;
        [AxsIslandFolderLiquidApertureFollowups removeObjectAtIndex:0];
        ++processed;
        id object = work.kind == AxsIslandFolderLiquidApertureDispatchWork
            ? work.object : work.container;
        if (!object || AxsIslandFolderLiquidApertureWasProcessed(
                seen, work.kind, object, work.event)) continue;
        [seen addObject:@{@"kind": @(work.kind), @"object": object,
                          @"event": @(work.event)}];
        @try {
            if (work.kind == AxsIslandFolderLiquidApertureDispatchWork) {
                AxsIslandFolderLiquidApertureDispatchNow(object, work.event);
            } else {
                AxsIslandFolderLiquidApertureApplySafe(
                    work.container, work.root, work.background, work.subbackground);
            }
        } @catch (__unused NSException *exception) {
            // Keep draining other coalesced lifecycle/rescan requests.
        }
    }
    AxsIslandFolderLiquidApertureDraining = NO;
    // One pass per generation. Requests produced by this pass stay coalesced
    // for the next genuine entry point; repeated self-generated route events
    // cannot schedule an endless chain of main-queue drains.
}
static void AxsIslandFolderLiquidApertureScheduleDrain(void) {
    if (!NSThread.isMainThread || AxsIslandFolderLiquidApertureReconciling ||
        AxsIslandFolderLiquidApertureDraining ||
        AxsIslandFolderLiquidApertureDrainScheduled ||
        AxsIslandFolderLiquidApertureFollowups.count == 0) return;
    AxsIslandFolderLiquidApertureDrainScheduled = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsIslandFolderLiquidApertureDrain();
    });
}
static void AxsIslandFolderLiquidApertureApplySafe(
        UIView *container, UIView *root, UIView *background, UIView *subbackground) {
    if (!container) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weakContainer = container;
        __weak UIView *weakRoot = root;
        __weak UIView *weakBackground = background;
        __weak UIView *weakSubbackground = subbackground;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIView *strongContainer = weakContainer;
            if (strongContainer) AxsIslandFolderLiquidApertureApplySafe(
                strongContainer, weakRoot, weakBackground, weakSubbackground);
        });
        return;
    }
    if (AxsIslandFolderLiquidApertureReconciling) {
        AxsIslandFolderLiquidApertureWork *work =
            [AxsIslandFolderLiquidApertureWork new];
        work.kind = AxsIslandFolderLiquidApertureApplyWork;
        work.container = container;
        work.root = root;
        work.background = background;
        work.subbackground = subbackground;
        AxsIslandFolderLiquidApertureEnqueue(work);
        return;
    }
    AxsIslandFolderLiquidApertureReconciling = YES;
    @try {
        @try {
            AxsIslandFolderLiquidApertureApplyInner(container, root, background, subbackground);
        } @catch (__unused NSException *exception) {
            AxsIslandFolderLiquidApertureState *state = nil;
            @try { state = objc_getAssociatedObject(container, &AxsIslandFolderLiquidApertureStateKey); }
            @catch (__unused NSException *ignored) { }
            if (state) {
                @try { AxsIslandFolderLiquidApertureRestoreState(state); }
                @catch (__unused NSException *ignored) { state.pendingRestore = YES; }
            }
        }
    } @finally {
        AxsIslandFolderLiquidApertureReconciling = NO;
        AxsIslandFolderLiquidApertureScheduleDrain();
    }
}

static void AxsIslandFolderLiquidApertureDispatch(id object,
        AxsIslandFolderLiquidApertureEvent event) {
    if (!object) return;
    if (event != AxsIslandFolderLiquidApertureControllerEvent &&
        !AxsIslandFolderLiquidApertureIsUIView(object)) return;
    if (!NSThread.isMainThread) {
        __weak id weakObject = object;
        dispatch_async(dispatch_get_main_queue(), ^{
            id strongObject = weakObject;
            if (strongObject) AxsIslandFolderLiquidApertureDispatch(strongObject, event);
        });
        return;
    }
    if (AxsIslandFolderLiquidApertureReconciling) {
        AxsIslandFolderLiquidApertureWork *work =
            [AxsIslandFolderLiquidApertureWork new];
        work.kind = AxsIslandFolderLiquidApertureDispatchWork;
        work.object = object;
        work.event = event;
        AxsIslandFolderLiquidApertureEnqueue(work);
        return;
    }
    AxsIslandFolderLiquidApertureDispatchNow(object, event);
    AxsIslandFolderLiquidApertureScheduleDrain();
}
static void AxsIslandFolderLiquidApertureDispatchNow(id object,
        AxsIslandFolderLiquidApertureEvent event) {
    @try {
        if (event == AxsIslandFolderLiquidApertureControllerEvent) {
            UIView *root = AxsIslandFolderLiquidApertureReadRouteValue(
                object, "_containerParent", "containerParent", "containerParent");
            UIView *background = AxsIslandFolderLiquidApertureReadRouteValue(
                object, "_containerBackgroundParent", "containerBackgroundParent",
                "containerBackgroundParent");
            UIView *subbackground = AxsIslandFolderLiquidApertureReadRouteValue(
                object, "_containerSubBackgroundParent", "containerSubBackgroundParent",
                "containerSubBackgroundParent");
            UIView *container = AxsIslandFolderLiquidApertureFindContainer(root);
            if (container) AxsIslandFolderLiquidApertureApplySafe(
                container, root, background, subbackground);
        } else {
            UIView *container = (UIView *)object;
            if (event == AxsIslandFolderLiquidApertureCurtainEvent) {
                container = nil;
                // Original helper checks self and up to eleven parents.
                UIView *cursor = object;
                Class target = objc_getClass("SBSystemApertureContainerView");
                for (NSUInteger depth = 0; cursor && target && depth <= 11; ++depth) {
                    if ([cursor isKindOfClass:target]) { container = cursor; break; }
                    cursor = cursor.superview;
                }
            }
            if (container && [container isKindOfClass:
                    objc_getClass("SBSystemApertureContainerView")]) {
                AxsIslandFolderLiquidApertureApplySafe(container, nil, nil, nil);
            }
        }
    } @catch (__unused NSException *exception) {
        // Preserve the system call; ApplySafe owns rollback and pending restore.
    }
}
static BOOL AxsIslandFolderLiquidApertureMethodSignature(
        Method method, AxsIslandFolderLiquidApertureArgKind expected) {
    if (!method || method_getNumberOfArguments(method) !=
        (expected == AxsIslandFolderLiquidApertureArgNone ? 2U : 3U)) return NO;
    char returnType[32] = {0}, selfType[32] = {0}, commandType[32] = {0}, argumentType[32] = {0};
    method_getReturnType(method, returnType, sizeof(returnType));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, commandType, sizeof(commandType));
    if (AxsIslandFolderLiquidApertureUnqualify(returnType)[0] != 'v' ||
        AxsIslandFolderLiquidApertureUnqualify(selfType)[0] != '@' ||
        AxsIslandFolderLiquidApertureUnqualify(commandType)[0] != ':') return NO;
    if (expected == AxsIslandFolderLiquidApertureArgNone) return YES;
    method_getArgumentType(method, 2, argumentType, sizeof(argumentType));
    const char *arg = AxsIslandFolderLiquidApertureUnqualify(argumentType);
    if (!arg) return NO;
    if (expected == AxsIslandFolderLiquidApertureArgBool)
        return arg[0] == 'B' || arg[0] == 'c' || arg[0] == 'C';
    return expected == AxsIslandFolderLiquidApertureArgCGFloat &&
        strcmp(arg, @encode(CGFloat)) == 0 && sizeof(CGFloat) == sizeof(double);
}
static BOOL AxsIslandFolderLiquidApertureInstallOne(
        AxsIslandFolderLiquidApertureHookSlot *slot) {
    if (slot->installed) {
        return YES;
    }
    Class cls = objc_getClass(slot->className);
    SEL selector = sel_registerName(slot->selectorName);
    Method method = cls ? class_getInstanceMethod(cls, selector) : NULL;
    if (!cls || !selector || !method || !AxsIslandFolderLiquidApertureMethodSignature(
            method, slot->argumentKind)) {
        return NO;
    }
    const char *types = method_getTypeEncoding(method);
    IMP prior = method_getImplementation(method);
    if (!types || !prior) {
        return NO;
    }
    slot->owner = cls;
    slot->selector = selector;
    slot->original = prior;
    IMP replacement = NULL;
    if (slot->argumentKind == AxsIslandFolderLiquidApertureArgNone) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained id object) {
            AxsIslandFolderLiquidApertureVoidIMP original =
                (AxsIslandFolderLiquidApertureVoidIMP)slot->original;
            original(object, slot->selector);
            @try { AxsIslandFolderLiquidApertureDispatch(object, slot->event); }
            @catch (__unused NSException *exception) { }
        });
    } else if (slot->argumentKind == AxsIslandFolderLiquidApertureArgBool) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained id object, BOOL value) {
            AxsIslandFolderLiquidApertureBoolIMP original =
                (AxsIslandFolderLiquidApertureBoolIMP)slot->original;
            original(object, slot->selector, value); // Preserve UIKit's requested value.
            @try { AxsIslandFolderLiquidApertureDispatch(object, slot->event); }
            @catch (__unused NSException *exception) { }
        });
    } else {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained id object, CGFloat value) {
            AxsIslandFolderLiquidApertureCGFloatIMP original =
                (AxsIslandFolderLiquidApertureCGFloatIMP)slot->original;
            original(object, slot->selector, value);
            @try { AxsIslandFolderLiquidApertureDispatch(object, slot->event); }
            @catch (__unused NSException *exception) { }
        });
    }
    if (!replacement) {
        return NO;
    }
    slot->replacement = replacement;
    (void)class_replaceMethod(cls, selector, replacement, types);
    Method installedMethod = class_getInstanceMethod(cls, selector);
    if (!installedMethod || method_getImplementation(installedMethod) != replacement) {
        imp_removeBlock(replacement);
        slot->replacement = NULL;
        return NO;
    }
    slot->installed = YES;
    return YES;
}
static void AxsIslandFolderLiquidApertureInstallOnMain(void) {
    AxsIslandFolderLiquidInstallApertureGainMapHooks();
    if (AxsIslandFolderLiquidApertureInstallEvents >=
        AxsIslandFolderLiquidApertureMaximumInstallEvents) return;
    ++AxsIslandFolderLiquidApertureInstallEvents;
    /* Install exact callbacks even when the feature is currently off; each
     * callback remains gated at reconciliation so later Settings changes work. */
    for (NSUInteger i = 0; i < AxsIslandFolderLiquidApertureHookCount; ++i)
        (void)AxsIslandFolderLiquidApertureInstallOne(
            &AxsIslandFolderLiquidApertureHooks[i]);
}
void AxsIslandFolderLiquidInstallApertureHooks(void) {
    if (NSThread.isMainThread) AxsIslandFolderLiquidApertureInstallOnMain();
    else dispatch_async(dispatch_get_main_queue(), ^{
        AxsIslandFolderLiquidApertureInstallOnMain();
    });
}
static void AxsIslandFolderLiquidApertureRefreshOnMain(void) {
    if (!NSThread.isMainThread || AxsIslandFolderLiquidApertureReconciling) return;
    AxsIslandFolderLiquidApertureInstallOnMain();
    NSArray<UIView *> *containers = AxsIslandFolderLiquidApertureContainers.allObjects.copy;
    for (UIView *container in containers) {
        AxsIslandFolderLiquidApertureState *state =
            AxsIslandFolderLiquidApertureGetState(container, NO);
        if (state) AxsIslandFolderLiquidApertureApplySafe(container, nil, nil, nil);
    }
}
void AxsIslandFolderLiquidRefreshAperture(void) {
    if (NSThread.isMainThread) AxsIslandFolderLiquidApertureRefreshOnMain();
    else dispatch_async(dispatch_get_main_queue(), ^{
        AxsIslandFolderLiquidApertureRefreshOnMain();
    });
}

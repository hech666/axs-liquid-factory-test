#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import "AxsHomeBackdropGlassTestOriginalRoutes.h"
#import "AxsHomeBackdropGlassTestAperture.h"
#import "AxsHomeBackdropGlassTestAperturePackageLayers.h"
#import "AxsHomeBackdropGlassTestWidget.h"
#import "AxsHomeBackdropGlassTestFolder.h"
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

/* The existing renderer's mesh flag; no new renderer class or backend. */
@interface AxsHomeBackdropGlassTestNativeView (AxsHomeBackdropGlassTestSearchAccess)
@property(nonatomic) BOOL AxsHomeBackdropGlassTestNative_meshEnabled;
@end

/*
 * This file is deliberately a self-contained Search specialization.  It does
 * not call generic reconciliation or keep a lifecycle journal. Existing slider
 * overrides are applied at the synchronous full-apply boundary.  The two associated values below correspond to the
 * original host glass slot and host apply-state slot, respectively.  The
 * storage keys are process-local addresses, as an Objective-C association key
 * must be; the original image's absolute addresses are not copied here.
 */
static char AxsHomeBackdropGlassTestSearchGlassKey;
static char AxsHomeBackdropGlassTestSearchCacheKey;

static Class AxsHomeBackdropGlassTestSearchAncestorClass;
static dispatch_once_t AxsHomeBackdropGlassTestSearchAncestorOnce;

/* 0xc258/0xc280: once-resolved class, then ancestors 1 through 8. */
BOOL AxsHomeBackdropGlassTestSearchMatches(UIView *host) {
    if (!host) return NO;
    NSString *name = NSStringFromClass([host class]);
    if (![name isEqualToString:@"MTMaterialView"]) return NO;
    dispatch_once(&AxsHomeBackdropGlassTestSearchAncestorOnce, ^{
        AxsHomeBackdropGlassTestSearchAncestorClass =
            NSClassFromString(@"SBFolderScrollAccessoryView");
    });
    Class ancestorClass = AxsHomeBackdropGlassTestSearchAncestorClass;
    if (!ancestorClass) return NO;
    UIView *cursor = host;
    for (NSUInteger depth = 1; depth <= 8; ++depth) {
        cursor = cursor.superview;
        if (!cursor) return NO;
        if ([cursor isKindOfClass:ancestorClass]) return YES;
    }
    return NO;
}

static void AxsHomeBackdropGlassTestSearchSetValue(id object, id value,
                                                    NSString *key) {
    if (!object || !key) return;
    @try {
        [object setValue:value forKey:key];
    } @catch (__unused NSException *exception) {
        /* Original per-KVC-write NSException catch; continue the walk. */
    }
}

static void AxsHomeBackdropGlassTestSearchSetOpaque(UIView *view, BOOL value) {
    view.opaque = value;
}

static void AxsHomeBackdropGlassTestSearchSetBackground(UIView *view,
                                                         UIColor *color) {
    view.backgroundColor = color;
}

static void AxsHomeBackdropGlassTestSearchSetLayerBackground(CALayer *layer,
                                                              CGColorRef color) {
    layer.backgroundColor = color;
}

static void AxsHomeBackdropGlassTestSearchSetLayerOpacity(CALayer *layer,
                                                           float opacity) {
    layer.opacity = opacity;
}

static void AxsHomeBackdropGlassTestSearchSetLayerHidden(CALayer *layer,
                                                          BOOL hidden) {
    layer.hidden = hidden;
}

/* These are two distinct literal NSArray objects in the original image:
 * 0x82508 = four UIView class substrings; 0x82520 = two CALayer substrings. */
static NSArray *AxsHomeBackdropGlassTestNativeViewNameParts(void) {
    static NSArray *parts;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        parts = @[@"VisualEffect", @"Backdrop", @"Material", @"Platter"];
    });
    return parts;
}
static NSArray *AxsHomeBackdropGlassTestSearchBackdropLayerNameParts(void) {
    static NSArray *parts;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        parts = @[@"VisualEffect", @"Material"];
    });
    return parts;
}

/* 0xb040.  Backdrop names take the filter + opacity + hidden path. Only
 * non-Backdrop names matching the distinct 0x82520 array take filter-clear +
 * clear-background. */
static void AxsHomeBackdropGlassTestSearchSuppressLayer(CALayer *layer,
                                                          NSInteger depth) {
    if (!layer || depth < 0) return;

    NSString *name = NSStringFromClass([layer class]);
    BOOL isBackdrop = [name rangeOfString:@"Backdrop"].location != NSNotFound;
    if (isBackdrop) {
        AxsHomeBackdropGlassTestSearchSetValue(layer, nil, @"filters");
        AxsHomeBackdropGlassTestSearchSetValue(layer, nil, @"backgroundFilters");
        AxsHomeBackdropGlassTestSearchSetValue(layer, nil, @"compositingFilter");
        AxsHomeBackdropGlassTestSearchSetLayerOpacity(layer, 0.0f);
        AxsHomeBackdropGlassTestSearchSetLayerHidden(layer, YES);
    } else {
        BOOL materialLayer = NO;
        for (NSString *part in AxsHomeBackdropGlassTestSearchBackdropLayerNameParts()) {
            if ([name rangeOfString:part].location != NSNotFound) {
                materialLayer = YES;
                break;
            }
        }
        if (materialLayer) {
            AxsHomeBackdropGlassTestSearchSetValue(layer, nil, @"filters");
            AxsHomeBackdropGlassTestSearchSetValue(layer, nil, @"backgroundFilters");
            AxsHomeBackdropGlassTestSearchSetValue(layer, nil, @"compositingFilter");
            AxsHomeBackdropGlassTestSearchSetLayerBackground(
                layer, UIColor.clearColor.CGColor);
        }
    }

    for (CALayer *child in layer.sublayers) {
        AxsHomeBackdropGlassTestSearchSuppressLayer(child, depth - 1);
    }
}

/* 0xa9bc.  The replacement layer is excluded by identity, not by class or
 * ownership prefix.  In particular, this intentionally has no budget,
 * finite-geometry, foreground, route, queue, or visibility-root gate. */
static void AxsHomeBackdropGlassTestSearchSuppressView(UIView *root,
                                                        UIView *excluded,
                                                        NSInteger depth,
                                                        BOOL preserveRoot) {
    if (!root || root == excluded || depth < 0) return;

    AxsHomeBackdropGlassTestSearchSetOpaque(root, NO);
    AxsHomeBackdropGlassTestSearchSetBackground(root, UIColor.clearColor);
    AxsHomeBackdropGlassTestSearchSetLayerBackground(root.layer,
                                                      UIColor.clearColor.CGColor);
    AxsHomeBackdropGlassTestSearchSetValue(root.layer, nil, @"filters");
    AxsHomeBackdropGlassTestSearchSetValue(root.layer, nil, @"backgroundFilters");
    AxsHomeBackdropGlassTestSearchSetValue(root.layer, nil, @"compositingFilter");

    if ([root isKindOfClass:UIVisualEffectView.class]) {
        ((UIVisualEffectView *)root).effect = nil;
    }

    NSString *name = NSStringFromClass([root class]);
    BOOL materialName = NO;
    for (NSString *part in AxsHomeBackdropGlassTestNativeViewNameParts()) {
        if ([name rangeOfString:part].location != NSNotFound) {
            materialName = YES;
            break;
        }
    }
    if (materialName) {
        AxsHomeBackdropGlassTestSearchSetValue(root, nil, @"effect");
        AxsHomeBackdropGlassTestSearchSetValue(root, nil, @"backgroundEffect");
        AxsHomeBackdropGlassTestSearchSetValue(root, nil, @"filters");
        AxsHomeBackdropGlassTestSearchSetValue(root, @0.0, @"weighting");
        AxsHomeBackdropGlassTestSearchSetValue(root, @NO, @"blurEnabled");
        AxsHomeBackdropGlassTestSearchSetValue(root, @NO, @"allowsGroupBlending");
        if (!preserveRoot) {
            AxsHomeBackdropGlassTestSearchSetLayerOpacity(root.layer, 0.0f);
            AxsHomeBackdropGlassTestSearchSetLayerHidden(root.layer, YES);
        }
    }

    CALayer *excludedLayer = excluded.layer;
    for (CALayer *child in root.layer.sublayers) {
        if (child == excludedLayer) continue;
        AxsHomeBackdropGlassTestSearchSuppressLayer(child, 4);
    }
    for (UIView *child in root.subviews) {
        if (child == excluded) continue;
        AxsHomeBackdropGlassTestSearchSuppressView(child, excluded,
                                                    depth - 1, NO);
    }
}

/* 0xddbc: ARM b.hi/fcsel hi accepts unordered. Only <=0 takes the fallback;
 * do not turn this into !(radius>0) or add finite/maximum-size tests. */
static CGFloat AxsHomeBackdropGlassTestSearchRadius(UIView *host) {
    CGFloat radius = host.layer.cornerRadius;
    if (radius <= 0.0) radius = CGRectGetHeight(host.bounds) * 0.5;
    if (radius <= 0.0) radius = 15.0;
    return radius;
}

/* 0xde3c, in instruction order. */
static void AxsHomeBackdropGlassTestSearchPrepare(UIView *host, CGFloat radius) {
    if (!host) return;
    AxsHomeBackdropGlassTestSearchSetBackground(host, UIColor.clearColor);
    AxsHomeBackdropGlassTestSearchSetLayerBackground(host.layer, NULL);
    host.layer.cornerRadius = radius;
    host.layer.masksToBounds = YES;
    host.layer.cornerCurve = kCACornerCurveContinuous;
    host.clipsToBounds = YES;
}

static BOOL AxsHomeBackdropGlassTestSearchCGRectClose(CGRect a, CGRect b) {
    if (!(fabs(CGRectGetMinX(a) - CGRectGetMinX(b)) <= 0.5)) return NO;
    if (!(fabs(CGRectGetMinY(a) - CGRectGetMinY(b)) <= 0.5)) return NO;
    if (!(fabs(CGRectGetWidth(a) - CGRectGetWidth(b)) <= 0.5)) return NO;
    return fabs(CGRectGetHeight(a) - CGRectGetHeight(b)) <= 0.5;
}

static BOOL AxsHomeBackdropGlassTestSearchStringEqual(NSString *a, NSString *b) {
    if (a == b) return YES;
    if (!a || !b) return NO;
    return [a isEqualToString:b];
}

static BOOL AxsHomeBackdropGlassTestSearchTransformClose(CGAffineTransform a,
                                                          CGAffineTransform b) {
    return fabs(a.a - b.a) <= 0.5 && fabs(a.b - b.b) <= 0.5 &&
           fabs(a.c - b.c) <= 0.5 && fabs(a.d - b.d) <= 0.5 &&
           fabs(a.tx - b.tx) <= 0.5 && fabs(a.ty - b.ty) <= 0.5;
}

static NSString *AxsHomeBackdropGlassTestSearchFillSignature(UIColor *fill) {
    if (!fill) return @"nil";
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    if (![fill getRed:&red green:&green blue:&blue alpha:&alpha]) {
        CGFloat white = 0;
        if ([fill getWhite:&white alpha:&alpha]) red = green = blue = white;
    }
    return [NSString stringWithFormat:@"%.4f:%.4f:%.4f:%.4f",
            red, green, blue, alpha];
}

@interface AxsHomeBackdropGlassTestSearchAppliedCache : NSObject
@property(nonatomic) CGRect axsHomeBackdropGlassTestSearchFrame;
@property(nonatomic) CGRect axsHomeBackdropGlassTestSearchBounds;
@property(nonatomic) CGPoint axsHomeBackdropGlassTestSearchCenter;
@property(nonatomic) CGAffineTransform axsHomeBackdropGlassTestSearchTransform;
@property(nonatomic) double axsHomeBackdropGlassTestSearchCornerRadius;
@property(nonatomic) NSInteger axsHomeBackdropGlassTestSearchStyle;
@property(nonatomic) BOOL axsHomeBackdropGlassTestSearchIsDark;
@property(nonatomic) BOOL axsHomeBackdropGlassTestSearchMeshEnabled;
@property(nonatomic) double axsHomeBackdropGlassTestSearchAlpha;
@property(nonatomic, copy, nullable) NSString *axsHomeBackdropGlassTestSearchFillSignature;
@property(nonatomic, copy, nullable) NSString *axsHomeBackdropGlassTestSearchCornerCurve;
@property(nonatomic) CACornerMask axsHomeBackdropGlassTestSearchMaskedCorners;
@property(nonatomic) BOOL axsHomeBackdropGlassTestSearchDidApply;
@end
@implementation AxsHomeBackdropGlassTestSearchAppliedCache
@end

/* The original 0x89610 value is a typed gktabjcleb applied-state object.
 * This private, prefix-namespaced class retains its complete typed field
 * tuple, rather than approximating it with a dictionary or frame-only cache. */
static BOOL AxsHomeBackdropGlassTestSearchCacheMatches(
    AxsHomeBackdropGlassTestSearchAppliedCache *cache, CGRect frame,
    CGRect bounds, CGPoint center, CGAffineTransform transform,
    CGFloat radius, NSInteger style, BOOL dark, NSString *fillSignature,
    NSString *curve, CACornerMask corners) {
    if (!cache.axsHomeBackdropGlassTestSearchDidApply) return NO;
    if (!AxsHomeBackdropGlassTestSearchCGRectClose(
            cache.axsHomeBackdropGlassTestSearchFrame, frame)) return NO;
    if (!AxsHomeBackdropGlassTestSearchCGRectClose(
            cache.axsHomeBackdropGlassTestSearchBounds, bounds)) return NO;
    CGPoint oldCenter = cache.axsHomeBackdropGlassTestSearchCenter;
    if (!(fabs(oldCenter.x - center.x) <= 0.5 &&
          fabs(oldCenter.y - center.y) <= 0.5)) return NO;
    if (!AxsHomeBackdropGlassTestSearchTransformClose(
            cache.axsHomeBackdropGlassTestSearchTransform, transform)) return NO;
    if (!(fabs(cache.axsHomeBackdropGlassTestSearchCornerRadius - radius) <= 0.5)) return NO;
    if (cache.axsHomeBackdropGlassTestSearchStyle != style) return NO;
    if (cache.axsHomeBackdropGlassTestSearchIsDark != dark) return NO;
    if (!cache.axsHomeBackdropGlassTestSearchMeshEnabled) return NO;
    if (!(fabs(cache.axsHomeBackdropGlassTestSearchAlpha - 1.0) <= 0.5)) return NO;
    if (!AxsHomeBackdropGlassTestSearchStringEqual(
            cache.axsHomeBackdropGlassTestSearchFillSignature, fillSignature)) return NO;
    if (!AxsHomeBackdropGlassTestSearchStringEqual(
            cache.axsHomeBackdropGlassTestSearchCornerCurve, curve)) return NO;
    return cache.axsHomeBackdropGlassTestSearchMaskedCorners == corners;
}

static AxsHomeBackdropGlassTestSearchAppliedCache *
AxsHomeBackdropGlassTestSearchCacheForHost(UIView *host) {
    id value = objc_getAssociatedObject(host, &AxsHomeBackdropGlassTestSearchCacheKey);
    if ([value isKindOfClass:AxsHomeBackdropGlassTestSearchAppliedCache.class])
        return value;
    AxsHomeBackdropGlassTestSearchAppliedCache *cache =
        [AxsHomeBackdropGlassTestSearchAppliedCache new];
    objc_setAssociatedObject(host, &AxsHomeBackdropGlassTestSearchCacheKey,
                             cache, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return cache;
}

/* 0x9894 setter order; didApply is written last. */
static void AxsHomeBackdropGlassTestSearchCacheStore(
    AxsHomeBackdropGlassTestSearchAppliedCache *cache, CGRect frame,
    CGRect bounds, CGPoint center, CGAffineTransform transform,
    CGFloat radius, NSInteger style, BOOL dark, NSString *fillSignature,
    NSString *curve, CACornerMask corners) {
    cache.axsHomeBackdropGlassTestSearchFrame = frame;
    cache.axsHomeBackdropGlassTestSearchBounds = bounds;
    cache.axsHomeBackdropGlassTestSearchCenter = center;
    cache.axsHomeBackdropGlassTestSearchTransform = transform;
    cache.axsHomeBackdropGlassTestSearchCornerRadius = radius;
    cache.axsHomeBackdropGlassTestSearchStyle = style;
    cache.axsHomeBackdropGlassTestSearchIsDark = dark;
    cache.axsHomeBackdropGlassTestSearchMeshEnabled = YES;
    cache.axsHomeBackdropGlassTestSearchAlpha = 1.0;
    cache.axsHomeBackdropGlassTestSearchFillSignature = fillSignature;
    cache.axsHomeBackdropGlassTestSearchCornerCurve = curve;
    cache.axsHomeBackdropGlassTestSearchMaskedCorners = corners;
    cache.axsHomeBackdropGlassTestSearchDidApply = YES;
}

/* 0x9018: copy only the original cornerRadius animations.  Existing
 * destination keys win; no animation-name rewriting or async handoff is
 * introduced. */
static void AxsHomeBackdropGlassTestSearchCopyCornerAnimations(CALayer *source,
                                                                CALayer *destination) {
    if (!source || !destination) return;
    for (NSString *key in [source animationKeys]) {
        if ([destination animationForKey:key]) continue;
        CAAnimation *animation = [source animationForKey:key];
        NSString *path = [animation isKindOfClass:CAPropertyAnimation.class]
            ? [(CAPropertyAnimation *)animation keyPath] : nil;
        if ([key rangeOfString:@"cornerRadius"].location == NSNotFound &&
            ![path isEqualToString:@"cornerRadius"]) continue;
        /* This intentionally follows 0x9018's direct copy/add sequence. */
        [destination addAnimation:[animation copy] forKey:key];
    }
}

/* 0x4c88.  Search's source and owner are the same MTMaterialView. */
static void AxsHomeBackdropGlassTestSearchApply(UIView *host,
                                                 CGFloat requestedRadius,
                                                 AxsHomeBackdropGlassTestSettings settings) {
    if (!host) return;

    /* 4c88 b.ls: only <=0 returns; unordered is not rejected. de3c already
     * ran in dd14 order. The CC-only counter branch is not a Search gate. */
    CGRect bounds = host.bounds;
    if (CGRectGetWidth(bounds) <= 0.0 || CGRectGetHeight(bounds) <= 0.0) return;

    id associated = objc_getAssociatedObject(host, &AxsHomeBackdropGlassTestSearchGlassKey);
    AxsHomeBackdropGlassTestNativeView *glass = nil;
    BOOL forceUpdate = NO;
    if ([associated isKindOfClass:AxsHomeBackdropGlassTestNativeView.class]) {
        glass = associated;
        if (glass.superview != nil && glass.superview != host) {
            [glass removeFromSuperview];
            forceUpdate = YES;
        }
    } else {
        glass = [AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateSearchWithFrame:bounds];
        if (!glass) return;
        glass.userInteractionEnabled = NO;
        glass.autoresizingMask = UIViewAutoresizingFlexibleWidth |
                                  UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(host, &AxsHomeBackdropGlassTestSearchGlassKey,
                                 glass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        forceUpdate = YES;
    }
    if (!glass) return;

    /* Keep the existing three slider mappings, outside the original typed tuple.
     * A changed override requests the same full apply, never a refresh/queue. */
    BOOL newer = [NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:
        (NSOperatingSystemVersion){17, 0, 0}];
    NSNumber *edge = @(1.0 + 22.0 * settings.refractionThickness);
    NSNumber *strength = @(40.0 * settings.dispersion);
    NSNumber *blur = @((newer ? 4.0 : 12.0) * settings.blur);
    if (![glass.refractionHeightOverride isEqual:edge] ||
        ![glass.refractionStrengthOverride isEqual:strength] ||
        ![glass.blurRadiusOverride isEqual:blur]) forceUpdate = YES;

    /* 0x4e24 is before every 0x95cc call, including a cache-hit call. */
    AxsHomeBackdropGlassTestSearchSuppressView(host, glass, 6, YES);
    host.hidden = NO;
    host.clipsToBounds = YES;

    bounds = host.bounds;
    CALayer *glassLayer = glass.layer;
    BOOL needsLayerInsert = glassLayer.superlayer != host.layer;
    if (!needsLayerInsert && host.layer.sublayers.firstObject != glassLayer)
        needsLayerInsert = YES;
    BOOL hasAnimations = [host.layer.animationKeys count] != 0;

    UIUserInterfaceStyle interfaceStyle = host.traitCollection.userInterfaceStyle;
    BOOL dark = interfaceStyle == UIUserInterfaceStyleDark;
    NSInteger style = 1;
    UIColor *fill = nil; /* 0x9224 returns nil outside CC/NC routes. */
    NSString *fillSignature = AxsHomeBackdropGlassTestSearchFillSignature(fill);
    NSString *curve = host.layer.cornerCurve;
    CACornerMask corners = host.layer.maskedCorners;
    CGFloat radius = requestedRadius;
    CGRect frame = host.frame;
    CGPoint center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));
    CGAffineTransform identity = CGAffineTransformIdentity;
    AxsHomeBackdropGlassTestSearchAppliedCache *cache =
        AxsHomeBackdropGlassTestSearchCacheForHost(host);

    if (!forceUpdate && !needsLayerInsert && !hasAnimations &&
        AxsHomeBackdropGlassTestSearchCacheMatches(cache, frame, bounds, center,
                                                    identity, radius, style, dark,
                                                    fillSignature, curve, corners)) {
        return;
    }

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    glass.glassFillColorOverride = fill;
    glass.AxsHomeBackdropGlassTestNative_meshEnabled = YES;
    glass.refractionHeightOverride = edge;
    glass.refractionStrengthOverride = strength;
    glass.blurRadiusOverride = blur;
    glass.frame = bounds;
    glass.alpha = 1.0;
    glass.layer.cornerRadius = radius;
    glass.layer.maskedCorners = corners;
    glass.layer.cornerCurve = curve;
    if (needsLayerInsert) {
        [glass.layer removeFromSuperlayer];
        [host.layer insertSublayer:glass.layer atIndex:0];
    }
    AxsHomeBackdropGlassTestSearchCopyCornerAnimations(host.layer, glass.layer);
    [glass axs_homeBackdropUpdateOriginalSearchForHost:glass style:style];
    [CATransaction commit];
    AxsHomeBackdropGlassTestSearchCacheStore(cache, frame, bounds, center,
                                              identity, radius, style, dark,
                                              fillSignature, curve, corners);
}

void AxsHomeBackdropGlassTestProcessOriginalSearchMaterial(UIView *host) {
    if (!host) return;
    if (!host.window) return;
    if (!AxsHomeBackdropGlassTestSearchMatches(host)) return;
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    CGFloat radius = AxsHomeBackdropGlassTestSearchRadius(host);
    AxsHomeBackdropGlassTestSearchPrepare(host, radius);
    AxsHomeBackdropGlassTestSearchApply(host, radius, settings);
}

BOOL AxsHomeBackdropGlassTestSearchOwns(UIView *host) {
    if (!host) return NO;
    id glass = objc_getAssociatedObject(host, &AxsHomeBackdropGlassTestSearchGlassKey);
    return [glass isKindOfClass:AxsHomeBackdropGlassTestNativeView.class];
}

/* rh9: live Core Animation material. No bitmap capture, display link or GPU timer. */
typedef NS_ENUM(NSInteger, AxsHomeBackdropGlassTestNativeRoute) {
    AxsHomeBackdropGlassTestNativeNone, AxsHomeBackdropGlassTestNativeDock,
    AxsHomeBackdropGlassTestNativeNotification, AxsHomeBackdropGlassTestNativeQuick
};
static char AxsHomeBackdropGlassTestNativeStateKey;
static char AxsHomeBackdropGlassTestNativeBusyKey;
extern char AxsHomeBackdropGlassTestNativeAnimationTokenMapKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestNativeHosts;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestNativeNotificationRoots;
static NSUInteger AxsHomeBackdropGlassTestNativeTransactionDepth;
BOOL AxsHomeBackdropGlassTestNativeTransactionActive(void) {
    return NSThread.isMainThread && AxsHomeBackdropGlassTestNativeTransactionDepth>0;
}

static NSString *AxsHomeBackdropGlassTestNativeName(id value) {
    return value ? NSStringFromClass(object_getClass(value)) : @"";
}
static BOOL AxsHomeBackdropGlassTestNativeOwn(id value) {
    return [AxsHomeBackdropGlassTestNativeName(value) hasPrefix:@"AxsHomeBackdropGlassTest"];
}
static AxsHomeBackdropGlassTestNativeRoute AxsHomeBackdropGlassTestNativeRouteFor(UIView *host) {
    if (!host.window || AxsHomeBackdropGlassTestNativeOwn(host)) return AxsHomeBackdropGlassTestNativeNone;
    AxsHomeBackdropGlassTestOriginalRoute route=AxsHomeBackdropGlassTestOriginalRouteForHost(host);
    /* Desktop Search has its own recovered 4c88 lifecycle. It never enters the
     * generic NativeOverlay journal/readiness/restore state machine. */
    if (route==AxsHomeBackdropGlassTestOriginalRouteSearch)
        return AxsHomeBackdropGlassTestNativeNone;
    return (AxsHomeBackdropGlassTestNativeRoute)route;
}
static BOOL AxsHomeBackdropGlassTestNativeEnabled(AxsHomeBackdropGlassTestNativeRoute r,
                                                 AxsHomeBackdropGlassTestSettings s) {
    if (!s.enabled) return NO;
    switch(r) {
        case AxsHomeBackdropGlassTestNativeDock: return s.dockEnabled;
        case AxsHomeBackdropGlassTestNativeNotification: return s.bannerEnabled;
        case AxsHomeBackdropGlassTestNativeQuick: return s.quickActionsEnabled;
        default: return NO;
    }
}
static BOOL AxsHomeBackdropGlassTestNativeRead(id target,NSString *key,id *value) {
    if (!target) return NO;
    @try { *value=[target valueForKey:key]; return YES; }
    @catch (__unused NSException *e) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestNativeWrite(id target,NSString *key,id value) {
    if (!target) return NO;
    @try { [target setValue:value forKey:key]; return YES; }
    @catch (__unused NSException *e) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestNativeEqual(id a,id b) { return a==b || [a isEqual:b]; }

@interface AxsHomeBackdropGlassTestNativeChange : NSObject
@property(nonatomic,weak) id target;
@property(nonatomic,weak) CALayer *pairedLayer;
@property(nonatomic,copy) NSString *key;
@property(nonatomic,strong) id original;
@property(nonatomic,strong) id applied;
@property(nonatomic,strong) id layerOriginal;
@property(nonatomic,strong) id layerApplied;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestNativeChange
@end
@interface AxsHomeBackdropGlassTestNativeAttachment : NSObject
@property(nonatomic,weak) UIView *host;
@property(nonatomic,weak) UIWindow *window;
@property(nonatomic,strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestNativeChange *> *changes;
@property(nonatomic) AxsHomeBackdropGlassTestNativeRoute route;
@property(nonatomic) BOOL pendingRestore;
@property(nonatomic) BOOL allowDetachedLayerRestore;
@property(nonatomic) BOOL notificationEstablished;
@property(nonatomic,weak) CALayer *auxiliaryLayer;
@end
@implementation AxsHomeBackdropGlassTestNativeAttachment
- (void)dealloc { [_glass.layer removeFromSuperlayer]; }
@end

/* rh9: execute the recovered a9bc/b040 order with just-in-time snapshots.
 * No precomputed private-tree plan survives an effect/backgroundEffect setter. */
static BOOL AxsHomeBackdropGlassTestNativeLive(AxsHomeBackdropGlassTestNativeAttachment *s,id target) {
    if ([target isKindOfClass:UIView.class])
        return target==s.host || [(UIView *)target isDescendantOfView:s.host];
    if ([target isKindOfClass:CALayer.class]) {
        CALayer *p=target;
        for (NSUInteger n=0;p && n<64;++n,p=p.superlayer) if (p==s.host.layer) return YES;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestNativeRestore(AxsHomeBackdropGlassTestNativeAttachment *s) {
    BOOL complete=YES;
    /* Reverse write order: descendants/colors are restored before effect setters
     * that may rebuild their private subtree. Values changed by UIKit/others are
     * relinquished (not overwritten) and are fresh baselines on this layout. */
    for (AxsHomeBackdropGlassTestNativeChange *r in s.changes.reverseObjectEnumerator) {
        id target=r.target,current=nil;
        if (!r.installed) continue;
        BOOL detachedAuxiliaryLayer=s.allowDetachedLayerRestore && [target isKindOfClass:CALayer.class] &&
            ([r.key isEqual:@"opacity"] || [r.key isEqual:@"hidden"]);
        BOOL detachedAuxiliaryView=s.allowDetachedLayerRestore && [target isKindOfClass:UIView.class] &&
            [(UIView *)target layer]==s.auxiliaryLayer &&
            ([r.key isEqual:@"hidden"] || [r.key isEqual:@"alpha"]);
        if (!target || (!AxsHomeBackdropGlassTestNativeLive(s,target) &&
            !detachedAuxiliaryLayer && !detachedAuxiliaryView)) {
            r.installed=NO; continue;
        }
        if (!AxsHomeBackdropGlassTestNativeRead(target,r.key,&current)) { complete=NO; continue; }
        if (r.pairedLayer) {
            UIView *view=target; CALayer *layer=r.pairedLayer; id lc=nil;
            if (view.layer!=layer || !AxsHomeBackdropGlassTestNativeRead(layer,@"backgroundColor",&lc)) {
                r.installed=NO; continue; // stale paired objects are never written
            }
            BOOL ownView=AxsHomeBackdropGlassTestNativeEqual(current,r.applied);
            BOOL ownLayer=AxsHomeBackdropGlassTestNativeEqual(lc,r.layerApplied);
            id desiredView=ownView ? r.original : current;
            id desiredLayer=ownLayer ? r.layerOriginal : lc;
            BOOL ok=YES;
            if (ownView && !AxsHomeBackdropGlassTestNativeEqual(current,desiredView))
                ok=AxsHomeBackdropGlassTestNativeWrite(view,r.key,desiredView);
            if (view.layer!=layer) { r.installed=NO; continue; }
            id after=nil;
            if (!AxsHomeBackdropGlassTestNativeRead(layer,@"backgroundColor",&after)) ok=NO;
            else if (!AxsHomeBackdropGlassTestNativeEqual(after,desiredLayer))
                ok=AxsHomeBackdropGlassTestNativeWrite(layer,@"backgroundColor",desiredLayer) && ok;
            id av=nil,al=nil;
            if (ok && AxsHomeBackdropGlassTestNativeRead(view,r.key,&av) &&
                AxsHomeBackdropGlassTestNativeRead(layer,@"backgroundColor",&al) &&
                AxsHomeBackdropGlassTestNativeEqual(av,desiredView) && AxsHomeBackdropGlassTestNativeEqual(al,desiredLayer)) r.installed=NO;
            else complete=NO;
            continue;
        }
        if (!AxsHomeBackdropGlassTestNativeEqual(current,r.applied) ||
            AxsHomeBackdropGlassTestNativeEqual(current,r.original)) { r.installed=NO; continue; }
        (void)AxsHomeBackdropGlassTestNativeWrite(target,r.key,r.original);
        id actual=nil;
        if (AxsHomeBackdropGlassTestNativeRead(target,r.key,&actual) &&
            AxsHomeBackdropGlassTestNativeEqual(actual,r.original)) r.installed=NO;
        else complete=NO;
    }
    NSMutableArray *pending=[NSMutableArray array];
    for (AxsHomeBackdropGlassTestNativeChange *r in s.changes) if (r.installed) [pending addObject:r];
    s.changes=pending;
    return complete;
}
/* Repeated writes preserve the first owned baseline, but execute THIS requested
 * value. UIKit changes are new baselines, never a permanent conflict latch. */
static BOOL AxsHomeBackdropGlassTestNativeSet(AxsHomeBackdropGlassTestNativeAttachment *s,
                                               id target,NSString *key,id value,BOOL optional) {
    if (!AxsHomeBackdropGlassTestNativeLive(s,target)) return NO;
    AxsHomeBackdropGlassTestNativeChange *r=nil;
    for (AxsHomeBackdropGlassTestNativeChange *candidate in s.changes) {
        if (candidate.target==target && [candidate.key isEqual:key]) { r=candidate; break; }
        if (candidate.pairedLayer==target && [key isEqual:@"backgroundColor"]) {
            id current=nil,actual=nil;
            if (!AxsHomeBackdropGlassTestNativeRead(target,key,&current)) return NO;
            if (!AxsHomeBackdropGlassTestNativeEqual(current,candidate.layerApplied)) candidate.layerOriginal=current;
            candidate.installed=YES;
            BOOL wrote=AxsHomeBackdropGlassTestNativeEqual(current,value) ||
                AxsHomeBackdropGlassTestNativeWrite(target,key,value);
            if (!AxsHomeBackdropGlassTestNativeRead(target,key,&actual)) return NO;
            candidate.layerApplied=actual;
            return wrote && AxsHomeBackdropGlassTestNativeEqual(actual,value);
        }
    }
    id before=nil;
    if (!AxsHomeBackdropGlassTestNativeRead(target,key,&before)) return optional && !r;
    if (!r) {
        if (s.changes.count>=1024) return NO;
        r=[AxsHomeBackdropGlassTestNativeChange new];
        r.target=target; r.key=key; r.original=before; r.applied=before;
        [s.changes addObject:r];
    } else if (!AxsHomeBackdropGlassTestNativeEqual(before,r.applied)) {
        r.original=before; r.applied=before; r.installed=NO;
    }
    if (AxsHomeBackdropGlassTestNativeEqual(before,value)) return YES;
    r.installed=YES; r.applied=value;
    BOOL wrote=AxsHomeBackdropGlassTestNativeWrite(target,key,value);
    id actual=nil;
    BOOL read=AxsHomeBackdropGlassTestNativeRead(target,key,&actual);
    if (read) r.applied=actual;
    if (wrote && read && AxsHomeBackdropGlassTestNativeEqual(actual,value))
        return AxsHomeBackdropGlassTestNativeLive(s,target);
    if (!optional) return NO;
    if (read && AxsHomeBackdropGlassTestNativeEqual(actual,before)) {
        r.installed=!AxsHomeBackdropGlassTestNativeEqual(before,r.original); return YES;
    }
    if (read && AxsHomeBackdropGlassTestNativeLive(s,target) &&
        AxsHomeBackdropGlassTestNativeWrite(target,key,before)) {
        id restored=nil;
        if (AxsHomeBackdropGlassTestNativeRead(target,key,&restored) &&
            AxsHomeBackdropGlassTestNativeEqual(restored,before)) {
            r.applied=restored; r.installed=!AxsHomeBackdropGlassTestNativeEqual(restored,r.original);
            return YES;
        }
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestNativeColorPair(AxsHomeBackdropGlassTestNativeAttachment *s,UIView *view) {
    CALayer *layer=view.layer;
    if (!AxsHomeBackdropGlassTestNativeLive(s,view)) return NO;
    id vc=nil,lc=nil;
    if (!AxsHomeBackdropGlassTestNativeRead(view,@"backgroundColor",&vc) ||
        !AxsHomeBackdropGlassTestNativeRead(layer,@"backgroundColor",&lc)) return NO;
    AxsHomeBackdropGlassTestNativeChange *r=nil,*layerRecord=nil;
    for (AxsHomeBackdropGlassTestNativeChange *candidate in s.changes) {
        if (candidate.target==view && [candidate.key isEqual:@"backgroundColor"]) r=candidate;
        if (candidate.target==layer && [candidate.key isEqual:@"backgroundColor"]) layerRecord=candidate;
    }
    if (!r) {
        if (s.changes.count>=1024) return NO;
        r=[AxsHomeBackdropGlassTestNativeChange new];
        r.target=view; r.key=@"backgroundColor"; r.pairedLayer=layer;
        r.original=vc; r.layerOriginal=lc; r.applied=vc; r.layerApplied=lc;
        /* b040 may have encountered this backing layer before the a9bc view
         * pass. Merge that earlier layer snapshot into the single color pair. */
        if (layerRecord && AxsHomeBackdropGlassTestNativeEqual(lc,layerRecord.applied))
            r.layerOriginal=layerRecord.original;
        [s.changes addObject:r];
    } else {
        if (r.pairedLayer!=layer) return NO;
        if (!AxsHomeBackdropGlassTestNativeEqual(vc,r.applied)) r.original=vc;
        if (!AxsHomeBackdropGlassTestNativeEqual(lc,r.layerApplied)) r.layerOriginal=lc;
    }
    if (layerRecord) [s.changes removeObjectIdenticalTo:layerRecord];
    /* de3c leaves layer nil; a9bc must perform clear again using the SAME pair. */
    r.installed=YES;
    BOOL ok=AxsHomeBackdropGlassTestNativeEqual(vc,UIColor.clearColor) ||
        AxsHomeBackdropGlassTestNativeWrite(view,@"backgroundColor",UIColor.clearColor);
    id av=nil,al=nil;
    BOOL rv=AxsHomeBackdropGlassTestNativeRead(view,@"backgroundColor",&av);
    BOOL rl=AxsHomeBackdropGlassTestNativeRead(layer,@"backgroundColor",&al);
    if (rv) r.applied=av;
    if (rl) r.layerApplied=al;
    if (!ok || !rv || !rl || view.layer!=layer || !AxsHomeBackdropGlassTestNativeEqual(av,UIColor.clearColor)) return NO;
    id clear=(__bridge id)UIColor.clearColor.CGColor;
    ok=AxsHomeBackdropGlassTestNativeEqual(al,clear) || AxsHomeBackdropGlassTestNativeWrite(layer,@"backgroundColor",clear);
    rl=AxsHomeBackdropGlassTestNativeRead(layer,@"backgroundColor",&al);
    if (rl) r.layerApplied=al;
    return ok && rl && AxsHomeBackdropGlassTestNativeEqual(al,clear);
}
static BOOL AxsHomeBackdropGlassTestNativeForeground(id value) {
    if (![value isKindOfClass:UIView.class]) return NO;
    return [value isKindOfClass:UILabel.class] || [value isKindOfClass:UIImageView.class] ||
        [value isKindOfClass:UIControl.class] || [value isKindOfClass:UITextView.class] ||
        [AxsHomeBackdropGlassTestNativeName(value) containsString:@"Glyph"];
}
/* A safety divergence only for HIDE: do not skip ContentView/Material containers.
 * Exhausted hide-classification budget conservatively means contains foreground. */
static BOOL AxsHomeBackdropGlassTestNativeCarriesForeground(CALayer *layer,NSUInteger *budget) {
    if (!layer) return NO;
    if (!*budget) return YES;
    --*budget;
    if (AxsHomeBackdropGlassTestNativeOwn(layer.delegate)) return NO;
    /* Any routed or still-owned material is foreground for hide purposes, even
     * if its glass is not ready. This also protects its layer ancestors. */
    if ([layer.delegate isKindOfClass:UIView.class]) {
        UIView *view=(UIView *)layer.delegate;
        if (view.layer==layer &&
            (AxsHomeBackdropGlassTestOriginalRouteForHost(view)!=AxsHomeBackdropGlassTestOriginalRouteNone ||
             objc_getAssociatedObject(view,&AxsHomeBackdropGlassTestNativeStateKey))) return YES;
    }
    if (AxsHomeBackdropGlassTestNativeForeground(layer.delegate)) return YES;
    for (CALayer *child in layer.sublayers.copy)
        if (AxsHomeBackdropGlassTestNativeCarriesForeground(child,budget)) return YES;
    return NO;
}
static BOOL AxsHomeBackdropGlassTestNativeFilters(AxsHomeBackdropGlassTestNativeAttachment *s,id layer) {
    for (NSString *key in @[@"filters",@"backgroundFilters",@"compositingFilter"])
        if (!AxsHomeBackdropGlassTestNativeSet(s,layer,key,nil,YES)) return NO;
    return YES;
}
static BOOL AxsHomeBackdropGlassTestNativeHide(AxsHomeBackdropGlassTestNativeAttachment *s,CALayer *layer) {
    NSUInteger budget=1024;
    if (layer==s.host.layer || AxsHomeBackdropGlassTestNativeCarriesForeground(layer,&budget)) return YES;
    /* Liquidify's notification 0xbcec hides the stack-dimming UIView itself:
     * hidden=YES, alpha=0, and layer.opacity=0. Do not substitute a private
     * layer.hidden write; UIKit can recreate that layer state during layout. */
    if (s.route==AxsHomeBackdropGlassTestNativeNotification && layer==s.auxiliaryLayer) {
        id delegate=layer.delegate;
        if (![delegate isKindOfClass:UIView.class] || ((UIView *)delegate).layer!=layer) return NO;
        UIView *view=(UIView *)delegate;
        return AxsHomeBackdropGlassTestNativeSet(s,view,@"hidden",@YES,NO) &&
            AxsHomeBackdropGlassTestNativeSet(s,view,@"alpha",@0.0,NO) &&
            AxsHomeBackdropGlassTestNativeSet(s,layer,@"opacity",@0.0,NO);
    }
    return AxsHomeBackdropGlassTestNativeSet(s,layer,@"opacity",@0.0,NO) &&
        AxsHomeBackdropGlassTestNativeSet(s,layer,@"hidden",@YES,NO);
}
static BOOL AxsHomeBackdropGlassTestNativeLayerPass(AxsHomeBackdropGlassTestNativeAttachment *s,
                                                   CALayer *layer,NSInteger depth,NSUInteger *budget) {
    if (!layer || depth<0 || layer==s.glass.layer || AxsHomeBackdropGlassTestNativeOwn(layer.delegate)) return YES;
    if ([layer.delegate isKindOfClass:UIView.class]) {
        UIView *owner=(UIView *)layer.delegate;
        if (owner!=s.host && owner.layer==layer &&
            AxsHomeBackdropGlassTestOriginalRouteForHost(owner)!=AxsHomeBackdropGlassTestOriginalRouteNone) return YES;
    }
    if (!*budget || !AxsHomeBackdropGlassTestNativeLive(s,layer)) return NO;
    --*budget;
    NSString *name=AxsHomeBackdropGlassTestNativeName(layer);
    if ([name containsString:@"Backdrop"]) {
        if (!AxsHomeBackdropGlassTestNativeFilters(s,layer) || !AxsHomeBackdropGlassTestNativeHide(s,layer)) return NO;
    } else if ([name containsString:@"VisualEffect"] || [name containsString:@"Material"]) {
        if (!AxsHomeBackdropGlassTestNativeFilters(s,layer) ||
            !AxsHomeBackdropGlassTestNativeSet(s,layer,@"backgroundColor",(__bridge id)UIColor.clearColor.CGColor,NO)) return NO;
    }
    for (CALayer *child in layer.sublayers.copy) {
        if (child.superlayer!=layer) continue;
        if (!AxsHomeBackdropGlassTestNativeLayerPass(s,child,depth-1,budget)) return NO;
    }
    return YES;
}
static BOOL AxsHomeBackdropGlassTestNativeViewPass(AxsHomeBackdropGlassTestNativeAttachment *s,
                                                  UIView *view,NSInteger depth,BOOL root,
                                                  NSUInteger *viewBudget,NSUInteger *layerBudget) {
    if (!view || depth<0 || view==s.glass || AxsHomeBackdropGlassTestNativeOwn(view)) return YES;
    if (!root && AxsHomeBackdropGlassTestOriginalRouteForHost(view)!=AxsHomeBackdropGlassTestOriginalRouteNone)
        return YES; /* Nested real hosts own their journal, never the parent's. */
    if (!*viewBudget || !AxsHomeBackdropGlassTestNativeLive(s,view)) return NO;
    --*viewBudget;
    if (!AxsHomeBackdropGlassTestNativeSet(s,view,@"opaque",@NO,NO) ||
        !AxsHomeBackdropGlassTestNativeColorPair(s,view) ||
        !AxsHomeBackdropGlassTestNativeFilters(s,view.layer)) return NO;
    if ([view isKindOfClass:UIVisualEffectView.class] &&
        !AxsHomeBackdropGlassTestNativeSet(s,view,@"effect",nil,YES)) return NO;
    NSString *name=AxsHomeBackdropGlassTestNativeName(view);
    if ([name containsString:@"VisualEffect"] || [name containsString:@"Backdrop"] ||
        [name containsString:@"Material"] || [name containsString:@"Platter"]) {
        NSArray *keys=@[@"effect",@"backgroundEffect",@"filters",@"weighting",@"blurEnabled",@"allowsGroupBlending"];
        for (NSUInteger i=0;i<keys.count;++i) {
            id value=i<3 ? nil : i==3 ? @0.0 : @NO;
            if (!AxsHomeBackdropGlassTestNativeSet(s,view,keys[i],value,YES)) return NO;
        }
        if (!root && !AxsHomeBackdropGlassTestNativeHide(s,view.layer)) return NO;
    }
    /* Enumerate AFTER effect setters; no cached descendants from the native tree. */
    if (!AxsHomeBackdropGlassTestNativeLive(s,view)) return NO;
    for (CALayer *child in view.layer.sublayers.copy) {
        if (child.superlayer!=view.layer) continue;
        if (!AxsHomeBackdropGlassTestNativeLayerPass(s,child,4,layerBudget)) return NO;
    }
    for (UIView *child in view.subviews.copy) {
        if (child.superview!=view) continue;
        if (!AxsHomeBackdropGlassTestNativeViewPass(s,child,depth-1,NO,viewBudget,layerBudget)) return NO;
    }
    return YES;
}
static CGFloat AxsHomeBackdropGlassTestNativeRadius(UIView *host,AxsHomeBackdropGlassTestNativeRoute route);
static BOOL AxsHomeBackdropGlassTestNativeApplyOriginal(AxsHomeBackdropGlassTestNativeAttachment *s) {
    UIView *host=s.host;
    /* Liquidify's original 4c88→a9bc neutralization sets hidden:NO on the
     * selected material host, not on the Quick button, ShortLook root, or any
     * ancestor. Journal it only for the exact routed host while its window and
     * finite positive bounds still match this attachment. */
    BOOL routeMayUnhide=s.route==AxsHomeBackdropGlassTestNativeQuick ||
        s.route==AxsHomeBackdropGlassTestNativeNotification;
    CGRect bounds=host.bounds;
    BOOL finitePositiveBounds=isfinite(bounds.origin.x) && isfinite(bounds.origin.y) &&
        isfinite(bounds.size.width) && isfinite(bounds.size.height) &&
        bounds.size.width>1.0 && bounds.size.height>1.0 &&
        bounds.size.width<=4096.0 && bounds.size.height<=4096.0;
    NSUInteger views=512,layers=4096;
    BOOL ok=AxsHomeBackdropGlassTestNativeViewPass(s,host,6,YES,&views,&layers);
    /* Match 4e34 -> 4e40 -> 4e4c: neutralize the current native tree,
     * then show/clip only the exact routed host, before updating glass. */
    if (ok && routeMayUnhide && host.window && host.window==s.window && finitePositiveBounds &&
        AxsHomeBackdropGlassTestNativeRouteFor(host)==s.route)
        ok=AxsHomeBackdropGlassTestNativeSet(s,host,@"hidden",@NO,NO);
    if (ok) ok=AxsHomeBackdropGlassTestNativeSet(s,host,@"clipsToBounds",@YES,NO);
    return ok;
}
static CGFloat AxsHomeBackdropGlassTestNativeRadius(UIView *host,AxsHomeBackdropGlassTestNativeRoute route) {
    CGFloat radius=host.layer.cornerRadius;
    if (!(radius>0.0)) radius=AxsHomeBackdropGlassTestOriginalRadius(host,(AxsHomeBackdropGlassTestOriginalRoute)route);
    return isfinite(radius) && radius>0.0 ? radius : 0.0;
}
static NSDictionary *AxsHomeBackdropGlassTestNativeAnimationToken(CAAnimation *a) {
    NSMutableDictionary *d=[NSMutableDictionary dictionary];
    for (NSString *key in @[@"beginTime",@"duration",@"speed",@"timeOffset",@"repeatCount",@"repeatDuration",
                            @"autoreverses",@"fillMode",@"removedOnCompletion",@"additive",@"cumulative",@"rotationMode",@"path",
                            @"timingFunction",@"keyPath",@"fromValue",@"toValue",@"byValue",
                            @"values",@"keyTimes",@"calculationMode",@"mass",@"stiffness",@"damping",@"initialVelocity"]) {
        id value=nil;
        if (AxsHomeBackdropGlassTestNativeRead(a,key,&value) && value) d[key]=value;
    }
    return d;
}
static void AxsHomeBackdropGlassTestNativeSyncCorners(CALayer *source,CALayer *dest) {
    NSString *prefix=@"AxsHomeBackdropGlassTestNative.cornerRadius.";
    NSMutableSet<NSString *> *wanted=[NSMutableSet set];
    NSMutableDictionary *tokens=objc_getAssociatedObject(dest,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey);
    if (![tokens isKindOfClass:NSMutableDictionary.class]) tokens=[NSMutableDictionary dictionary];
    objc_setAssociatedObject(dest,&AxsHomeBackdropGlassTestNativeAnimationTokenMapKey,tokens,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSString *key in source.animationKeys) {
        CAAnimation *a=[source animationForKey:key];
        BOOL radius=[a isKindOfClass:CAPropertyAnimation.class] &&
            [((CAPropertyAnimation *)a).keyPath isEqualToString:@"cornerRadius"];
        if (!radius || !a) continue;
        NSString *own=[prefix stringByAppendingString:key]; [wanted addObject:own];
        NSDictionary *token=AxsHomeBackdropGlassTestNativeAnimationToken(a);
        CAAnimation *previous=[dest animationForKey:own];
        NSDictionary *previousToken=tokens[own];
        if (previous && [token isEqual:previousToken]) continue;
        CAAnimation *copy=[a copy]; copy.delegate=nil;
        if (a.beginTime!=0) copy.beginTime=[dest convertTime:a.beginTime fromLayer:source];
        [dest addAnimation:copy forKey:own]; tokens[own]=token;
    }
    for (NSString *key in dest.animationKeys) if ([key hasPrefix:prefix] && ![wanted containsObject:key]) {
        [dest removeAnimationForKey:key]; [tokens removeObjectForKey:key];
    }
}

static void AxsHomeBackdropGlassTestNativeRemove(UIView *host) {
    AxsHomeBackdropGlassTestNativeAttachment *s=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey);
    if (!s) return;
    BOOL complete=NO;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        [s.glass.layer removeFromSuperlayer];
        complete=AxsHomeBackdropGlassTestNativeRestore(s);
    } @finally { [CATransaction commit]; }
    s.pendingRestore=!complete;
    if (complete) objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    /* A failed restoration retains its baseline and must complete before reuse. */
}
/* Keep only an established, still-attached notification glass across a transient
 * route/window miss. Explicit feature disable and pending restore still clean up. */
BOOL AxsHomeBackdropGlassTestCanRetainNotificationMaterial(UIView *host) {
    if (!host || !NSThread.isMainThread) return NO;
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    if (!settings.enabled || !settings.bannerEnabled) return NO;
    AxsHomeBackdropGlassTestNativeAttachment *s=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey);
    return s && !s.pendingRestore && s.route==AxsHomeBackdropGlassTestNativeNotification &&
        s.notificationEstablished && s.glass && s.glass.layer.superlayer==host.layer;
}
void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *host) {
    if (!host) return;
    if (AxsHomeBackdropGlassTestSearchMatches(host) || AxsHomeBackdropGlassTestSearchOwns(host)) return;
    if (!NSThread.isMainThread) { __weak UIView *weak=host;
        dispatch_async(dispatch_get_main_queue(),^{ if (weak) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(weak); }); return; }
    if ([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey) boolValue]) return;
    ++AxsHomeBackdropGlassTestNativeTransactionDepth;
    objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try { AxsHomeBackdropGlassTestNativeRemove(host); }
    @finally {
        objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        --AxsHomeBackdropGlassTestNativeTransactionDepth;
    }
}
void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *host) {
    if (!host) return;
    if (AxsHomeBackdropGlassTestSearchMatches(host) || AxsHomeBackdropGlassTestSearchOwns(host)) return;
    if (!NSThread.isMainThread) { __weak UIView *weak=host;
        dispatch_async(dispatch_get_main_queue(),^{ if (weak) AxsHomeBackdropGlassTestReconcileDockMaterial(weak); }); return; }
    if ([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey) boolValue]) return;
    ++AxsHomeBackdropGlassTestNativeTransactionDepth;
    objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        AxsHomeBackdropGlassTestNativeRoute route=AxsHomeBackdropGlassTestNativeRouteFor(host);
        if (!AxsHomeBackdropGlassTestNativeHosts) AxsHomeBackdropGlassTestNativeHosts=[NSHashTable weakObjectsHashTable];
        if (route!=AxsHomeBackdropGlassTestNativeNone) [AxsHomeBackdropGlassTestNativeHosts addObject:host];
        CGRect b=host.bounds;
        AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
        AxsHomeBackdropGlassTestNativeAttachment *s=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey);
        BOOL supportedGeometry=isfinite(b.origin.x) && isfinite(b.origin.y) &&
            isfinite(b.size.width) && isfinite(b.size.height) && isfinite(host.alpha) &&
            b.size.width<=4096 && b.size.height<=4096;
        BOOL establishedNotification=AxsHomeBackdropGlassTestCanRetainNotificationMaterial(host);
        if (!supportedGeometry) { AxsHomeBackdropGlassTestNativeRemove(host); return; }
        /* Match original Liquidify: a material that temporarily leaves the
         * notification route/window is a no-op, not a teardown. Its attached,
         * established glass and journal survive until a real matching layout. */
        if ((route==AxsHomeBackdropGlassTestNativeNone || !host.window) && establishedNotification) return;
        if (!AxsHomeBackdropGlassTestNativeEnabled(route,settings) || !host.window) {
            AxsHomeBackdropGlassTestNativeRemove(host); return;
        }
        if (s && (s.pendingRestore || s.route!=route ||
            (s.window!=host.window && !(route==AxsHomeBackdropGlassTestNativeNotification && establishedNotification)))) {
            AxsHomeBackdropGlassTestNativeRemove(host);
            s=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey);
            if (s) return; // restoration failure, never discard its baseline
        }
        if (s && route==AxsHomeBackdropGlassTestNativeNotification && establishedNotification && s.window!=host.window)
            s.window=host.window;
        /* Dock semantics remain unchanged: faded/collapsed hosts restore native. */
        BOOL routeMayUnhide=route==AxsHomeBackdropGlassTestNativeQuick ||
            route==AxsHomeBackdropGlassTestNativeNotification;
        BOOL transientGeometry=b.size.width<=1 || b.size.height<=1;
        if (!routeMayUnhide && (host.hidden || host.alpha<=0 || transientGeometry)) {
            AxsHomeBackdropGlassTestNativeRemove(host); return;
        }
        if (routeMayUnhide && transientGeometry) return;

        if (!s) {
            s=[AxsHomeBackdropGlassTestNativeAttachment new]; s.host=host; s.window=host.window; s.route=route;
            s.changes=[NSMutableArray array];
            s.glass=[AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:b];
            if (!s.glass) return;
            s.glass.userInteractionEnabled=NO;
            objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeStateKey,s,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        AxsHomeBackdropGlassTestNativeView *glass=s.glass;
        /* For notifications only, remember whether this attachment was visibly
         * healthy before the current UIKit lifecycle update mutates its CA state.
         * A later transient readback failure must not tear down a known-good card. */
        BOOL notificationWasReady=route==AxsHomeBackdropGlassTestNativeNotification &&
            (s.notificationEstablished ||
             (glass.layer.superlayer==host.layer && !glass.layer.hidden && [glass axs_homeBackdropNativeReady]));
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        @try {
            glass.frame=b;
            glass.contentScaleFactor=host.window.screen.scale;
            glass.layer.contentsScale=host.window.screen.scale;
            glass.overrideUserInterfaceStyle=host.traitCollection.userInterfaceStyle;
            glass.layer.cornerRadius=AxsHomeBackdropGlassTestNativeRadius(host,route);
            glass.layer.cornerCurve=host.layer.cornerCurve;
            glass.layer.maskedCorners=host.layer.maskedCorners;
            glass.clipsToBounds=YES;
            CGFloat edge=1.0+22.0*settings.refractionThickness;
            CGFloat strength=40.0*settings.dispersion;
            BOOL newer=[NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:(NSOperatingSystemVersion){17,0,0}];
            CGFloat blur=(newer?4.0:12.0)*settings.blur;
            NSNumber *h=@(edge), *r=@(strength), *blurValue=@(blur);
            if (![glass.refractionHeightOverride isEqual:h]) glass.refractionHeightOverride=h;
            if (![glass.refractionStrengthOverride isEqual:r]) glass.refractionStrengthOverride=r;
            if (![glass.blurRadiusOverride isEqual:blurValue]) glass.blurRadiusOverride=blurValue;
            if (glass.layer.superlayer!=host.layer || host.layer.sublayers.firstObject!=glass.layer) {
                [glass.layer removeFromSuperlayer]; [host.layer insertSublayer:glass.layer atIndex:0];
            }
            /* Original 4c88 performs a9bc before the first update. The factory
             * has already probed required CA capabilities; keep all native writes
             * journaled in this transaction and restore if the final update fails.
             * Do not restore/recreate effect trees merely to clear them again. */
            NSMutableArray *liveChanges=[NSMutableArray array];
            for (AxsHomeBackdropGlassTestNativeChange *change in s.changes)
                if (change.target && AxsHomeBackdropGlassTestNativeLive(s,change.target))
                    [liveChanges addObject:change];
            s.changes=liveChanges;
            if (!AxsHomeBackdropGlassTestNativeApplyOriginal(s) ||
                host.window!=s.window || AxsHomeBackdropGlassTestNativeRouteFor(host)!=route) {
                AxsHomeBackdropGlassTestNativeRemove(host); return;
            }
            /* Geometry is committed before the route's synchronous glass update. */
            glass.layer.cornerRadius=AxsHomeBackdropGlassTestNativeRadius(host,route);
            glass.layer.cornerCurve=host.layer.cornerCurve;
            glass.layer.maskedCorners=host.layer.maskedCorners;
            AxsHomeBackdropGlassTestNativeSyncCorners(host.layer,glass.layer);
            [glass axs_homeBackdropUpdateForHost:glass style:1];
            BOOL nativeReady=[glass axs_homeBackdropNativeReady];
            if (!nativeReady && routeMayUnhide) {
                /* Same-event recovery for Quick/Notification only. */
                nativeReady=[glass axs_homeBackdropRebuildForHost:glass style:1];
            }
            if (!nativeReady) {
                /* A notification attachment which was healthy before this exact
                 * layout may see transient CA/filter readback while UIKit rebuilds
                 * its material subtree. Preserve that live layer/journal for this
                 * pass instead of restoring native material and making glass vanish.
                 * New attachments still fail closed; other routes are unchanged. */
                BOOL keepNotification=route==AxsHomeBackdropGlassTestNativeNotification &&
                    notificationWasReady && host.window==s.window &&
                    AxsHomeBackdropGlassTestNativeRouteFor(host)==route && glass.layer.superlayer==host.layer;
                if (keepNotification) {
                    glass.layer.hidden=NO;
                    if (host.layer.sublayers.firstObject!=glass.layer) {
                        [glass.layer removeFromSuperlayer]; [host.layer insertSublayer:glass.layer atIndex:0];
                    }
                    return;
                }
                AxsHomeBackdropGlassTestNativeRemove(host); return;
            }
            if (route==AxsHomeBackdropGlassTestNativeNotification) s.notificationEstablished=YES;
            /* An effect setter may have reordered our layer. Never require a
             * later lifecycle event to rediscover or reattach it. */
            if (glass.layer.superlayer!=host.layer || host.layer.sublayers.firstObject!=glass.layer) {
                [glass.layer removeFromSuperlayer]; [host.layer insertSublayer:glass.layer atIndex:0];
            }

        } @catch (__unused NSException *e) { AxsHomeBackdropGlassTestNativeRemove(host); }
        @finally { [CATransaction commit]; }
    } @catch (__unused NSException *e) { AxsHomeBackdropGlassTestNativeRemove(host); }
    @finally {
        objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestNativeBusyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        --AxsHomeBackdropGlassTestNativeTransactionDepth;
    }
}
static void AxsHomeBackdropGlassTestNativeScan(UIView *v,NSUInteger *budget,NSUInteger *count) {
    if (!v || !*budget || AxsHomeBackdropGlassTestNativeOwn(v)) return;
    if (AxsHomeBackdropGlassTestSearchMatches(v) || AxsHomeBackdropGlassTestSearchOwns(v)) return;
    --*budget;
    if (AxsHomeBackdropGlassTestNativeRouteFor(v)!=AxsHomeBackdropGlassTestNativeNone) {
        ++*count; AxsHomeBackdropGlassTestReconcileDockMaterial(v);
    }
    for (UIView *child in v.subviews.copy) {
        if (!*budget) break;
        AxsHomeBackdropGlassTestNativeScan(child,budget,count);
    }
}
void AxsHomeBackdropGlassTestReconcileSubtree(UIView *root,NSUInteger budget) {
    if (!NSThread.isMainThread || !root) return;
    NSUInteger count=0; budget=MIN(budget,256);
    AxsHomeBackdropGlassTestNativeScan(root,&budget,&count);
}
NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class ignoredClass) {
    (void)ignoredClass;
    if (!NSThread.isMainThread) return 0;
    NSUInteger budget=3000,count=0;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            AxsHomeBackdropGlassTestNativeScan(window,&budget,&count);
            if (!budget) return count;
        }
    }
    return count;
}
void AxsHomeBackdropGlassTestRefreshAllHosts(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshAllHosts();}); return; }
    for (UIView *host in AxsHomeBackdropGlassTestNativeHosts.allObjects) {
        if (AxsHomeBackdropGlassTestSearchMatches(host) || AxsHomeBackdropGlassTestSearchOwns(host)) continue;
        BOOL transientNotificationMiss=AxsHomeBackdropGlassTestCanRetainNotificationMaterial(host) &&
            AxsHomeBackdropGlassTestNativeRouteFor(host)==AxsHomeBackdropGlassTestNativeNone;
        if (!transientNotificationMiss) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);
        AxsHomeBackdropGlassTestReconcileDockMaterial(host);
    }
    (void)AxsHomeBackdropGlassTestScanDockMaterials(objc_getClass("MTMaterialView") ?: UIView.class);
    /* Preference changes must also restore detached/offwindow auxiliary dimming. */
    for (UIView *root in AxsHomeBackdropGlassTestNativeNotificationRoots.allObjects)
        AxsHomeBackdropGlassTestReconcileNotificationRoot(root);
    AxsHomeBackdropGlassTestRefreshAperture();
    AxsHomeBackdropGlassTestRefreshAperturePackageLayers();
    AxsHomeBackdropGlassTestRefreshWidgets();
    AxsHomeBackdropGlassTestRefreshFolders();
}

/* Original notification helper bf18/c098/bcec. The dimming overlay is never
 * treated as a glass host; only its known, foreground-free subtree may be hidden. */
static char AxsHomeBackdropGlassTestNativeNotificationKey;
static char AxsHomeBackdropGlassTestNativeNotificationBusyKey;
static UIView *AxsHomeBackdropGlassTestNativeNotificationDimming(UIView *root) {
    return AxsHomeBackdropGlassTestOriginalNotificationStackDimmingView(root);
}
static BOOL AxsHomeBackdropGlassTestNativeNotificationJournalOwns(AxsHomeBackdropGlassTestNativeAttachment *journal) {
    for (AxsHomeBackdropGlassTestNativeChange *r in journal.changes) {
        id target=r.target,current=nil;
        if (!target || !AxsHomeBackdropGlassTestNativeRead(target,r.key,&current) ||
            !AxsHomeBackdropGlassTestNativeEqual(current,r.applied)) return NO;
        if (r.pairedLayer) {
            id layerValue=nil;
            if ([(UIView *)target layer]!=r.pairedLayer ||
                !AxsHomeBackdropGlassTestNativeRead(r.pairedLayer,@"backgroundColor",&layerValue) ||
                !AxsHomeBackdropGlassTestNativeEqual(layerValue,r.layerApplied)) return NO;
        }
    }
    return YES;
}
void AxsHomeBackdropGlassTestReconcileNotificationRoot(UIView *root) {
    if (!root) return;
    if (!NSThread.isMainThread) {
        __weak UIView *weakRoot=root;
        dispatch_async(dispatch_get_main_queue(),^{
            if (weakRoot) AxsHomeBackdropGlassTestReconcileNotificationRoot(weakRoot);
        }); return;
    }
    if ([objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationBusyKey) boolValue]) return;
    ++AxsHomeBackdropGlassTestNativeTransactionDepth;
    objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationBusyKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        AxsHomeBackdropGlassTestNativeAttachment *journal=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey);
        AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
        BOOL active=settings.enabled && settings.bannerEnabled && root.window &&
            AxsHomeBackdropGlassTestOriginalIsKind(root,@"NCNotificationShortLookView");
        UIView *dimming=active ? AxsHomeBackdropGlassTestNativeNotificationDimming(root) : nil;
        UIView *material=active ? AxsHomeBackdropGlassTestOriginalNotificationBackgroundMaterialView(root) : nil;
        BOOL candidate=active && dimming && dimming!=root && [dimming isDescendantOfView:root] &&
            material && AxsHomeBackdropGlassTestOriginalRouteForHost(material)==AxsHomeBackdropGlassTestOriginalRouteNotification;
        AxsHomeBackdropGlassTestNativeAttachment *materialState=candidate ?
            objc_getAssociatedObject(material,&AxsHomeBackdropGlassTestNativeStateKey) : nil;
        BOOL materialReady=materialState.route==AxsHomeBackdropGlassTestNativeNotification && materialState.glass &&
            materialState.glass.layer.superlayer==material.layer && [materialState.glass axs_homeBackdropNativeReady];
        BOOL materialRetained=materialState.route==AxsHomeBackdropGlassTestNativeNotification &&
            materialState.notificationEstablished && materialState.glass &&
            materialState.glass.layer.superlayer==material.layer && !materialState.glass.layer.hidden;
        /* Original bcec operates on one preview's selected backgroundMaterialView
         * (or first depth-6 MTMaterialView), not every MTMaterialView in every
         * card beneath the ShortLook root. */
        BOOL canHide=candidate && (materialReady || materialRetained);
        if (canHide) {
            NSUInteger foregroundBudget=1024;
            canHide=!AxsHomeBackdropGlassTestNativeCarriesForeground(dimming.layer,&foregroundBudget);
        }
        if (!canHide) {
            if (journal) {
                if (!AxsHomeBackdropGlassTestNativeRestore(journal)) return;
                objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            [AxsHomeBackdropGlassTestNativeNotificationRoots removeObject:root];
            return;
        }
        if (journal && journal.host==root && journal.window==root.window &&
            journal.auxiliaryLayer==dimming.layer &&
            fabs(dimming.layer.cornerRadius-material.layer.cornerRadius)<0.001 &&
            dimming.layer.maskedCorners==material.layer.maskedCorners &&
            AxsHomeBackdropGlassTestNativeEqual(dimming.layer.cornerCurve,material.layer.cornerCurve) &&
            AxsHomeBackdropGlassTestNativeNotificationJournalOwns(journal)) return;
        if (journal) {
            if (!AxsHomeBackdropGlassTestNativeRestore(journal)) return;
            objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        journal=[AxsHomeBackdropGlassTestNativeAttachment new];
        journal.host=root; journal.window=root.window; journal.route=AxsHomeBackdropGlassTestNativeNotification;
        journal.allowDetachedLayerRestore=YES; journal.auxiliaryLayer=dimming.layer;
        journal.changes=[NSMutableArray array];
        objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey,journal,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        /* Recovered bcec: make the stack dimming surface follow the selected
         * notification material's exact radius, masked corners and curve. */
        BOOL syncedCorners=
            AxsHomeBackdropGlassTestNativeSet(journal,dimming.layer,@"cornerRadius",@(material.layer.cornerRadius),NO) &&
            AxsHomeBackdropGlassTestNativeSet(journal,dimming.layer,@"maskedCorners",@(material.layer.maskedCorners),NO) &&
            AxsHomeBackdropGlassTestNativeSet(journal,dimming.layer,@"cornerCurve",material.layer.cornerCurve,NO);
        if (!syncedCorners || !AxsHomeBackdropGlassTestNativeHide(journal,dimming.layer) || !journal.changes.count) {
            if (AxsHomeBackdropGlassTestNativeRestore(journal))
                objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            BOOL pending=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey)!=nil;
            if (pending && !AxsHomeBackdropGlassTestNativeNotificationRoots)
                AxsHomeBackdropGlassTestNativeNotificationRoots=[NSHashTable weakObjectsHashTable];
            if (pending) [AxsHomeBackdropGlassTestNativeNotificationRoots addObject:root];
            else [AxsHomeBackdropGlassTestNativeNotificationRoots removeObject:root];
            return;
        }
        if (!AxsHomeBackdropGlassTestNativeNotificationRoots)
            AxsHomeBackdropGlassTestNativeNotificationRoots=[NSHashTable weakObjectsHashTable];
        [AxsHomeBackdropGlassTestNativeNotificationRoots addObject:root];
    } @catch (__unused NSException *exception) {
        AxsHomeBackdropGlassTestNativeAttachment *journal=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey);
        if (journal && AxsHomeBackdropGlassTestNativeRestore(journal))
            objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        BOOL pending=objc_getAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationKey)!=nil;
        if (pending) {
            if (!AxsHomeBackdropGlassTestNativeNotificationRoots)
                AxsHomeBackdropGlassTestNativeNotificationRoots=[NSHashTable weakObjectsHashTable];
            [AxsHomeBackdropGlassTestNativeNotificationRoots addObject:root];
        } else [AxsHomeBackdropGlassTestNativeNotificationRoots removeObject:root];
    } @finally {
        [CATransaction commit];
        objc_setAssociatedObject(root,&AxsHomeBackdropGlassTestNativeNotificationBusyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        --AxsHomeBackdropGlassTestNativeTransactionDepth;
    }
}

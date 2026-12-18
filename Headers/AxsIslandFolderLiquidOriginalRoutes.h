#pragma once
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#include <string.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidOriginalRoute) {
    AxsIslandFolderLiquidOriginalRouteNone = 0,
    AxsIslandFolderLiquidOriginalRouteDock,
    AxsIslandFolderLiquidOriginalRouteNotification,
    AxsIslandFolderLiquidOriginalRouteQuick,
    AxsIslandFolderLiquidOriginalRouteSearch
};

static inline BOOL AxsIslandFolderLiquidOriginalIsKind(UIView * _Nullable view, NSString *className) {
    Class cls = NSClassFromString(className);
    return view && cls && [view isKindOfClass:cls];
}

/* Never cast objc_msgSend for a private selector until its runtime ABI matches.
   Objective-C signatures include self and _cmd in numberOfArguments. */
static inline const char * _Nullable AxsIslandFolderLiquidOriginalSkipTypeQualifiers(const char * _Nullable type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static inline BOOL AxsIslandFolderLiquidOriginalGetterArgumentsAreObjectAndSEL(NSMethodSignature *sig) {
    if (!sig || sig.numberOfArguments != 2) return NO;
    const char *selfType = AxsIslandFolderLiquidOriginalSkipTypeQualifiers([sig getArgumentTypeAtIndex:0]);
    const char *cmdType = AxsIslandFolderLiquidOriginalSkipTypeQualifiers([sig getArgumentTypeAtIndex:1]);
    return selfType && selfType[0] == '@' && cmdType && cmdType[0] == ':';
}
static inline BOOL AxsIslandFolderLiquidOriginalHasObjectGetterABI(id object, SEL selector) {
    NSMethodSignature *sig = object && selector ? [object methodSignatureForSelector:selector] : nil;
    const char *type = AxsIslandFolderLiquidOriginalSkipTypeQualifiers(sig.methodReturnType);
    return AxsIslandFolderLiquidOriginalGetterArgumentsAreObjectAndSEL(sig) &&
        sig.methodReturnLength == sizeof(id) && type && type[0] == '@';
}
static inline BOOL AxsIslandFolderLiquidOriginalHasCGFloatGetterABI(id object, SEL selector) {
    NSMethodSignature *sig = object && selector ? [object methodSignatureForSelector:selector] : nil;
    const char *type = AxsIslandFolderLiquidOriginalSkipTypeQualifiers(sig.methodReturnType);
    const char *expected = AxsIslandFolderLiquidOriginalSkipTypeQualifiers(@encode(CGFloat));
    return AxsIslandFolderLiquidOriginalGetterArgumentsAreObjectAndSEL(sig) &&
        sig.methodReturnLength == sizeof(CGFloat) && type && expected && strcmp(type, expected) == 0;
}

/* Mirrors Liquidify 0x8294: descendant-only DFS; test each child before
   recursing, and stop at the original caller-supplied edge depth. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalFindDescendant(
    UIView * _Nullable root, Class _Nullable targetClass, NSUInteger depth) {
    if (!root || !targetClass || depth == 0) return nil;
    for (UIView *child in root.subviews) {
        if ([child isKindOfClass:targetClass]) return child;
        UIView *found = AxsIslandFolderLiquidOriginalFindDescendant(child, targetClass, depth - 1);
        if (found) return found;
    }
    return nil;
}

/* Mirrors Liquidify 0xb330: read the real ivar (not KVC), and accept it only
   when it is a UIView. class_getInstanceVariable searches the class hierarchy. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalQuickContainer(UIView * _Nullable button) {
    if (!AxsIslandFolderLiquidOriginalIsKind(button, @"CSQuickActionsButton")) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(button), "_containerView");
    if (!ivar) return nil;
    const char *encoding = ivar_getTypeEncoding(ivar);
    if (!encoding || encoding[0] != '@') return nil;
    id value = object_getIvar(button, ivar);
    return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
}

/* Liquidify 0x56e0: current _containerView -> UIVisualEffectView DFS depth 4.
   Re-run for every event; no cached container/effect pointer. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalQuickHost(UIView * _Nullable button) {
    UIView *container = AxsIslandFolderLiquidOriginalQuickContainer(button);
    Class effectClass = NSClassFromString(@"UIVisualEffectView");
    return container && effectClass
        ? AxsIslandFolderLiquidOriginalFindDescendant(container, effectClass, 4) : nil;
}

/* Liquidify 0x5784: SBDockView itself is the lookup root, but the glass host
   passed to 0xb3ec/0x4c88 is its first immediate MTMaterialView child. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalFindDirectDockMaterial(UIView * _Nullable dock) {
    if (!AxsIslandFolderLiquidOriginalIsKind(dock, @"SBDockView")) return nil;
    Class materialClass = NSClassFromString(@"MTMaterialView");
    if (!materialClass) return nil;
    for (UIView *child in dock.subviews) {
        if (![child isKindOfClass:materialClass]) continue;
        /* 0x5784 accepts the first matching immediate child only, then rejects
           CGRectIsEmpty(frame) or width/height <= 1; it does not try later ones. */
        CGRect frame = child.frame;
        return (CGRectIsEmpty(frame) || CGRectGetWidth(frame) <= 1.0 ||
                CGRectGetHeight(frame) <= 1.0) ? nil : child;
    }
    return nil;
}

/* The floating-dock path (0x59dc, reached after its backgroundView/layout
   hooks) DFSes the current backgroundView for MTMaterialView, depth 6. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalFloatingDockBackground(UIView *dock) {
    if (!AxsIslandFolderLiquidOriginalIsKind(dock, @"SBFloatingDockPlatterView")) return nil;
    SEL selector = sel_registerName("backgroundView");
    if (![dock respondsToSelector:selector]) return nil;
    @try {
        if (!AxsIslandFolderLiquidOriginalHasObjectGetterABI(dock, selector)) return nil;
        id (*send)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id value = send(dock, selector);
        return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
    } @catch (__unused NSException *exception) { return nil; }
}
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalFindFloatingDockMaterial(UIView * _Nullable dock) {
    UIView *background = AxsIslandFolderLiquidOriginalFloatingDockBackground(dock);
    Class materialClass = NSClassFromString(@"MTMaterialView");
    UIView *host = background && materialClass
        ? AxsIslandFolderLiquidOriginalFindDescendant(background, materialClass, 6) : nil;
    if (!host) return nil;
    CGRect frame = host.frame;
    return (CGRectIsEmpty(frame) || CGRectGetWidth(frame) <= 1.0 ||
            CGRectGetHeight(frame) <= 1.0) ? nil : host;
}
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalDockHostForRoot(UIView * _Nullable dock) {
    if (AxsIslandFolderLiquidOriginalIsKind(dock, @"SBDockView"))
        return AxsIslandFolderLiquidOriginalFindDirectDockMaterial(dock);
    if (AxsIslandFolderLiquidOriginalIsKind(dock, @"SBFloatingDockPlatterView"))
        return AxsIslandFolderLiquidOriginalFindFloatingDockMaterial(dock);
    return nil;
}

static inline id _Nullable AxsIslandFolderLiquidOriginalIvarValue(id _Nullable object, const char * _Nullable name) {
    if (!object || !name) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    if (!ivar) return nil;
    const char *encoding = ivar_getTypeEncoding(ivar);
    /* object_getIvar is only defined for object ivars; reject scalar/pointer fields. */
    if (!encoding || encoding[0] != '@') return nil;
    return object_getIvar(object, ivar);
}

static inline id _Nullable AxsIslandFolderLiquidOriginalKVCObject(id object, NSString *key) {
    if (!object || !key.length) return nil;
    @try { return [object valueForKey:key]; }
    @catch (__unused NSException *exception) { return nil; }
}
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalKVCView(id object, NSString *key) {
    id value = AxsIslandFolderLiquidOriginalKVCObject(object, key);
    return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
}
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalIvarView(id object, const char *name) {
    id value = AxsIslandFolderLiquidOriginalIvarValue(object, name);
    return [value isKindOfClass:UIView.class] ? (UIView *)value : nil;
}

/* 0xc098 -> 0xbf18: auxiliary stack-dimming view lookup, not a glass host.
   Preserve KVC-property then real-ivar fallback order. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalStackDimmingView(id root) {
    UIView *view = AxsIslandFolderLiquidOriginalKVCView(root, @"stackDimmingOverlayView");
    if (!view) view = AxsIslandFolderLiquidOriginalIvarView(root, "_stackDimmingOverlayView");
    if (!view) view = AxsIslandFolderLiquidOriginalKVCView(root, @"stackDimmingView");
    if (!view) view = AxsIslandFolderLiquidOriginalIvarView(root, "_stackDimmingView");
    return view;
}
/* 0xbb78 fallback only after direct root lookup failed. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalNotificationStackDimmingView(id root) {
    UIView *view = AxsIslandFolderLiquidOriginalStackDimmingView(root);
    if (view) return view;
    id manager = AxsIslandFolderLiquidOriginalKVCObject(root, @"contentSizeManagingView");
    if (!manager) manager = AxsIslandFolderLiquidOriginalIvarValue(root, "_contentSizeManagingView");
    view = AxsIslandFolderLiquidOriginalKVCView(manager, @"stackDimmingView");
    if (!view) view = AxsIslandFolderLiquidOriginalIvarView(manager, "_stackDimmingView");
    return view;
}
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalNotificationBackgroundMaterialView(id preview) {
    if (![preview isKindOfClass:UIView.class]) return nil;
    /* Liquidify 0xbcec first asks the preview for backgroundMaterialView; only
     * if absent does it DFS MTMaterialView to depth 6. Do not select an
     * arbitrary later card from a whole ShortLook subtree. */
    UIView *view=AxsIslandFolderLiquidOriginalKVCView(preview,@"backgroundMaterialView");
    if (view) return view;
    Class materialClass=NSClassFromString(@"MTMaterialView");
    return materialClass ? AxsIslandFolderLiquidOriginalFindDescendant(preview,materialClass,6) : nil;
}
/* Notification controller lookup (0xbb78): KVC viewForPreview first, then
   view only when UIKit says it is already loaded. Never call loadView. */
static inline UIView * _Nullable AxsIslandFolderLiquidOriginalNotificationViewForController(id controller) {
    if (!controller) return nil;
    UIView *preview = AxsIslandFolderLiquidOriginalKVCView(controller, @"viewForPreview");
    if (preview) return preview;
    if (![controller isKindOfClass:UIViewController.class] || ![(UIViewController *)controller isViewLoaded]) return nil;
    return AxsIslandFolderLiquidOriginalKVCView(controller, @"view");
}

/* Route-specific fallback passed into the original shared 0x4c88 path.
   Dock's 0x5784 reads dock._visualConfiguration.dockBackgroundViewCornerRadius;
   its exact no-config/nonpositive fallback is 0x4047000000000000 (46.0). */
static inline CGFloat AxsIslandFolderLiquidOriginalRadius(UIView *host,
                                                              AxsIslandFolderLiquidOriginalRoute route) {
    if (!host) return 0.0;
    switch (route) {
        case AxsIslandFolderLiquidOriginalRouteDock: {
            UIView *dock = host.superview;
            if (!AxsIslandFolderLiquidOriginalIsKind(dock, @"SBDockView")) {
                for (UIView *cursor = host.superview; cursor; cursor = cursor.superview)
                    if (AxsIslandFolderLiquidOriginalIsKind(cursor, @"SBFloatingDockPlatterView")) {
                        dock = cursor; break;
                    }
            }
            if (AxsIslandFolderLiquidOriginalIsKind(dock, @"SBDockView")) {
                id config = AxsIslandFolderLiquidOriginalIvarValue(dock, "_visualConfiguration");
                SEL radiusSEL = sel_registerName("dockBackgroundViewCornerRadius");
                if ([config respondsToSelector:radiusSEL]) {
                    @try {
                        if (AxsIslandFolderLiquidOriginalHasCGFloatGetterABI(config, radiusSEL)) {
                            CGFloat (*send)(id, SEL) = (CGFloat (*)(id, SEL))objc_msgSend;
                            CGFloat radius = send(config, radiusSEL);
                            if (radius > 0.0 && isfinite(radius)) return radius;
                        }
                    } @catch (__unused NSException *exception) { }
                }
                return 46.0;
            }
            /* 0x59dc: dock selector radius, then selected material layer,
               current backgroundView layer, then half its shorter bound. */
            UIView *background = AxsIslandFolderLiquidOriginalFloatingDockBackground(dock);
            SEL continuousSEL = sel_registerName("currentContinuousCornerRadius");
            if ([dock respondsToSelector:continuousSEL]) {
                @try {
                    if (AxsIslandFolderLiquidOriginalHasCGFloatGetterABI(dock, continuousSEL)) {
                        CGFloat (*send)(id, SEL) = (CGFloat (*)(id, SEL))objc_msgSend;
                        CGFloat radius = send(dock, continuousSEL);
                        if (radius > 0.0 && isfinite(radius)) return radius;
                    }
                } @catch (__unused NSException *exception) { }
            }
            if (host.layer.cornerRadius > 0.0 && isfinite(host.layer.cornerRadius)) return host.layer.cornerRadius;
            if (background.layer.cornerRadius > 0.0 && isfinite(background.layer.cornerRadius)) return background.layer.cornerRadius;
            return background ? MIN(background.bounds.size.width, background.bounds.size.height) / 2.0 : 0.0;
        }
        case AxsIslandFolderLiquidOriginalRouteNotification:
            return 13.0;
        case AxsIslandFolderLiquidOriginalRouteQuick:
            return CGRectGetHeight(host.bounds) / 2.0;
        case AxsIslandFolderLiquidOriginalRouteSearch:
            return 15.0;
        default:
            return 0.0;
    }
}

static inline BOOL AxsIslandFolderLiquidOriginalHasAncestor(
    UIView *view, NSString *className, NSUInteger maxAncestors) {
    Class cls = NSClassFromString(className);
    UIView *cursor = view;
    for (NSUInteger n = 0; n < maxAncestors; ++n) {
        cursor = cursor.superview; /* original predicates exclude self */
        if (!cursor) return NO;
        if (cls && [cursor isKindOfClass:cls]) return YES;
    }
    return NO;
}

static inline AxsIslandFolderLiquidOriginalRoute
AxsIslandFolderLiquidOriginalRouteForHost(UIView *host) {
    if (!host) return AxsIslandFolderLiquidOriginalRouteNone;

    /* Quick's original host is the depth-4 effect descendant of its button's
       actual _containerView; ancestry alone is not sufficient. */
    if (AxsIslandFolderLiquidOriginalIsKind(host, @"UIVisualEffectView")) {
        UIView *cursor = host.superview;
        for (NSUInteger n = 0; cursor && n < 64; ++n, cursor = cursor.superview) {
            if (AxsIslandFolderLiquidOriginalIsKind(cursor, @"CSQuickActionsButton") &&
                AxsIslandFolderLiquidOriginalQuickHost(cursor) == host)
                return AxsIslandFolderLiquidOriginalRouteQuick;
        }
        return AxsIslandFolderLiquidOriginalRouteNone;
    }

    Class materialClass = NSClassFromString(@"MTMaterialView");
    if (!materialClass || ![host isKindOfClass:materialClass])
        return AxsIslandFolderLiquidOriginalRouteNone;

    /* Dock standard route selects only the direct MTMaterialView child found
       by 0x5784. Floating route selects a depth-6 descendant of backgroundView. */
    if (AxsIslandFolderLiquidOriginalFindDirectDockMaterial(host.superview) == host)
        return AxsIslandFolderLiquidOriginalRouteDock;
    for (UIView *cursor = host.superview; cursor; cursor = cursor.superview) {
        if (AxsIslandFolderLiquidOriginalIsKind(cursor, @"SBFloatingDockPlatterView")) {
            if (AxsIslandFolderLiquidOriginalFindFloatingDockMaterial(cursor) == host)
                return AxsIslandFolderLiquidOriginalRouteDock;
        }
    }

    /* Search 0xc0f0 requires the dynamic class name to be exactly
       MTMaterialView and checks the next eight ancestors, excluding self. */
    if (object_getClass(host) == materialClass &&
        AxsIslandFolderLiquidOriginalHasAncestor(host, @"SBFolderScrollAccessoryView", 8))
        return AxsIslandFolderLiquidOriginalRouteSearch;

    /* 0xc198/0xc1f8 exclude folder contexts before 0x9a2c: once thunks
       0x5e104/0x5e118 resolve SBFolderIconImageView / SBFolderBackgroundView. */
    if (AxsIslandFolderLiquidOriginalHasAncestor(host, @"SBFolderIconImageView", 8) ||
        AxsIslandFolderLiquidOriginalHasAncestor(host, @"SBFolderBackgroundView", 6))
        return AxsIslandFolderLiquidOriginalRouteNone;

    /* Notification 0x9a2c then checks the next eight ancestors. */
    if (AxsIslandFolderLiquidOriginalHasAncestor(host, @"NCNotificationListView", 8) ||
        AxsIslandFolderLiquidOriginalHasAncestor(host, @"NCNotificationShortLookView", 8))
        return AxsIslandFolderLiquidOriginalRouteNotification;

    return AxsIslandFolderLiquidOriginalRouteNone;
}

NS_ASSUME_NONNULL_END

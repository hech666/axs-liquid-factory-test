#import "AxsHomeBackdropGlassTestAperture.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestAperturePackageLayers.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <string.h>

@interface AxsHomeBackdropGlassTestApertureFakeGainMapLayer : CALayer {
    __unsafe_unretained NSString *_renderMode;
}
@property(nonatomic, assign) NSString *renderMode;
@end
@implementation AxsHomeBackdropGlassTestApertureFakeGainMapLayer
@synthesize renderMode = _renderMode;
@end

typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestApertureGainMapHookKind) {
    AxsHomeBackdropGlassTestApertureGainMapInitFrame,
    AxsHomeBackdropGlassTestApertureGainMapLayout,
    AxsHomeBackdropGlassTestApertureGainMapLayerClass,
    AxsHomeBackdropGlassTestApertureGainMapTransition
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestApertureGainMapHookKind kind;
    BOOL classMethod;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
    NSInteger diagnosticStatus;
    BOOL firstHitLogged;
} AxsHomeBackdropGlassTestApertureGainMapHook;
#define AXS_GM_HOOK(c,s,k,cm) { c, s, k, cm, Nil, NULL, NULL, NULL, NO, -1, NO }
static AxsHomeBackdropGlassTestApertureGainMapHook AxsHomeBackdropGlassTestApertureGainMapHooks[] = {
    AXS_GM_HOOK("_SBGainMapView", "initWithFrame:", AxsHomeBackdropGlassTestApertureGainMapInitFrame, NO),
    AXS_GM_HOOK("_SBGainMapView", "layoutSubviews", AxsHomeBackdropGlassTestApertureGainMapLayout, NO),
    AXS_GM_HOOK("_SBGainMapView", "layerClass", AxsHomeBackdropGlassTestApertureGainMapLayerClass, YES),
    AXS_GM_HOOK("SAUILayoutSpecifyingElementViewController", "_configureTransitionShadowViewIfNecessary", AxsHomeBackdropGlassTestApertureGainMapTransition, NO),
    AXS_GM_HOOK("SAUILayoutSpecifyingElementViewController", "_layoutTransitionShadowView", AxsHomeBackdropGlassTestApertureGainMapTransition, NO)
};
#undef AXS_GM_HOOK
static BOOL AxsHomeBackdropGlassTestApertureGainMapDidAdjust;
static const NSUInteger AxsHomeBackdropGlassTestApertureGainMapHookLimit =
    sizeof(AxsHomeBackdropGlassTestApertureGainMapHooks) / sizeof(AxsHomeBackdropGlassTestApertureGainMapHooks[0]);

typedef id (*AxsHomeBackdropGlassTestApertureGainMapInitIMP)(__unsafe_unretained id, SEL, CGRect)
    __attribute__((ns_returns_retained));
typedef void (*AxsHomeBackdropGlassTestApertureGainMapVoidIMP)(id, SEL);
typedef Class (*AxsHomeBackdropGlassTestApertureGainMapClassIMP)(id, SEL);
static const char *AxsHomeBackdropGlassTestApertureGainMapUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsHomeBackdropGlassTestApertureGainMapFeatureActive(void) {
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    return settings.enabled && settings.dynamicIslandEnabled;
}
static const NSUInteger AxsHomeBackdropGlassTestGainMapSnapshotLimit = 32;
static NSUInteger AxsHomeBackdropGlassTestGainMapSnapshotCount;
static NSMutableSet<NSString *> *AxsHomeBackdropGlassTestGainMapSnapshotKeys;
static NSMutableSet<NSString *> *AxsHomeBackdropGlassTestGainMapEventKeys;
static BOOL AxsHomeBackdropGlassTestGainMapIsDiagnosticThread(void) {
    @try { return NSThread.isMainThread &&
        AxsHomeBackdropGlassTestGainMapSnapshotCount < AxsHomeBackdropGlassTestGainMapSnapshotLimit &&
        AxsHomeBackdropGlassTestGainMapEventKeys.count < AxsHomeBackdropGlassTestGainMapSnapshotLimit &&
        [NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]; }
    @catch (__unused NSException *exception) { return NO; }
}
static NSString *AxsHomeBackdropGlassTestGainMapClassName(id object) {
    @try { Class cls = object ? object_getClass(object) : Nil; return cls ? NSStringFromClass(cls) : @"none"; }
    @catch (__unused NSException *exception) { return @"unreadable"; }
}
static NSString *AxsHomeBackdropGlassTestGainMapColorRGBA(UIColor *color, UITraitCollection *traits) {
    @try {
        if (!color) return @"none";
        if (traits && [color respondsToSelector:@selector(resolvedColorWithTraitCollection:)])
            color = [color resolvedColorWithTraitCollection:traits];
        CGFloat red = 0, green = 0, blue = 0, alpha = 0;
        if ([color getRed:&red green:&green blue:&blue alpha:&alpha])
            return [NSString stringWithFormat:@"%.3f,%.3f,%.3f,%.3f", (double)red, (double)green, (double)blue, (double)alpha];
        CGFloat white = 0;
        if ([color getWhite:&white alpha:&alpha])
            return [NSString stringWithFormat:@"%.3f,%.3f,%.3f,%.3f", (double)white, (double)white, (double)white, (double)alpha];
        return @"unreadable";
    } @catch (__unused NSException *exception) { return @"unreadable"; }
}
static NSString *AxsHomeBackdropGlassTestGainMapRenderMode(CALayer *layer) {
    @try {
        id value = [layer valueForKey:@"renderMode"];
        if (!value) return @"none";
        NSString *text = [value description] ?: @"unreadable";
        return text.length > 64 ? [[text substringToIndex:64] stringByAppendingString:@"…"] : text;
    } @catch (__unused NSException *exception) { return @"unavailable"; }
}
static NSString *AxsHomeBackdropGlassTestGainMapViewFields(UIView *view) {
    @try {
        if (!view) return @"view=none";
        CALayer *layer = view.layer;
        CALayer *presentation = layer.presentationLayer;
        UIView *parent = view.superview;
        NSString *screenRect = @"none";
        if (view.window) @try { screenRect = NSStringFromCGRect([view convertRect:view.bounds toView:nil]); }
            @catch (__unused NSException *exception) { screenRect = @"unreadable"; }
        CALayer *mask = layer.mask;
        NSArray<UIView *> *siblings = parent ? parent.subviews : @[];
        NSUInteger parentIndex = parent ? [siblings indexOfObjectIdenticalTo:view] : NSNotFound;
        return [NSString stringWithFormat:
            @"view=%p/%@ parent=%p/%@ actualLayerClass=%@ frame=%@ bounds=%@ transform=(%.5f,%.5f,%.5f,%.5f,%.2f,%.2f) screenRect=%@ masksToBounds=%d cornerRadius=%.3f presentationBounds=%@ presentationRadius=%@ bgViewRGBA=%@ bgLayerRGBA=%@ mask=%p/%@ borderWidth=%.3f borderRGBA=%@ renderMode=%@ viewHidden=%d viewAlpha=%.3f layerHidden=%d layerOpacity=%.3f zPosition=%.3f parentSubviewIndex=%lu parentSubviewCount=%lu",
            (void *)view, AxsHomeBackdropGlassTestGainMapClassName(view), (void *)parent,
            AxsHomeBackdropGlassTestGainMapClassName(parent), AxsHomeBackdropGlassTestGainMapClassName(layer),
            NSStringFromCGRect(view.frame), NSStringFromCGRect(view.bounds), (double)view.transform.a,
            (double)view.transform.b, (double)view.transform.c, (double)view.transform.d,
            (double)view.transform.tx, (double)view.transform.ty, screenRect, (int)layer.masksToBounds,
            (double)layer.cornerRadius, presentation ? NSStringFromCGRect(presentation.bounds) : @"none",
            presentation ? [NSString stringWithFormat:@"%.3f", (double)presentation.cornerRadius] : @"none",
            AxsHomeBackdropGlassTestGainMapColorRGBA(view.backgroundColor, view.traitCollection),
            AxsHomeBackdropGlassTestGainMapColorRGBA(layer.backgroundColor ?
                [UIColor colorWithCGColor:layer.backgroundColor] : nil, view.traitCollection),
            (void *)mask, AxsHomeBackdropGlassTestGainMapClassName(mask), (double)layer.borderWidth,
            AxsHomeBackdropGlassTestGainMapColorRGBA(layer.borderColor ?
                [UIColor colorWithCGColor:layer.borderColor] : nil, view.traitCollection),
            AxsHomeBackdropGlassTestGainMapRenderMode(layer), (int)view.hidden, (double)view.alpha,
            (int)layer.hidden, (double)layer.opacity, (double)layer.zPosition,
            (unsigned long)parentIndex, (unsigned long)siblings.count];
    } @catch (__unused NSException *exception) { return @"snapshot=exception"; }
}
static void AxsHomeBackdropGlassTestGainMapRecordEvent(NSString *key, NSString *message) {
    @try {
        if (!AxsHomeBackdropGlassTestGainMapIsDiagnosticThread() || !key || !message) return;
        if (!AxsHomeBackdropGlassTestGainMapEventKeys)
            AxsHomeBackdropGlassTestGainMapEventKeys = [NSMutableSet set];
        if ([AxsHomeBackdropGlassTestGainMapEventKeys containsObject:key]) return;
        [AxsHomeBackdropGlassTestGainMapEventKeys addObject:key];
        AxsHomeBackdropGlassTestDiagnosticApertureRecord(message);
    } @catch (__unused NSException *exception) { }
}
static void AxsHomeBackdropGlassTestGainMapRecordGeometry(NSString *key, NSString *message) {
    @try {
        if (!AxsHomeBackdropGlassTestGainMapIsDiagnosticThread() || !key || !message) return;
        if (!AxsHomeBackdropGlassTestGainMapSnapshotKeys)
            AxsHomeBackdropGlassTestGainMapSnapshotKeys = [NSMutableSet set];
        if ([AxsHomeBackdropGlassTestGainMapSnapshotKeys containsObject:key] ||
            AxsHomeBackdropGlassTestGainMapSnapshotCount >= AxsHomeBackdropGlassTestGainMapSnapshotLimit) return;
        [AxsHomeBackdropGlassTestGainMapSnapshotKeys addObject:key];
        ++AxsHomeBackdropGlassTestGainMapSnapshotCount;
        AxsHomeBackdropGlassTestDiagnosticApertureRecord(message);
    } @catch (__unused NSException *exception) { }
}
static void AxsHomeBackdropGlassTestGainMapRecordFirstHit(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot, id object, NSString *tag, NSString *detail) {
    @try {
        if (!slot || slot->firstHitLogged || !AxsHomeBackdropGlassTestGainMapIsDiagnosticThread()) return;
        slot->firstHitLogged = YES;
        AxsHomeBackdropGlassTestDiagnosticApertureRecord([NSString stringWithFormat:
            @"[AXS-RH29-DIAG] %@ hook=%s/%s firstHit=1 object=%p/%@ %@",
            tag, slot->className, slot->selectorName, (void *)object,
            AxsHomeBackdropGlassTestGainMapClassName(object), detail ?: @""]);
    } @catch (__unused NSException *exception) { }
}
static void AxsHomeBackdropGlassTestGainMapSnapshot(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot, UIView *view, NSString *stage, NSString *decision) {
    @try {
        if (!slot || !view || !AxsHomeBackdropGlassTestGainMapIsDiagnosticThread()) return;
        NSString *fields = AxsHomeBackdropGlassTestGainMapViewFields(view);
        NSString *key = [NSString stringWithFormat:@"%p|%s|%@|%@", (void *)view, slot->selectorName,
            stage ?: @"", fields];
        AxsHomeBackdropGlassTestGainMapRecordGeometry(key, [NSString stringWithFormat:
            @"[AXS-RH29-DIAG] GAINMAP_SNAP hook=%s/%s stage=%@ decision=%@ snapshot=%lu/%lu %@",
            slot->className, slot->selectorName, stage ?: @"unknown", decision ?: @"none",
            (unsigned long)AxsHomeBackdropGlassTestGainMapSnapshotCount,
            (unsigned long)AxsHomeBackdropGlassTestGainMapSnapshotLimit, fields]);
    } @catch (__unused NSException *exception) { }
}
static void AxsHomeBackdropGlassTestGainMapTransitionSnapshot(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot, id owner, NSString *stage) {
    @try {
        if (!slot || !owner || !AxsHomeBackdropGlassTestGainMapIsDiagnosticThread()) return;
        Ivar ivar = class_getInstanceVariable([owner class], "_contentsTransitionShadowView");
        id value = ivar ? object_getIvar(owner, ivar) : nil;
        NSString *ownerInfo = [NSString stringWithFormat:@"owner=%p/%@ ivar=%@ shadow=%p/%@",
            (void *)owner, AxsHomeBackdropGlassTestGainMapClassName(owner), ivar ? @"present" : @"missing",
            (void *)value, AxsHomeBackdropGlassTestGainMapClassName(value)];
        if ([value isKindOfClass:UIView.class]) {
            NSString *fields = AxsHomeBackdropGlassTestGainMapViewFields((UIView *)value);
            NSString *key = [NSString stringWithFormat:@"%p|%s|%@|%@", (void *)value, slot->selectorName, stage, fields];
            AxsHomeBackdropGlassTestGainMapRecordGeometry(key, [NSString stringWithFormat:
                @"[AXS-RH29-DIAG] TRANSITION_SHADOW hook=%s stage=%@ snapshot=%lu/%lu %@ %@",
                slot->selectorName, stage, (unsigned long)AxsHomeBackdropGlassTestGainMapSnapshotCount,
                (unsigned long)AxsHomeBackdropGlassTestGainMapSnapshotLimit, ownerInfo, fields]);
        } else {
            NSString *key = [NSString stringWithFormat:@"transition|%s|%@|%@", slot->selectorName, stage, ownerInfo];
            AxsHomeBackdropGlassTestGainMapRecordEvent(key, [NSString stringWithFormat:
                @"[AXS-RH29-DIAG] TRANSITION_SHADOW hook=%s stage=%@ %@",
                slot->selectorName, stage, ownerInfo]);
        }
    } @catch (__unused NSException *exception) { }
}
static void AxsHomeBackdropGlassTestGainMapInstallStatus(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot, NSInteger state, NSString *status) {
    @try {
        if (!slot || slot->diagnosticStatus == state) return;
        slot->diagnosticStatus = state;
        AxsHomeBackdropGlassTestDiagnosticApertureRecord([NSString stringWithFormat:
            @"[AXS-RH29-DIAG] GAINMAP_INSTALL class=%s selector=%s status=%@ installed=%d",
            slot->className, slot->selectorName, status ?: @"unknown", (int)slot->installed]);
    } @catch (__unused NSException *exception) { }
}
// Initializer method-family return convention is +1; an ordinary ARC block
// returns +0, so this hook must be a retained-return C IMP.
static id AxsHomeBackdropGlassTestApertureGainMapInitWithFrame(
        __unsafe_unretained id object, SEL selector, CGRect frame)
    __attribute__((ns_returns_retained));
static id AxsHomeBackdropGlassTestApertureGainMapInitWithFrame(
        __unsafe_unretained id object, SEL selector, CGRect frame) {
    AxsHomeBackdropGlassTestApertureGainMapHook *slot =
        &AxsHomeBackdropGlassTestApertureGainMapHooks[0];
    AxsHomeBackdropGlassTestApertureGainMapInitIMP original =
        (AxsHomeBackdropGlassTestApertureGainMapInitIMP)slot->original;
    id result = original(object, selector, frame);
    if (result && AxsHomeBackdropGlassTestApertureGainMapFeatureActive()) {
        AxsHomeBackdropGlassTestGainMapRecordFirstHit(slot, result, @"GAINMAP_HIT", @"init");
        AxsHomeBackdropGlassTestGainMapSnapshot(slot, (UIView *)result, @"init-before-black", @"original-policy");
        [(UIView *)result setBackgroundColor:UIColor.blackColor];
        AxsHomeBackdropGlassTestGainMapSnapshot(slot, (UIView *)result, @"init-after-black", @"original-policy");
    }
    return result;
}
static BOOL AxsHomeBackdropGlassTestApertureGainMapSignature(
        Method method, AxsHomeBackdropGlassTestApertureGainMapHookKind kind) {
    if (!method) return NO;
    unsigned int expected = kind == AxsHomeBackdropGlassTestApertureGainMapInitFrame ? 3U : 2U;
    if (method_getNumberOfArguments(method) != expected) return NO;
    char result[128] = {0}, selfType[32] = {0}, command[32] = {0}, argument[128] = {0};
    method_getReturnType(method, result, sizeof(result));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, command, sizeof(command));
    const char *ret = AxsHomeBackdropGlassTestApertureGainMapUnqualify(result);
    const char *self = AxsHomeBackdropGlassTestApertureGainMapUnqualify(selfType);
    const char *cmd = AxsHomeBackdropGlassTestApertureGainMapUnqualify(command);
    if (!ret || !self || !cmd || self[0] != '@' || cmd[0] != ':') return NO;
    if (kind == AxsHomeBackdropGlassTestApertureGainMapInitFrame) {
        method_getArgumentType(method, 2, argument, sizeof(argument));
        const char *arg = AxsHomeBackdropGlassTestApertureGainMapUnqualify(argument);
        return ret[0] == '@' && arg && strcmp(arg, @encode(CGRect)) == 0;
    }
    if (kind == AxsHomeBackdropGlassTestApertureGainMapLayerClass)
        return strcmp(ret, @encode(Class)) == 0;
    return ret[0] == 'v';
}
static void AxsHomeBackdropGlassTestApertureHideTransitionShadow(id owner) {
    if (!owner) return;
    Ivar ivar = class_getInstanceVariable([owner class], "_contentsTransitionShadowView");
    if (!ivar) return;
    id value = object_getIvar(owner, ivar);
    if ([value isKindOfClass:UIView.class] && ![(UIView *)value isHidden])
        [(UIView *)value setHidden:YES];
}
static IMP AxsHomeBackdropGlassTestApertureGainMapReplacement(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot) {
    if (!slot) return NULL;
    if (slot->kind == AxsHomeBackdropGlassTestApertureGainMapInitFrame)
        return (IMP)AxsHomeBackdropGlassTestApertureGainMapInitWithFrame;
    if (slot->kind == AxsHomeBackdropGlassTestApertureGainMapLayout) {
        return imp_implementationWithBlock(^(__unsafe_unretained id object) {
            AxsHomeBackdropGlassTestApertureGainMapVoidIMP original =
                (AxsHomeBackdropGlassTestApertureGainMapVoidIMP)slot->original;
            original(object, slot->selector);
            AxsHomeBackdropGlassTestGainMapRecordFirstHit(slot, object, @"GAINMAP_HIT", @"layout");
            AxsHomeBackdropGlassTestGainMapSnapshot(slot, (UIView *)object,
                @"layout-post-original", AxsHomeBackdropGlassTestApertureGainMapDidAdjust ? @"once-complete" : @"candidate");
            if (!AxsHomeBackdropGlassTestApertureGainMapFeatureActive() ||
                AxsHomeBackdropGlassTestApertureGainMapDidAdjust || ![object isKindOfClass:UIView.class]) return;
            Class parentClass = NSClassFromString(@"_SBSystemApertureGainMapView");
            UIView *view = (UIView *)object;
            if (!parentClass || ![view.superview isMemberOfClass:parentClass]) return;
            CGAffineTransform transform = view.transform;
            transform.d = 0x1.028f5c28f5c29p+0;
            view.transform = transform;
            AxsHomeBackdropGlassTestApertureGainMapDidAdjust = YES;
            AxsHomeBackdropGlassTestGainMapSnapshot(slot, view, @"layout-after-adjust", @"original-policy");
        });
    }
    if (slot->kind == AxsHomeBackdropGlassTestApertureGainMapLayerClass) {
        return imp_implementationWithBlock(^Class(__unsafe_unretained id object) {
            AxsHomeBackdropGlassTestApertureGainMapClassIMP original =
                (AxsHomeBackdropGlassTestApertureGainMapClassIMP)slot->original;
            BOOL active = AxsHomeBackdropGlassTestApertureGainMapFeatureActive();
            Class result = active
                ? AxsHomeBackdropGlassTestApertureFakeGainMapLayer.class
                : original(object, slot->selector);
            NSString *className = result ? NSStringFromClass(result) : @"nil";
            AxsHomeBackdropGlassTestGainMapRecordEvent(
                [NSString stringWithFormat:@"layerClass|%@", className],
                [NSString stringWithFormat:
                    @"[AXS-RH29-DIAG] GAINMAP_LAYERCLASS receiver=%p active=%d returned=%@",
                    (void *)object, (int)active, className]);
            return result;
        });
    }
    return imp_implementationWithBlock(^(__unsafe_unretained id object) {
        AxsHomeBackdropGlassTestApertureGainMapVoidIMP original =
            (AxsHomeBackdropGlassTestApertureGainMapVoidIMP)slot->original;
        original(object, slot->selector);
        if (AxsHomeBackdropGlassTestApertureGainMapFeatureActive()) {
            AxsHomeBackdropGlassTestGainMapRecordFirstHit(slot, object, @"GAINMAP_HIT", @"transition-shadow");
            AxsHomeBackdropGlassTestGainMapTransitionSnapshot(slot, object, @"before-existing-hide");
            AxsHomeBackdropGlassTestApertureHideTransitionShadow(object);
            AxsHomeBackdropGlassTestGainMapTransitionSnapshot(slot, object, @"after-existing-hide");
        }
    });
}
static BOOL AxsHomeBackdropGlassTestApertureGainMapInstallOne(
        AxsHomeBackdropGlassTestApertureGainMapHook *slot) {
    if (!slot || slot->installed) return slot && slot->installed;
    Class cls = objc_getClass(slot->className);
    if (!cls) return NO;
    SEL selector = sel_registerName(slot->selectorName);
    Class owner = slot->classMethod ? object_getClass(cls) : cls;
    Method method = slot->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
    if (!owner || !selector || !AxsHomeBackdropGlassTestApertureGainMapSignature(method, slot->kind)) return NO;
    const char *types = method_getTypeEncoding(method);
    IMP prior = method_getImplementation(method);
    if (!types || !prior) return NO;
    slot->owner = owner;
    slot->selector = selector;
    slot->original = prior;
    IMP replacement = AxsHomeBackdropGlassTestApertureGainMapReplacement(slot);
    if (!replacement) return NO;
    slot->replacement = replacement;
    (void)class_replaceMethod(owner, selector, replacement, types);
    Method installed = slot->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
    if (!installed || method_getImplementation(installed) != replacement) {
        if (slot->kind != AxsHomeBackdropGlassTestApertureGainMapInitFrame)
            imp_removeBlock(replacement);
        slot->replacement = NULL;
        slot->original = NULL;
        return NO;
    }
    slot->installed = YES;
    return YES;
}
void AxsHomeBackdropGlassTestInstallApertureGainMapHooks(void) {
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"] ||
        !AxsHomeBackdropGlassTestApertureGainMapFeatureActive()) return;
    for (NSUInteger index = 0; index < AxsHomeBackdropGlassTestApertureGainMapHookLimit; ++index) {
        AxsHomeBackdropGlassTestApertureGainMapHook *slot = &AxsHomeBackdropGlassTestApertureGainMapHooks[index];
        BOOL installed = AxsHomeBackdropGlassTestApertureGainMapInstallOne(slot);
        AxsHomeBackdropGlassTestGainMapInstallStatus(slot, installed ? 1 : 0,
            installed ? @"installed" : @"class-method-or-signature-unavailable");
    }
}
void AxsHomeBackdropGlassTestInstallApertureGainMapHooksEarly(void) {
    // UIKit asks +layerClass while each view creates its backing layer. Install
    // only this class-method hook synchronously, without reading preferences or
    // touching views, so the first live GainMap does not permanently retain a
    // pre-hook CAGainMapLayer. If the class is not registered yet, the normal
    // main-queue install below retries all hooks after SpringBoard launch.
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
    AxsHomeBackdropGlassTestApertureGainMapHook *slot =
        &AxsHomeBackdropGlassTestApertureGainMapHooks[2];
    BOOL installed = AxsHomeBackdropGlassTestApertureGainMapInstallOne(slot);
    AxsHomeBackdropGlassTestGainMapInstallStatus(slot, installed ? 1 : 0,
        installed ? @"early-constructor-installed" : @"early-class-unavailable-retry-on-main");
    AxsHomeBackdropGlassTestDiagnosticApertureRecord([NSString stringWithFormat:
        @"[AXS-RH29-DIAG] GAINMAP_EARLY_INSTALL phase=constructor layerClassInstalled=%d",
        (int)installed]);
}

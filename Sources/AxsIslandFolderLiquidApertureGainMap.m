#import "AxsIslandFolderLiquidAperture.h"
#import "AxsIslandFolderLiquidPreferences.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <string.h>

@interface AxsIslandFolderLiquidApertureFakeGainMapLayer : CALayer {
    __unsafe_unretained NSString *_renderMode;
}
@property(nonatomic, assign) NSString *renderMode;
@end
@implementation AxsIslandFolderLiquidApertureFakeGainMapLayer
@synthesize renderMode = _renderMode;
@end

typedef NS_ENUM(NSUInteger, AxsIslandFolderLiquidApertureGainMapHookKind) {
    AxsIslandFolderLiquidApertureGainMapInitFrame,
    AxsIslandFolderLiquidApertureGainMapLayout,
    AxsIslandFolderLiquidApertureGainMapLayerClass,
    AxsIslandFolderLiquidApertureGainMapTransition
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsIslandFolderLiquidApertureGainMapHookKind kind;
    BOOL classMethod;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
} AxsIslandFolderLiquidApertureGainMapHook;
#define AXS_GM_HOOK(c,s,k,cm) { c, s, k, cm, Nil, NULL, NULL, NULL, NO }
static AxsIslandFolderLiquidApertureGainMapHook AxsIslandFolderLiquidApertureGainMapHooks[] = {
    AXS_GM_HOOK("_SBGainMapView", "initWithFrame:", AxsIslandFolderLiquidApertureGainMapInitFrame, NO),
    AXS_GM_HOOK("_SBGainMapView", "layoutSubviews", AxsIslandFolderLiquidApertureGainMapLayout, NO),
    AXS_GM_HOOK("_SBGainMapView", "layerClass", AxsIslandFolderLiquidApertureGainMapLayerClass, YES),
    AXS_GM_HOOK("SAUILayoutSpecifyingElementViewController", "_configureTransitionShadowViewIfNecessary", AxsIslandFolderLiquidApertureGainMapTransition, NO),
    AXS_GM_HOOK("SAUILayoutSpecifyingElementViewController", "_layoutTransitionShadowView", AxsIslandFolderLiquidApertureGainMapTransition, NO)
};
#undef AXS_GM_HOOK
static BOOL AxsIslandFolderLiquidApertureGainMapDidAdjust;
static const NSUInteger AxsIslandFolderLiquidApertureGainMapHookLimit =
    sizeof(AxsIslandFolderLiquidApertureGainMapHooks) / sizeof(AxsIslandFolderLiquidApertureGainMapHooks[0]);

typedef id (*AxsIslandFolderLiquidApertureGainMapInitIMP)(__unsafe_unretained id, SEL, CGRect)
    __attribute__((ns_returns_retained));
typedef void (*AxsIslandFolderLiquidApertureGainMapVoidIMP)(id, SEL);
typedef Class (*AxsIslandFolderLiquidApertureGainMapClassIMP)(id, SEL);
static const char *AxsIslandFolderLiquidApertureGainMapUnqualify(const char *type) {
    if (!type) return NULL;
    while (*type && strchr("rnNoORV", *type)) ++type;
    return type;
}
static BOOL AxsIslandFolderLiquidApertureGainMapFeatureActive(void) {
    AxsIslandFolderLiquidSettings settings = AxsIslandFolderLiquidCurrentSettings();
    return settings.enabled && settings.dynamicIslandEnabled;
}
// Initializer method-family return convention is +1; an ordinary ARC block
// returns +0, so this hook must be a retained-return C IMP.
static id AxsIslandFolderLiquidApertureGainMapInitWithFrame(
        __unsafe_unretained id object, SEL selector, CGRect frame)
    __attribute__((ns_returns_retained));
static id AxsIslandFolderLiquidApertureGainMapInitWithFrame(
        __unsafe_unretained id object, SEL selector, CGRect frame) {
    AxsIslandFolderLiquidApertureGainMapHook *slot =
        &AxsIslandFolderLiquidApertureGainMapHooks[0];
    AxsIslandFolderLiquidApertureGainMapInitIMP original =
        (AxsIslandFolderLiquidApertureGainMapInitIMP)slot->original;
    id result = original(object, selector, frame);
    if (result && AxsIslandFolderLiquidApertureGainMapFeatureActive()) {
        [(UIView *)result setBackgroundColor:UIColor.blackColor];
    }
    return result;
}
static BOOL AxsIslandFolderLiquidApertureGainMapSignature(
        Method method, AxsIslandFolderLiquidApertureGainMapHookKind kind) {
    if (!method) return NO;
    unsigned int expected = kind == AxsIslandFolderLiquidApertureGainMapInitFrame ? 3U : 2U;
    if (method_getNumberOfArguments(method) != expected) return NO;
    char result[128] = {0}, selfType[32] = {0}, command[32] = {0}, argument[128] = {0};
    method_getReturnType(method, result, sizeof(result));
    method_getArgumentType(method, 0, selfType, sizeof(selfType));
    method_getArgumentType(method, 1, command, sizeof(command));
    const char *ret = AxsIslandFolderLiquidApertureGainMapUnqualify(result);
    const char *self = AxsIslandFolderLiquidApertureGainMapUnqualify(selfType);
    const char *cmd = AxsIslandFolderLiquidApertureGainMapUnqualify(command);
    if (!ret || !self || !cmd || self[0] != '@' || cmd[0] != ':') return NO;
    if (kind == AxsIslandFolderLiquidApertureGainMapInitFrame) {
        method_getArgumentType(method, 2, argument, sizeof(argument));
        const char *arg = AxsIslandFolderLiquidApertureGainMapUnqualify(argument);
        return ret[0] == '@' && arg && strcmp(arg, @encode(CGRect)) == 0;
    }
    if (kind == AxsIslandFolderLiquidApertureGainMapLayerClass)
        return strcmp(ret, @encode(Class)) == 0;
    return ret[0] == 'v';
}
static void AxsIslandFolderLiquidApertureHideTransitionShadow(id owner) {
    if (!owner) return;
    Ivar ivar = class_getInstanceVariable([owner class], "_contentsTransitionShadowView");
    if (!ivar) return;
    id value = object_getIvar(owner, ivar);
    if ([value isKindOfClass:UIView.class] && ![(UIView *)value isHidden])
        [(UIView *)value setHidden:YES];
}
static IMP AxsIslandFolderLiquidApertureGainMapReplacement(
        AxsIslandFolderLiquidApertureGainMapHook *slot) {
    if (!slot) return NULL;
    if (slot->kind == AxsIslandFolderLiquidApertureGainMapInitFrame)
        return (IMP)AxsIslandFolderLiquidApertureGainMapInitWithFrame;
    if (slot->kind == AxsIslandFolderLiquidApertureGainMapLayout) {
        return imp_implementationWithBlock(^(__unsafe_unretained id object) {
            AxsIslandFolderLiquidApertureGainMapVoidIMP original =
                (AxsIslandFolderLiquidApertureGainMapVoidIMP)slot->original;
            original(object, slot->selector);
            if (!AxsIslandFolderLiquidApertureGainMapFeatureActive() ||
                AxsIslandFolderLiquidApertureGainMapDidAdjust || ![object isKindOfClass:UIView.class]) return;
            Class parentClass = NSClassFromString(@"_SBSystemApertureGainMapView");
            UIView *view = (UIView *)object;
            if (!parentClass || ![view.superview isMemberOfClass:parentClass]) return;
            CGAffineTransform transform = view.transform;
            transform.d = 0x1.028f5c28f5c29p+0;
            view.transform = transform;
            AxsIslandFolderLiquidApertureGainMapDidAdjust = YES;
        });
    }
    if (slot->kind == AxsIslandFolderLiquidApertureGainMapLayerClass) {
        return imp_implementationWithBlock(^Class(__unsafe_unretained id object) {
            AxsIslandFolderLiquidApertureGainMapClassIMP original =
                (AxsIslandFolderLiquidApertureGainMapClassIMP)slot->original;
            BOOL active = AxsIslandFolderLiquidApertureGainMapFeatureActive();
            Class result = active
                ? AxsIslandFolderLiquidApertureFakeGainMapLayer.class
                : original(object, slot->selector);
            return result;
        });
    }
    return imp_implementationWithBlock(^(__unsafe_unretained id object) {
        AxsIslandFolderLiquidApertureGainMapVoidIMP original =
            (AxsIslandFolderLiquidApertureGainMapVoidIMP)slot->original;
        original(object, slot->selector);
        if (AxsIslandFolderLiquidApertureGainMapFeatureActive()) {
            AxsIslandFolderLiquidApertureHideTransitionShadow(object);
        }
    });
}
static BOOL AxsIslandFolderLiquidApertureGainMapInstallOne(
        AxsIslandFolderLiquidApertureGainMapHook *slot) {
    if (!slot || slot->installed) return slot && slot->installed;
    Class cls = objc_getClass(slot->className);
    if (!cls) return NO;
    SEL selector = sel_registerName(slot->selectorName);
    Class owner = slot->classMethod ? object_getClass(cls) : cls;
    Method method = slot->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
    if (!owner || !selector || !AxsIslandFolderLiquidApertureGainMapSignature(method, slot->kind)) return NO;
    const char *types = method_getTypeEncoding(method);
    IMP prior = method_getImplementation(method);
    if (!types || !prior) return NO;
    slot->owner = owner;
    slot->selector = selector;
    slot->original = prior;
    IMP replacement = AxsIslandFolderLiquidApertureGainMapReplacement(slot);
    if (!replacement) return NO;
    slot->replacement = replacement;
    (void)class_replaceMethod(owner, selector, replacement, types);
    Method installed = slot->classMethod ? class_getClassMethod(cls, selector) : class_getInstanceMethod(cls, selector);
    if (!installed || method_getImplementation(installed) != replacement) {
        if (slot->kind != AxsIslandFolderLiquidApertureGainMapInitFrame)
            imp_removeBlock(replacement);
        slot->replacement = NULL;
        slot->original = NULL;
        return NO;
    }
    slot->installed = YES;
    return YES;
}
void AxsIslandFolderLiquidInstallApertureGainMapHooks(void) {
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"] ||
        !AxsIslandFolderLiquidApertureGainMapFeatureActive()) return;
    for (NSUInteger index = 0; index < AxsIslandFolderLiquidApertureGainMapHookLimit; ++index) {
        AxsIslandFolderLiquidApertureGainMapHook *slot = &AxsIslandFolderLiquidApertureGainMapHooks[index];
        (void)AxsIslandFolderLiquidApertureGainMapInstallOne(slot);
    }
}
void AxsIslandFolderLiquidInstallApertureGainMapHooksEarly(void) {
    // UIKit asks +layerClass while each view creates its backing layer. Install
    // only this class-method hook synchronously, without reading preferences or
    // touching views, so the first live GainMap does not permanently retain a
    // pre-hook CAGainMapLayer. If the class is not registered yet, the normal
    // main-queue install below retries all hooks after SpringBoard launch.
    if (![NSProcessInfo.processInfo.processName isEqualToString:@"SpringBoard"]) return;
    AxsIslandFolderLiquidApertureGainMapHook *slot =
        &AxsIslandFolderLiquidApertureGainMapHooks[2];
    (void)AxsIslandFolderLiquidApertureGainMapInstallOne(slot);
}

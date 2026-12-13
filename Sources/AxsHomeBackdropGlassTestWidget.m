#import "AxsHomeBackdropGlassTestWidget.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestNativeView.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <math.h>
#include <string.h>

/* SpringBoard-only subset of Liquidify e430/ee54-fdb8. No WidgetRenderer,
 * UIView/UIWindow, RBShape, snapshot suppression, color-scheme or label hooks.
 * 11130 attaches glass to the controller ROOT; 11734 chooses only its background
 * source for radius/neutralization. It is not a fullscreen Home-screen hook. */
typedef NS_ENUM(NSUInteger, AxsHomeBackdropGlassTestWidgetArgument) {
    AxsHomeBackdropGlassTestWidgetNoArgument,
    AxsHomeBackdropGlassTestWidgetObjectArgument,
    AxsHomeBackdropGlassTestWidgetBoolArgument
};
typedef struct {
    const char *className;
    const char *selectorName;
    AxsHomeBackdropGlassTestWidgetArgument argument;
    Class owner;
    SEL selector;
    IMP original;
    IMP replacement;
    BOOL installed;
} AxsHomeBackdropGlassTestWidgetHook;
#define AXS_WIDGET_HOOK(c,s,a) {c,s,a,Nil,NULL,NULL,NULL,NO}
static AxsHomeBackdropGlassTestWidgetHook AxsHomeBackdropGlassTestWidgetHooks[] = {
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","_updateBackgroundMaterialAndColor",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISAvocadoHostViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","_updateBackgroundMaterialAndColor",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("CHUISWidgetHostViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("SBHWidgetStackViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","setView:",AxsHomeBackdropGlassTestWidgetObjectArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","viewWillAppear:",AxsHomeBackdropGlassTestWidgetBoolArgument),
    AXS_WIDGET_HOOK("WGWidgetListItemViewController","viewDidLayoutSubviews",AxsHomeBackdropGlassTestWidgetNoArgument)
};
#undef AXS_WIDGET_HOOK
static char AxsHomeBackdropGlassTestWidgetStateKey;
static NSHashTable<UIViewController *> *AxsHomeBackdropGlassTestWidgetControllers;
static NSUInteger AxsHomeBackdropGlassTestWidgetInstallEvents;
static BOOL AxsHomeBackdropGlassTestWidgetBusy;
static BOOL AxsHomeBackdropGlassTestWidgetDraining;

@interface AxsHomeBackdropGlassTestWidgetChange : NSObject
@property(nonatomic, weak) id target;
@property(nonatomic, weak) CALayer *pairedLayer;
@property(nonatomic, copy) NSString *key;
@property(nonatomic, strong) id original;
@property(nonatomic, strong) id applied;
@property(nonatomic, strong) id layerOriginal;
@property(nonatomic, strong) id layerApplied;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestWidgetChange
@end
@interface AxsHomeBackdropGlassTestWidgetState : NSObject
@property(nonatomic, weak) UIView *root;
@property(nonatomic, weak) UIView *background;
@property(nonatomic, weak) UIWindow *window;
@property(nonatomic, strong) AxsHomeBackdropGlassTestNativeView *glass;
@property(nonatomic, strong) NSMutableArray<AxsHomeBackdropGlassTestWidgetChange *> *changes;
@property(nonatomic) BOOL queued;
@end

static BOOL AxsHomeBackdropGlassTestWidgetEqual(id a, id b) {
    return a == b || (a && b && [a isEqual:b]);
}
static BOOL AxsHomeBackdropGlassTestWidgetRead(id object, NSString *key, id *value) {
    @try { *value = [object valueForKey:key]; return object != nil; }
    @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestWidgetWrite(id object, NSString *key, id value) {
    @try { [object setValue:value forKey:key]; return object != nil; }
    @catch (__unused NSException *exception) { return NO; }
}
static BOOL AxsHomeBackdropGlassTestWidgetOwn(id object) {
    return object && [NSStringFromClass(object_getClass(object)) hasPrefix:@"AxsHomeBackdropGlassTest"];
}
static BOOL AxsHomeBackdropGlassTestWidgetIsKind(id object, NSString *name) {
    Class cls = NSClassFromString(name);
    return object && cls && [object isKindOfClass:cls];
}
static BOOL AxsHomeBackdropGlassTestWidgetLive(UIView *root, id object) {
    if (!root || !object) return NO;
    if ([object isKindOfClass:UIView.class])
        return object == root || [(UIView *)object isDescendantOfView:root];
    if ([object isKindOfClass:CALayer.class]) {
        for (CALayer *p = object; p; p = p.superlayer) if (p == root.layer) return YES;
    }
    return NO;
}

/* Record before each setter. UIKit backgroundColor also writes the backing layer:
 * the paired record preserves both baselines and restores the layer LAST. */
static BOOL AxsHomeBackdropGlassTestWidgetSet(AxsHomeBackdropGlassTestWidgetState *state,
        id target, NSString *key, id value, BOOL pairColor) {
    if (!AxsHomeBackdropGlassTestWidgetLive(state.root, target)) return NO;
    AxsHomeBackdropGlassTestWidgetChange *change = nil;
    for (AxsHomeBackdropGlassTestWidgetChange *item in state.changes)
        if (item.target == target && [item.key isEqual:key]) { change = item; break; }
    id current = nil, layerCurrent = nil;
    if (!AxsHomeBackdropGlassTestWidgetRead(target, key, &current)) return NO;
    CALayer *layer = pairColor ? [(UIView *)target layer] : nil;
    if (pairColor && !AxsHomeBackdropGlassTestWidgetRead(layer, @"backgroundColor", &layerCurrent)) return NO;
    if (!change) {
        if (state.changes.count >= 48) return NO;
        change = [AxsHomeBackdropGlassTestWidgetChange new];
        change.target = target; change.key = key; change.original = current;
        change.applied = current; change.pairedLayer = layer;
        change.layerOriginal = layerCurrent; change.layerApplied = layerCurrent;
        [state.changes addObject:change];
    } else {
        if (!AxsHomeBackdropGlassTestWidgetEqual(current, change.applied)) change.original = current;
        if (pairColor && (change.pairedLayer != layer ||
            !AxsHomeBackdropGlassTestWidgetEqual(layerCurrent, change.layerApplied))) {
            change.pairedLayer = layer; change.layerOriginal = layerCurrent;
        }
    }
    change.applied = value;
    change.installed = YES;
    BOOL wrote = AxsHomeBackdropGlassTestWidgetEqual(current, value) ||
        AxsHomeBackdropGlassTestWidgetWrite(target, key, value);
    if (pairColor && [(UIView *)target layer] == layer) {
        id clear = (__bridge id)UIColor.clearColor.CGColor;
        change.layerApplied = clear;
        wrote = AxsHomeBackdropGlassTestWidgetWrite(layer, @"backgroundColor", clear) && wrote;
    }
    id actual = nil;
    BOOL ok = wrote && AxsHomeBackdropGlassTestWidgetRead(target, key, &actual) &&
        AxsHomeBackdropGlassTestWidgetEqual(actual, value);
    if (pairColor) {
        id layerActual = nil;
        ok = ok && [(UIView *)target layer] == layer &&
            AxsHomeBackdropGlassTestWidgetRead(layer, @"backgroundColor", &layerActual) &&
            AxsHomeBackdropGlassTestWidgetEqual(layerActual, change.layerApplied);
    }
    return ok;
}
static BOOL AxsHomeBackdropGlassTestWidgetRestoreJournal(UIView *root,
        NSMutableArray<AxsHomeBackdropGlassTestWidgetChange *> *changes) {
    for (AxsHomeBackdropGlassTestWidgetChange *item in changes.reverseObjectEnumerator) {
        id target = item.target, current = nil;
        if (!item.installed) continue;
        if (!AxsHomeBackdropGlassTestWidgetLive(root, target)) { item.installed = NO; continue; }
        if (!AxsHomeBackdropGlassTestWidgetRead(target, item.key, &current)) continue;
        BOOL ownsValue = AxsHomeBackdropGlassTestWidgetEqual(current, item.applied);
        if (item.pairedLayer) {
            CALayer *layer = item.pairedLayer;
            if ([(UIView *)target layer] != layer) { item.installed = NO; continue; }
            id layerCurrent = nil;
            if (!AxsHomeBackdropGlassTestWidgetRead(layer, @"backgroundColor", &layerCurrent)) continue;
            BOOL ownsLayer = AxsHomeBackdropGlassTestWidgetEqual(layerCurrent, item.layerApplied);
            id wanted = ownsValue ? item.original : current;
            id wantedLayer = ownsLayer ? item.layerOriginal : layerCurrent;
            if (ownsValue && !AxsHomeBackdropGlassTestWidgetEqual(current, wanted))
                (void)AxsHomeBackdropGlassTestWidgetWrite(target, item.key, wanted);
            if ([(UIView *)target layer] != layer) { item.installed = NO; continue; }
            (void)AxsHomeBackdropGlassTestWidgetWrite(layer, @"backgroundColor", wantedLayer);
            id actual = nil, layerActual = nil;
            if (AxsHomeBackdropGlassTestWidgetRead(target, item.key, &actual) &&
                AxsHomeBackdropGlassTestWidgetRead(layer, @"backgroundColor", &layerActual) &&
                AxsHomeBackdropGlassTestWidgetEqual(actual, wanted) &&
                AxsHomeBackdropGlassTestWidgetEqual(layerActual, wantedLayer)) item.installed = NO;
        } else if (!ownsValue || AxsHomeBackdropGlassTestWidgetEqual(current, item.original)) {
            item.installed = NO; // Another owner changed it; do not overwrite that owner.
        } else {
            (void)AxsHomeBackdropGlassTestWidgetWrite(target, item.key, item.original);
            id actual = nil;
            if (AxsHomeBackdropGlassTestWidgetRead(target, item.key, &actual) &&
                AxsHomeBackdropGlassTestWidgetEqual(actual, item.original)) item.installed = NO;
        }
    }
    for (NSInteger i = (NSInteger)changes.count - 1; i >= 0; --i)
        if (!changes[(NSUInteger)i].installed) [changes removeObjectAtIndex:(NSUInteger)i];
    return changes.count == 0;
}
@implementation AxsHomeBackdropGlassTestWidgetState
- (void)dealloc {
    UIView *root = _root;
    AxsHomeBackdropGlassTestNativeView *glass = _glass;
    NSMutableArray *changes = _changes;
    void (^cleanup)(void) = ^{
        [glass removeFromSuperview];
        (void)AxsHomeBackdropGlassTestWidgetRestoreJournal(root, changes);
    };
    if (NSThread.isMainThread) cleanup(); else dispatch_async(dispatch_get_main_queue(), cleanup);
}
@end
static AxsHomeBackdropGlassTestWidgetState *AxsHomeBackdropGlassTestWidgetGetState(
        UIViewController *controller, BOOL create) {
    AxsHomeBackdropGlassTestWidgetState *state = objc_getAssociatedObject(
        controller, &AxsHomeBackdropGlassTestWidgetStateKey);
    if (!state && create) {
        state = [AxsHomeBackdropGlassTestWidgetState new];
        state.changes = [NSMutableArray array];
        objc_setAssociatedObject(controller, &AxsHomeBackdropGlassTestWidgetStateKey,
                                 state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}
static BOOL AxsHomeBackdropGlassTestWidgetRestore(AxsHomeBackdropGlassTestWidgetState *state) {
    if (!state) return YES;
    [state.glass removeFromSuperview];
    BOOL complete = AxsHomeBackdropGlassTestWidgetRestoreJournal(state.root, state.changes);
    if (complete) { state.glass = nil; state.root = nil; state.background = nil; state.window = nil; }
    return complete;
}

static BOOL AxsHomeBackdropGlassTestWidgetContains(NSString *name, NSArray<NSString *> *parts) {
    for (NSString *part in parts) if ([name rangeOfString:part].location != NSNotFound) return YES;
    return NO;
}
static BOOL AxsHomeBackdropGlassTestWidgetExcluded(UIView *view) {
    NSArray *names = @[@"UIKB",@"UIKeyboard",@"UIInputSet",@"UITextEffects",@"UIRemoteKeyboard",@"UIPeripheralHost"];
    UIWindow *window = view.window;
    if (window && (AxsHomeBackdropGlassTestWidgetContains(NSStringFromClass(object_getClass(window)), names) ||
                   AxsHomeBackdropGlassTestWidgetContains(window.description, names))) return YES;
    UIView *cursor = view;
    for (NSUInteger n = 0; cursor && n < 20; ++n, cursor = cursor.superview)
        if (AxsHomeBackdropGlassTestWidgetContains(NSStringFromClass(object_getClass(cursor)), names)) return YES;
    for (UIView *p = view; p; p = p.superview)
        for (Class cls = object_getClass(p); cls; cls = class_getSuperclass(cls))
            if ([@[@"SBCoverSheetWindow",@"CSCoverSheetView",@"CSCoverSheetViewBase",@"CSQuickActionsView"]
                    containsObject:NSStringFromClass(cls)]) return YES;
    NSHashTable *seen = [NSHashTable weakObjectsHashTable];
    for (UIResponder *p = view; p && ![seen containsObject:p]; p = p.nextResponder) {
        [seen addObject:p];
        for (Class cls = object_getClass(p); cls; cls = class_getSuperclass(cls))
            if ([@[@"SBCoverSheetWindow",@"CSCoverSheetView",@"CSCoverSheetViewBase",@"CSQuickActionsView"]
                    containsObject:NSStringFromClass(cls)]) return YES;
    }
    return NO;
}
static BOOL AxsHomeBackdropGlassTestWidgetCandidate(UIView *view) {
    if (!view || AxsHomeBackdropGlassTestWidgetOwn(view) || AxsHomeBackdropGlassTestWidgetExcluded(view) ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"CCLiquidGlassView") ||
        [view isKindOfClass:UILabel.class] || [view isKindOfClass:UIImageView.class] ||
        [view isKindOfClass:UIControl.class]) return NO;
    return [view isKindOfClass:UIVisualEffectView.class] ||
        AxsHomeBackdropGlassTestWidgetIsKind(view,@"MTMaterialView") ||
        AxsHomeBackdropGlassTestWidgetContains(NSStringFromClass(object_getClass(view)),
            @[@"MaterialView",@"Backdrop",@"Platter",@"BackgroundView"]);
}
static UIView *AxsHomeBackdropGlassTestWidgetDFS(UIView *root, NSUInteger depth) {
    if (!root || !depth || AxsHomeBackdropGlassTestWidgetOwn(root)) return nil;
    for (UIView *child in root.subviews.copy) {
        if (AxsHomeBackdropGlassTestWidgetCandidate(child)) return child;
        UIView *found = AxsHomeBackdropGlassTestWidgetDFS(child, depth - 1);
        if (found) return found;
    }
    return nil;
}
static UIView *AxsHomeBackdropGlassTestWidgetBackground(UIView *root) {
    UIView *first = root.subviews.firstObject;
    if (AxsHomeBackdropGlassTestWidgetOwn(first)) {
        for (UIView *child in root.subviews) if (!AxsHomeBackdropGlassTestWidgetOwn(child)) { first = child; break; }
    }
    if (AxsHomeBackdropGlassTestWidgetCandidate(first)) return first;
    UIView *second = first.subviews.firstObject;
    if (AxsHomeBackdropGlassTestWidgetCandidate(second)) return second;
    return AxsHomeBackdropGlassTestWidgetDFS(root, 5);
}
static void AxsHomeBackdropGlassTestWidgetProcess(UIViewController *controller) {
    AxsHomeBackdropGlassTestWidgetState *state = AxsHomeBackdropGlassTestWidgetGetState(controller, YES);
    AxsHomeBackdropGlassTestSettings settings = AxsHomeBackdropGlassTestCurrentSettings();
    UIView *root = controller.isViewLoaded ? controller.view : nil;
    if (!settings.enabled || !settings.widgetEnabled || !root.window ||
        AxsHomeBackdropGlassTestWidgetExcluded(root)) { (void)AxsHomeBackdropGlassTestWidgetRestore(state); return; }
    CGRect bounds = root.bounds;
    CGFloat w = bounds.size.width, h = bounds.size.height;
    if (!isfinite(w) || !isfinite(h) || !isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        w <= 2.0 || h <= 2.0 || MAX(w,h)/MIN(w,h) >= 5.0) {
        (void)AxsHomeBackdropGlassTestWidgetRestore(state); return;
    }
    UIView *background = AxsHomeBackdropGlassTestWidgetBackground(root);
    if (state.root != root || state.background != background || state.window != root.window)
        if (!AxsHomeBackdropGlassTestWidgetRestore(state)) return;
    state.root = root; state.background = background; state.window = root.window;
    if (!state.glass) state.glass = [AxsHomeBackdropGlassTestNativeView axs_homeBackdropCreateWithFrame:bounds];
    AxsHomeBackdropGlassTestNativeView *glass = state.glass;
    if (!glass) return;
    CGFloat radius = background.layer.cornerRadius;
    if (!isfinite(radius) || radius <= 0.0) radius = root.layer.cornerRadius;
    if (!isfinite(radius) || radius <= 0.0) radius = 22.0;
    radius = MIN(radius, MIN(w,h)*0.5);
    glass.userInteractionEnabled = NO; glass.opaque = NO;
    glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    glass.blurRadiusOverride = @(([NSProcessInfo.processInfo isOperatingSystemAtLeastVersion:
        (NSOperatingSystemVersion){17,0,0}] ? 4.0 : 12.0) * settings.blur);
    glass.refractionStrengthOverride = @(40.0 * settings.dispersion);
    glass.refractionHeightOverride = @(1.0 + 22.0 * settings.refractionThickness);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    BOOL ready = NO;
    @try {
        glass.frame = bounds; glass.bounds = (CGRect){CGPointZero,bounds.size};
        glass.layer.cornerRadius = radius; glass.layer.cornerCurve = kCACornerCurveContinuous;
        glass.layer.maskedCorners = (background ?: root).layer.maskedCorners;
        glass.clipsToBounds = YES;
        [glass axs_homeBackdropUpdateForHost:root style:1];
        ready = [glass axs_homeBackdropNativeReady];
        if (ready) {
            if (glass.superview != root) [root insertSubview:glass atIndex:0];
            [root sendSubviewToBack:glass];
            ready = AxsHomeBackdropGlassTestWidgetSet(state,root,@"opaque",@NO,NO) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root,@"backgroundColor",UIColor.clearColor,YES) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root,@"clipsToBounds",@YES,NO) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root.layer,@"masksToBounds",@YES,NO) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root.layer,@"cornerCurve",kCACornerCurveContinuous,NO) &&
                AxsHomeBackdropGlassTestWidgetSet(state,root.layer,@"cornerRadius",@(radius),NO);
            /* Only the exact selected background's own effect; never hide its
             * alpha/opacity or traverse foreground descendants. */
            if (ready && [background isKindOfClass:UIVisualEffectView.class])
                ready = AxsHomeBackdropGlassTestWidgetSet(state,background,@"effect",nil,NO);
            ready = ready && root == (controller.isViewLoaded ? controller.view : nil) &&
                root.window == state.window && glass.superview == root && [glass axs_homeBackdropNativeReady];
        }
    } @catch (__unused NSException *exception) { ready = NO; }
    @finally { [CATransaction commit]; }
    if (!ready) (void)AxsHomeBackdropGlassTestWidgetRestore(state);
}
static void AxsHomeBackdropGlassTestWidgetAfter(UIViewController *controller) {
    if (!NSThread.isMainThread) {
        __weak UIViewController *weakController = controller;
        dispatch_async(dispatch_get_main_queue(), ^{ if (weakController) AxsHomeBackdropGlassTestWidgetAfter(weakController); });
        return;
    }
    if (AxsHomeBackdropGlassTestWidgetBusy || ![controller isKindOfClass:UIViewController.class]) return;
    if (!AxsHomeBackdropGlassTestWidgetControllers) AxsHomeBackdropGlassTestWidgetControllers = [NSHashTable weakObjectsHashTable];
    [AxsHomeBackdropGlassTestWidgetControllers addObject:controller];
    AxsHomeBackdropGlassTestWidgetBusy = YES;
    @try { AxsHomeBackdropGlassTestWidgetProcess(controller); }
    @catch (__unused NSException *exception) { (void)AxsHomeBackdropGlassTestWidgetRestore(AxsHomeBackdropGlassTestWidgetGetState(controller,NO)); }
    @finally { AxsHomeBackdropGlassTestWidgetBusy = NO; }
    AxsHomeBackdropGlassTestWidgetState *state = AxsHomeBackdropGlassTestWidgetGetState(controller,YES);
    if (!AxsHomeBackdropGlassTestWidgetDraining && !state.queued) {
        state.queued = YES;
        __weak UIViewController *weakController = controller;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIViewController *strongController = weakController;
            if (!strongController) return;
            AxsHomeBackdropGlassTestWidgetGetState(strongController,NO).queued = NO;
            AxsHomeBackdropGlassTestWidgetDraining = YES;
            @try { AxsHomeBackdropGlassTestWidgetAfter(strongController); }
            @finally { AxsHomeBackdropGlassTestWidgetDraining = NO; }
        });
    }
}

static const char *AxsHomeBackdropGlassTestWidgetUnqualify(const char *type) {
    while (type && *type && strchr("rnNoORV",*type)) ++type;
    return type;
}
static BOOL AxsHomeBackdropGlassTestWidgetSignature(Method method, AxsHomeBackdropGlassTestWidgetArgument kind) {
    if (!method) return NO;
    NSMethodSignature *sig = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
    const char *ret = AxsHomeBackdropGlassTestWidgetUnqualify(sig.methodReturnType);
    if (!ret || strcmp(ret,"v") || sig.numberOfArguments != (kind == AxsHomeBackdropGlassTestWidgetNoArgument ? 2 : 3)) return NO;
    const char *selfType = AxsHomeBackdropGlassTestWidgetUnqualify([sig getArgumentTypeAtIndex:0]);
    const char *cmdType = AxsHomeBackdropGlassTestWidgetUnqualify([sig getArgumentTypeAtIndex:1]);
    if (!selfType || selfType[0] != '@' || !cmdType || cmdType[0] != ':') return NO;
    if (kind == AxsHomeBackdropGlassTestWidgetNoArgument) return YES;
    const char *arg = AxsHomeBackdropGlassTestWidgetUnqualify([sig getArgumentTypeAtIndex:2]);
    return arg && (kind == AxsHomeBackdropGlassTestWidgetObjectArgument ? arg[0] == '@' :
        (!strcmp(arg,"B") || !strcmp(arg,"c") || !strcmp(arg,"C")));
}
static void AxsHomeBackdropGlassTestWidgetInstall(AxsHomeBackdropGlassTestWidgetHook *slot) {
    if (slot->installed) return;
    Class cls = objc_getClass(slot->className);
    BOOL controllerClass = NO;
    for (Class p = cls; p; p = class_getSuperclass(p)) if (p == UIViewController.class) controllerClass = YES;
    if (!controllerClass) return;
    SEL selector = sel_registerName(slot->selectorName);
    Method method = class_getInstanceMethod(cls,selector);
    if (!AxsHomeBackdropGlassTestWidgetSignature(method,slot->argument)) return;
    IMP prior = method_getImplementation(method);
    if (!prior) return;
    slot->owner = cls; slot->selector = selector; slot->original = prior;
    IMP replacement = NULL;
    if (slot->argument == AxsHomeBackdropGlassTestWidgetNoArgument) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained UIViewController *object) {
            ((void(*)(id,SEL))slot->original)(object,slot->selector);
            AxsHomeBackdropGlassTestWidgetAfter(object);
        });
    } else if (slot->argument == AxsHomeBackdropGlassTestWidgetObjectArgument) {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained UIViewController *object,id value) {
            ((void(*)(id,SEL,id))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestWidgetAfter(object);
        });
    } else {
        replacement = imp_implementationWithBlock(^(__unsafe_unretained UIViewController *object,BOOL value) {
            ((void(*)(id,SEL,BOOL))slot->original)(object,slot->selector,value);
            AxsHomeBackdropGlassTestWidgetAfter(object);
        });
    }
    if (!replacement) return;
    slot->replacement = replacement;
    const char *types = method_getTypeEncoding(method);
    if (!class_addMethod(cls,selector,replacement,types)) {
        IMP actual = class_replaceMethod(cls,selector,replacement,types);
        if (actual && actual != replacement) slot->original = actual;
    }
    slot->installed = YES;
}
void AxsHomeBackdropGlassTestInstallWidgetHooks(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsHomeBackdropGlassTestInstallWidgetHooks(); }); return;
    }
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"] ||
        AxsHomeBackdropGlassTestWidgetInstallEvents >= 10) return;
    ++AxsHomeBackdropGlassTestWidgetInstallEvents;
    for (NSUInteger i = 0; i < sizeof(AxsHomeBackdropGlassTestWidgetHooks)/sizeof(AxsHomeBackdropGlassTestWidgetHooks[0]); ++i)
        AxsHomeBackdropGlassTestWidgetInstall(&AxsHomeBackdropGlassTestWidgetHooks[i]);
}
void AxsHomeBackdropGlassTestRefreshWidgets(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ AxsHomeBackdropGlassTestRefreshWidgets(); }); return;
    }
    AxsHomeBackdropGlassTestInstallWidgetHooks();
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.springboard"]) return;
    for (UIViewController *controller in AxsHomeBackdropGlassTestWidgetControllers.allObjects)
        AxsHomeBackdropGlassTestWidgetAfter(controller);
}

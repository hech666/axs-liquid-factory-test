#import "AxsHomeBackdropGlassTestKeyboardInternal.h"
#include <math.h>

// Scoped keyboard-only port: 0x63f8/64a8/6ec8/8b48 plus reversible lifecycle.
// Rendering is the independent Keyboard-image class, never Native/Dock facade.
@interface AxsHomeBackdropGlassTestKeyboardLayerRecord : NSObject
@property(nonatomic,weak) CALayer *layer;
@property(nonatomic,strong) NSArray *filters;
@property(nonatomic) BOOL hidden;
@property(nonatomic) BOOL installed;
@end
@implementation AxsHomeBackdropGlassTestKeyboardLayerRecord
@end
@interface AxsHomeBackdropGlassTestKeyboardState : NSObject
@property(nonatomic) AxsHomeBackdropGlassTestKeyboardRole role;
@property(nonatomic) BOOL shapeOwned;
@property(nonatomic) CGFloat radius;
@property(nonatomic,copy) NSString *curve;
@property(nonatomic) BOOL masks;
@property(nonatomic) BOOL clips;
@property(nonatomic) CGFloat appliedRadius;
@property(nonatomic) BOOL appliedMasks;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestKeyboardLayerRecord *> *layers;
@end
@implementation AxsHomeBackdropGlassTestKeyboardState
- (instancetype)init { if ((self=[super init])) _layers=[NSMutableArray array]; return self; }
@end
static char AxsHomeBackdropGlassTestKeyboardStateKey;
const void *AxsHomeBackdropGlassTestKeyboard_Key_786b8=&AxsHomeBackdropGlassTestKeyboard_Key_786b8;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestKeyboardHosts;
static BOOL AxsHomeBackdropGlassTestKeyboardBusy;

BOOL AxsHomeBackdropGlassTestKeyboardActive(void) {
    return AxsHomeBackdropGlassTestAdditionsFeatureEnabled(@"LiquidifyKeyboardEnabled");
}
static BOOL AxsHomeBackdropGlassTestKeyboardGlassEnabled(void) {
    id value=AxsHomeBackdropGlassTestAdditionsPreference(@"LiquidifyKeyboardLiquidGlassEnabled");
    return [value respondsToSelector:@selector(boolValue)] ? [value boolValue] : YES;
}
static CGFloat AxsHomeBackdropGlassTestKeyboardRadius(void) {
    id value=AxsHomeBackdropGlassTestAdditionsPreference(@"LiquidifyKeyboardCornerRadius");
    double radius=[value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 30.0;
    if (!isfinite(radius)) radius=30.0;
    return fmin(100.0,fmax(0.0,radius));
}
static AxsHomeBackdropGlassTestKeyboardState *AxsHomeBackdropGlassTestKeyboardStateFor(UIView *view) {
    return objc_getAssociatedObject(view,&AxsHomeBackdropGlassTestKeyboardStateKey);
}
static void AxsHomeBackdropGlassTestKeyboardRemoveGlass(UIView *host) {
    UIView *glass=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestKeyboard_Key_786b8);
    [glass removeFromSuperview];
    objc_setAssociatedObject(host,AxsHomeBackdropGlassTestKeyboard_Key_786b8,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void AxsHomeBackdropGlassTestKeyboardRestoreLayers(AxsHomeBackdropGlassTestKeyboardState *state) {
    for (AxsHomeBackdropGlassTestKeyboardLayerRecord *record in state.layers.copy) {
        CALayer *layer=record.layer;
        if (!layer) { [state.layers removeObject:record]; continue; }
        if (!record.installed) { [state.layers removeObject:record]; continue; }
        BOOL restored=YES;
        if ((!layer.filters || !layer.filters.count) &&
            ![layer.filters isEqual:record.filters]) {
            @try { layer.filters=record.filters; }
            @catch (__unused NSException *exception) { restored=NO; }
        }
        // Keep the original 8b48 catch boundary narrow: hidden setter exceptions propagate.
        if (layer.hidden) layer.hidden=record.hidden;
        if (restored) { record.installed=NO; [state.layers removeObject:record]; }
    }
}
static void AxsHomeBackdropGlassTestKeyboardRestore(UIView *view,AxsHomeBackdropGlassTestKeyboardState *state) {
    AxsHomeBackdropGlassTestKeyboardRemoveGlass(view);
    AxsHomeBackdropGlassTestKeyboardRestoreLayers(state);
    if (state.shapeOwned) {
        CALayer *layer=view.layer;
        if (layer.cornerRadius==state.appliedRadius) layer.cornerRadius=state.radius;
        if ([layer.cornerCurve isEqualToString:kCACornerCurveCircular]) layer.cornerCurve=state.curve;
        if (layer.masksToBounds==state.appliedMasks) layer.masksToBounds=state.masks;
        if (view.clipsToBounds==state.appliedMasks) view.clipsToBounds=state.clips;
        state.shapeOwned=NO;
    }
}
static void AxsHomeBackdropGlassTestKeyboardShape(UIView *view,AxsHomeBackdropGlassTestKeyboardState *state) {
    if (!state.shapeOwned) {
        state.radius=view.layer.cornerRadius; state.curve=view.layer.cornerCurve;
        state.masks=view.layer.masksToBounds; state.clips=view.clipsToBounds;
        state.shapeOwned=YES;
    }
    CGFloat radius=AxsHomeBackdropGlassTestKeyboardRadius();
    state.appliedRadius=radius;
    view.layer.cornerRadius=radius;
    view.layer.cornerCurve=kCACornerCurveCircular;
    state.appliedMasks=(state.role&AxsHomeBackdropGlassTestKeyboardRoleHost) ? radius>0.0 : state.masks;
    if (state.role&AxsHomeBackdropGlassTestKeyboardRoleHost) view.layer.masksToBounds=state.appliedMasks;
}
static BOOL AxsHomeBackdropGlassTestKeyboardReady(AxsHomeBackdropGlassTestKeyboardGlassView *glass) {
    if (!glass || !glass.AxsHomeBackdropGlassTestKeyboard_cachedMeshTransform ||
        !glass.AxsHomeBackdropGlassTestKeyboard_cachedMeshEnabled) return NO;
    CALayer *backdrop=glass.AxsHomeBackdropGlassTestKeyboard_backdropLayer;
    NSArray *filters=backdrop.filters;
    if (!backdrop || !filters.count ||
        backdrop.superlayer!=glass.AxsHomeBackdropGlassTestKeyboard_contentView.layer) return NO;
    @try {
        id applied=[backdrop valueForKey:@"meshTransform"];
        return applied && (applied==glass.AxsHomeBackdropGlassTestKeyboard_cachedMeshTransform ||
                           [applied isEqual:glass.AxsHomeBackdropGlassTestKeyboard_cachedMeshTransform]);
    } @catch (__unused NSException *exception) { return NO; }
}
static void AxsHomeBackdropGlassTestKeyboardSyncBackdrop(UIView *host,AxsHomeBackdropGlassTestKeyboardState *state) {
    CGRect bounds=host.bounds;
    if (!isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        bounds.size.width<2 || bounds.size.height<2) return;
    if (!AxsHomeBackdropGlassTestKeyboardGlassEnabled()) { AxsHomeBackdropGlassTestKeyboardRemoveGlass(host); return; }
    AxsHomeBackdropGlassTestKeyboardGlassView *glass=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestKeyboard_Key_786b8);
    if (![glass isKindOfClass:AxsHomeBackdropGlassTestKeyboardGlassView.class] || glass.superview!=host) {
        AxsHomeBackdropGlassTestKeyboardRemoveGlass(host);
        glass=[[AxsHomeBackdropGlassTestKeyboardGlassView alloc] initWithFrame:bounds];
        if (!glass) return;
        glass.userInteractionEnabled=NO;
        glass.accessibilityIdentifier=@"AxsHomeBackdropGlassTestKeyboard.BackdropGlass";
        glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(host,AxsHomeBackdropGlassTestKeyboard_Key_786b8,glass,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    @try {
        glass.frame=bounds; glass.layer.cornerRadius=AxsHomeBackdropGlassTestKeyboardRadius();
        glass.layer.cornerCurve=kCACornerCurveCircular;
        NSUInteger index=0u;
        if (glass.superview!=host || [host.subviews indexOfObject:glass]!=index)
            [host insertSubview:glass atIndex:index];
        // Original 0x6888..6894: receiver and host are BOTH injected glass, style 1.
        [glass AxsHomeBackdropGlassTestKeyboard_updateForHostView:glass preferredStyle:1];
        if (!AxsHomeBackdropGlassTestKeyboardReady(glass)) AxsHomeBackdropGlassTestKeyboardRemoveGlass(host);
    } @finally { [CATransaction commit]; }
}
static BOOL AxsHomeBackdropGlassTestKeyboardAncestor(UIView *view) {
    Class cls=NSClassFromString(@"UIKBInputBackdropView");
    for (UIView *p=view.superview;p;p=p.superview) if (cls && [p isKindOfClass:cls]) return YES;
    return NO;
}
static BOOL AxsHomeBackdropGlassTestKeyboardReplacementAvailable(UIView *view) {
    for (UIView *p=view.superview;p;p=p.superview) {
        if ([objc_getAssociatedObject(p,AxsHomeBackdropGlassTestKeyboard_Key_786b8) isKindOfClass:AxsHomeBackdropGlassTestKeyboardGlassView.class]) return YES;
    }
    return NO;
}
static void AxsHomeBackdropGlassTestKeyboardSyncStock(UIView *view,AxsHomeBackdropGlassTestKeyboardState *state) {
    if (!AxsHomeBackdropGlassTestKeyboardAncestor(view) || !AxsHomeBackdropGlassTestKeyboardReplacementAvailable(view)) {
        AxsHomeBackdropGlassTestKeyboardRestoreLayers(state); return;
    }
    // Original 8b48 checks immediate child layer class containing Backdrop only.
    for (UIView *child in view.subviews) {
        CALayer *layer=child.layer;
        if ([NSStringFromClass(layer.class) rangeOfString:@"Backdrop"].location==NSNotFound) continue;
        AxsHomeBackdropGlassTestKeyboardLayerRecord *record=nil;
        for (AxsHomeBackdropGlassTestKeyboardLayerRecord *entry in state.layers) if (entry.layer==layer) { record=entry; break; }
        if (!record) {
            record=[AxsHomeBackdropGlassTestKeyboardLayerRecord new]; record.layer=layer;
            record.hidden=layer.hidden; record.filters=layer.filters;
            [state.layers addObject:record];
        }
        record.installed=YES;
        @try { layer.filters=nil; }
        @catch (__unused NSException *exception) { /* Original 8b48 catch covers only this KVC write. */ }
        layer.hidden=YES;
    }
}
static void AxsHomeBackdropGlassTestKeyboardProcess(UIView *view,AxsHomeBackdropGlassTestKeyboardState *state) {
    if (!AxsHomeBackdropGlassTestKeyboardActive() || !view.window) {
        AxsHomeBackdropGlassTestKeyboardRestore(view,state); return;
    }
    if (state.role&(AxsHomeBackdropGlassTestKeyboardRoleBackdrop|AxsHomeBackdropGlassTestKeyboardRoleHost))
        AxsHomeBackdropGlassTestKeyboardShape(view,state);
    if (state.role&AxsHomeBackdropGlassTestKeyboardRoleBackdrop) AxsHomeBackdropGlassTestKeyboardSyncBackdrop(view,state);
    if (state.role&AxsHomeBackdropGlassTestKeyboardRoleStock) AxsHomeBackdropGlassTestKeyboardSyncStock(view,state);
}
void AxsHomeBackdropGlassTestKeyboardObserve(UIView *view,AxsHomeBackdropGlassTestKeyboardRole role) {
    if (!view || !NSThread.isMainThread || AxsHomeBackdropGlassTestKeyboardBusy) return;
    AxsHomeBackdropGlassTestKeyboardState *state=AxsHomeBackdropGlassTestKeyboardStateFor(view);
    if (!state) {
        state=[AxsHomeBackdropGlassTestKeyboardState new];
        objc_setAssociatedObject(view,&AxsHomeBackdropGlassTestKeyboardStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!AxsHomeBackdropGlassTestKeyboardHosts) AxsHomeBackdropGlassTestKeyboardHosts=[NSHashTable weakObjectsHashTable];
        [AxsHomeBackdropGlassTestKeyboardHosts addObject:view];
    }
    state.role|=role;
    AxsHomeBackdropGlassTestKeyboardBusy=YES;
    @try {
        AxsHomeBackdropGlassTestKeyboardProcess(view,state);
        // If readiness failed, reveal stock siblings in the same callback.
        if (role&AxsHomeBackdropGlassTestKeyboardRoleBackdrop)
            for (UIView *known in AxsHomeBackdropGlassTestKeyboardHosts.allObjects) {
                AxsHomeBackdropGlassTestKeyboardState *other=AxsHomeBackdropGlassTestKeyboardStateFor(known);
                if (other.role&AxsHomeBackdropGlassTestKeyboardRoleStock) AxsHomeBackdropGlassTestKeyboardProcess(known,other);
            }
    } @finally { AxsHomeBackdropGlassTestKeyboardBusy=NO; }
}
void AxsHomeBackdropGlassTestKeyboardRefresh(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestKeyboardRefresh(); }); return; }
    if (AxsHomeBackdropGlassTestKeyboardBusy) return;
    AxsHomeBackdropGlassTestKeyboardBusy=YES;
    @try {
        NSArray *hosts=AxsHomeBackdropGlassTestKeyboardHosts.allObjects;
        // Restore/drop existing assets first; changed path/scale/style cannot reuse stale mesh.
        for (UIView *view in hosts) AxsHomeBackdropGlassTestKeyboardRestore(view,AxsHomeBackdropGlassTestKeyboardStateFor(view));
        for (UIView *view in hosts) {
            AxsHomeBackdropGlassTestKeyboardState *state=AxsHomeBackdropGlassTestKeyboardStateFor(view);
            if (!(state.role&AxsHomeBackdropGlassTestKeyboardRoleStock)) AxsHomeBackdropGlassTestKeyboardProcess(view,state);
        }
        for (UIView *view in hosts) {
            AxsHomeBackdropGlassTestKeyboardState *state=AxsHomeBackdropGlassTestKeyboardStateFor(view);
            if (state.role&AxsHomeBackdropGlassTestKeyboardRoleStock) AxsHomeBackdropGlassTestKeyboardProcess(view,state);
        }
    } @finally { AxsHomeBackdropGlassTestKeyboardBusy=NO; }
}

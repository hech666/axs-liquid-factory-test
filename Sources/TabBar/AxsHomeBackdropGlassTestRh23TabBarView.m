#import "AxsHomeBackdropGlassTestRh23TabBarContent.h"
#import "../UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.h"
#import "AxsHomeBackdropGlassTestLiquidifyBaseCanvas.h"
#import "AxsHomeBackdropGlassTestLiquidifyGeometry.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <QuartzCore/QuartzCore.h>
#import <math.h>

// RH23 functional composition. The CA/backdrop/mesh surfaces remain the
// verified fallback. The isolated Liquidify base canvas is attempted only
// after runtime pipeline, selected-page source-layer capture, and frame-gate
// completion succeed; selected-lens and other original passes are not claimed recovered here.
static BOOL AxsHomeBackdropGlassTestRh23TabBarFinite(CGRect r) {
    return isfinite(r.origin.x) && isfinite(r.origin.y) && isfinite(r.size.width) && isfinite(r.size.height) && r.size.width>1 && r.size.height>1;
}
static CGFloat AxsHomeBackdropGlassTestRh23TabBarClamp(CGFloat x, CGFloat a, CGFloat b) { return MAX(a, MIN(b, x)); }

// Liquidify 1.4.0's tab recipes expose these as the fixed reference geometry
// (base-platter-27.1: 274x62; selected-lens-27.1: 110x70).  RH35 still
// renders through its CA/backdrop/mesh adapter, so these are geometry anchors,
// not a claim that the original Metal recipe graph has been recovered.
static NSDictionary<NSString *,NSNumber *> *AxsHomeBackdropGlassTestRh23TabBarRecipeConfiguration(BOOL lens) {
    return lens ?
        @{ @"blurRadius":@0.0, @"refractionStrength":@10.5, @"refractionEdgeDistance":@7.0,
           @"refractionOuterEdgeDistance":@0.0, @"meshCornerResolution":@12.0 } :
        @{ @"blurRadius":@5.0, @"refractionStrength":@31.0, @"refractionEdgeDistance":@15.5,
           @"refractionOuterEdgeDistance":@16.0, @"meshCornerResolution":@12.0 };
}
static void AxsHomeBackdropGlassTestRh23TabBarSpring(CALayer *layer, NSString *key, NSString *path, id from, id to) {
    if (UIAccessibilityIsReduceMotionEnabled()) { [layer removeAnimationForKey:key]; return; }
    CASpringAnimation *spring=[CASpringAnimation animationWithKeyPath:path];
    spring.mass=1; spring.stiffness=360; spring.damping=27; spring.initialVelocity=0;
    spring.fromValue=from; spring.toValue=to; spring.duration=spring.settlingDuration;
    [layer addAnimation:spring forKey:key];
}
@interface AxsHomeBackdropGlassTestRh23TabBarView ()
@property(nonatomic,weak) UITabBarController *owner;
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *baseGlass;
@property(nonatomic,strong) AxsHomeBackdropGlassTestLiquidifyBaseCanvas *liquidifyBaseCanvas;
@property(nonatomic) BOOL liquidifyMetalBaseActive;
@property(nonatomic) BOOL liquidifyMetalPrepared;
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *lensGlass;
@property(nonatomic,strong) UIView *lensMotion;
@property(nonatomic,strong) UIView *lensLift;
@property(nonatomic,copy) NSArray<UIView *> *controls;
@property(nonatomic) CGRect platter;
@property(nonatomic) NSInteger highlight;
@property(nonatomic) NSUInteger lastSelection;
@property(nonatomic) CGFloat anchor;
@property(nonatomic) BOOL dragging;
@property(nonatomic) BOOL hasLocation;
@property(nonatomic) CGPoint location;
@property(nonatomic) CGPoint initial;
@property(nonatomic) CGFloat liftProgress;
@property(nonatomic) NSUInteger liftGeneration;
@property(nonatomic) BOOL prepared;
@property(nonatomic,strong) NSError *failure;
@end
@implementation AxsHomeBackdropGlassTestRh23TabBarView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.opaque=NO; self.backgroundColor=UIColor.clearColor; self.clipsToBounds=NO;
        self.isAccessibilityElement=NO; self.multipleTouchEnabled=NO;
        _controls=@[]; _highlight=NSNotFound; _lastSelection=NSNotFound; _anchor=.5;
        _baseGlass=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:CGRectMake(0,0,32,32)];
        id<MTLDevice> liquidifyDevice=MTLCreateSystemDefaultDevice();
        if (liquidifyDevice) {
            _liquidifyBaseCanvas=[[AxsHomeBackdropGlassTestLiquidifyBaseCanvas alloc] initWithFrame:self.bounds device:liquidifyDevice];
            _liquidifyBaseCanvas.hidden=YES;
            _liquidifyBaseCanvas.paused=YES;
            __weak typeof(self) weakSelf=self;
            _liquidifyBaseCanvas.AxsLiquidifyFrameStateChanged=^(BOOL ready, NSError *error){
                __strong typeof(weakSelf) host=weakSelf;
                if(!host)return;
                BOOL active=ready && !error && host.window!=nil;
                host.liquidifyMetalBaseActive=active;
                [CATransaction begin];[CATransaction setDisableActions:YES];
                host.baseGlass.hidden=active;
                if(error){host.liquidifyBaseCanvas.hidden=YES;host.liquidifyBaseCanvas.paused=YES;}
                [CATransaction commit];
            };
            _liquidifyBaseCanvas.userInteractionEnabled=NO;
            _liquidifyBaseCanvas.opaque=NO;
            [self addSubview:_liquidifyBaseCanvas];
        }
        _lensGlass=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:CGRectMake(0,0,32,32)];
        _lensMotion=[UIView new]; _lensLift=[UIView new];
        _lensMotion.userInteractionEnabled=NO; _lensLift.userInteractionEnabled=NO;
        _lensMotion.accessibilityElementsHidden=YES;
        if (_baseGlass) [self addSubview:_baseGlass];
        [self addSubview:_lensMotion]; [_lensMotion addSubview:_lensLift];
        if (_lensGlass) [_lensLift addSubview:_lensGlass];
        for (UIView *glass in @[_baseGlass ?: [UIView new], _lensGlass ?: [UIView new]]) {
            glass.userInteractionEnabled=NO; glass.isAccessibilityElement=NO; glass.accessibilityElementsHidden=YES;
            glass.backgroundColor=UIColor.clearColor; glass.opaque=NO;
        }
        // Lens and shell intentionally share the current RH15 native renderer and preferences.
    }
    return self;
}
- (void)AxsHomeBackdropGlassTestRh23TabBarSetController:(UITabBarController *)controller {
    if (_owner!=controller) { _owner=controller; _highlight=NSNotFound; _lastSelection=NSNotFound; _hasLocation=NO; _liftProgress=0; _liftGeneration++; }
}
- (void)AxsHomeBackdropGlassTestRh23TabBarSetContentControls:(NSArray<UIView *> *)controls {
    for (UIView *old in _controls) if (![controls containsObject:old]) [old removeFromSuperview];
    _controls=[controls copy];
    for (UIView *control in controls) { if (control.superview!=self) [self addSubview:control]; [self bringSubviewToFront:control]; }
    self.accessibilityElements=controls;
}
- (void)AxsHomeBackdropGlassTestRh23TabBarSetPlatterFrame:(CGRect)frame { _platter=frame; }
- (BOOL)AxsHomeBackdropGlassTestRh23TabBarPrepareMetalBase {
    AxsHomeBackdropGlassTestLiquidifyBaseCanvas *canvas=_liquidifyBaseCanvas;
    if (!canvas || !self.window) {
        _liquidifyMetalBaseActive=NO;_baseGlass.hidden=NO;
        canvas.hidden=YES;canvas.paused=YES;
        return NO;
    }
    CGFloat scale=self.window.screen.scale;
    if (!isfinite(scale) || scale<=0) scale=UIScreen.mainScreen.scale;
    AxsLiquidifyBaseLayout layout;
    AxsLiquidifyLogicalRect platter={_platter.origin.x,_platter.origin.y,_platter.size.width,_platter.size.height};
    if(!AxsLiquidifyOriginalBaseLayout(self.bounds.size.width,self.bounds.size.height,platter,&layout)){
        [canvas AxsLiquidifyInvalidateFrames];
        canvas.paused=YES;canvas.hidden=YES;_baseGlass.hidden=NO;
        _liquidifyMetalBaseActive=NO;return NO;
    }
    canvas.frame=CGRectMake(layout.canvas.x,layout.canvas.y,layout.canvas.width,layout.canvas.height);
    canvas.contentScaleFactor=scale;
    canvas.layer.contentsScale=scale;
    CGRect glassFrame=CGRectMake(layout.glass.x,layout.glass.y,layout.glass.width,layout.glass.height);
    if (!_liquidifyMetalPrepared) {
        NSError *error=nil;
        if (![canvas AxsLiquidifyPrepareWithError:&error]) {
            _liquidifyMetalBaseActive=NO;
            canvas.hidden=YES;
            _baseGlass.hidden=NO;
            return NO;
        }
        _liquidifyMetalPrepared=YES;
    }
    [canvas AxsLiquidifyBindTabBarController:_owner];
    UIView *sourceView=_owner.selectedViewController.view;
    [canvas AxsLiquidifySetCaptureSourceView:sourceView excludingViews:@[self] scale:scale glassFrame:glassFrame];
    if(canvas.AxsLiquidifyRenderError){
        _liquidifyMetalBaseActive=NO;_baseGlass.hidden=NO;
        canvas.hidden=YES;canvas.paused=YES;
        return NO;
    }
    // Draw behind the still-visible CA base; a hidden MTKView cannot bootstrap a frame.
    canvas.hidden=NO;canvas.paused=NO;
    BOOL ready=canvas.AxsLiquidifyFrameReady;
    _liquidifyMetalBaseActive=ready;
    _baseGlass.hidden=ready;
    return ready;
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [_liquidifyBaseCanvas AxsLiquidifyInvalidateFrames];
    if(!self.window){
        _liquidifyBaseCanvas.paused=YES;_liquidifyBaseCanvas.hidden=YES;
        _liquidifyMetalBaseActive=NO;_baseGlass.hidden=NO;
    }
}
- (BOOL)AxsHomeBackdropGlassTestRh23TabBarPrepareGlass:(AxsHomeBackdropGlassTestUIKitNativeView *)glass size:(CGSize)size lens:(BOOL)lens {
    if (!glass || size.width<=1 || size.height<=1 || !isfinite(size.width) || !isfinite(size.height)) return NO;
    NSDictionary *config=AxsHomeBackdropGlassTestRh23TabBarRecipeConfiguration(lens);
    if (![glass.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers isEqualToDictionary:config]) glass.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=config;
    if (![glass.blurRadiusOverride isEqual:config[@"blurRadius"]]) glass.blurRadiusOverride=config[@"blurRadius"];
    if (![glass.refractionStrengthOverride isEqual:config[@"refractionStrength"]]) glass.refractionStrengthOverride=config[@"refractionStrength"];
    if (![glass.refractionHeightOverride isEqual:config[@"refractionEdgeDistance"]]) glass.refractionHeightOverride=config[@"refractionEdgeDistance"];
    glass.overrideUserInterfaceStyle=_owner.tabBar.traitCollection.userInterfaceStyle;
    glass.semanticContentAttribute=_owner.tabBar.semanticContentAttribute;
    CGFloat scale=self.window.screen.scale ?: _owner.tabBar.contentScaleFactor;
    if (!isfinite(scale) || scale<=0) scale=UIScreen.mainScreen.scale;
    glass.contentScaleFactor=scale; glass.layer.contentsScale=scale;
    glass.frame=(CGRect){CGPointZero,size}; glass.bounds=(CGRect){CGPointZero,size};
    glass.layer.cornerRadius=MIN(size.width,size.height)*.5;
    glass.layer.cornerCurve=kCACornerCurveContinuous;
    glass.layer.maskedCorners=kCALayerMinXMinYCorner|kCALayerMaxXMinYCorner|kCALayerMinXMaxYCorner|kCALayerMaxXMaxYCorner;
    glass.AxsHomeBackdropGlassTestUIKitNative_glassShellEnabled=YES;
    glass.AxsHomeBackdropGlassTestUIKitNative_directionalBorderEnabled=YES;
    if (lens) glass.glassFillColorOverride=[UIColor colorWithWhite:1 alpha:self.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark ? .15 : .25];
    [glass axs_homeBackdropUpdateForHost:glass style:lens?0:1];
    return [glass axs_homeBackdropNativeReady];
}
- (void)AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:(BOOL)animated {
    NSInteger index=_highlight;
    if (index==NSNotFound && _owner.selectedIndex<_controls.count) index=(NSInteger)_owner.selectedIndex;
    if (index<0 || (NSUInteger)index>=_controls.count || !AxsHomeBackdropGlassTestRh23TabBarFinite(_platter)) { _prepared=NO; return; }
    CGRect item=_controls[(NSUInteger)index].frame;
    if (!AxsHomeBackdropGlassTestRh23TabBarFinite(item)) { _prepared=NO; return; }
    // The original source lens target is the item frame expanded by 8 pt on
    // each side; the 110x70 recipe is the upper reference, not a full-width
    // lens on every item. Keep the visible lens centered on the item while
    // allowing wide labels to use more of the reference width.
    CGFloat height=MIN(70.0,MAX(54.0,CGRectGetHeight(item)+16.0));
    CGFloat width=MIN(110.0,MAX(70.0,CGRectGetWidth(item)+16.0));
    CGFloat x=(_highlight!=NSNotFound && !_dragging) ? CGRectGetMinX(item)+CGRectGetWidth(item)*AxsHomeBackdropGlassTestRh23TabBarClamp(_anchor,0,1) : CGRectGetMidX(item);
    if (_dragging && _hasLocation) x=_location.x;
    CGFloat boundWidth=CGRectGetWidth(self.bounds);
    CGFloat minCenter=width*.5+2.0;
    CGFloat maxCenter=MAX(minCenter,boundWidth-width*.5-2.0);
    x=AxsHomeBackdropGlassTestRh23TabBarClamp(x,minCenter,maxCenter);
    CGPoint target=CGPointMake(x,CGRectGetMidY(item));
    CALayer *motion=_lensMotion.layer, *lift=_lensLift.layer;
    CALayer *present=motion.presentationLayer;
    CGPoint from=present?present.position:motion.position;
    CALayer *liftPresentation=lift.presentationLayer ?: lift;
    NSNumber *oldScale=[liftPresentation valueForKeyPath:@"transform.scale.x"] ?: @1;
    NSNumber *oldY=[liftPresentation valueForKeyPath:@"transform.translation.y"] ?: @0;
    BOOL active=_highlight!=NSNotFound || _liftProgress>0.001;
    CGFloat progress=AxsHomeBackdropGlassTestRh23TabBarClamp(_liftProgress,0,1);
    if (active && progress<=0) progress=1;
    CGFloat sx=1.0 + progress*(_dragging?0.08:0.04);
    CGFloat y=-8.0*progress;
    BOOL moving=!CGPointEqualToPoint(motion.position,target);
    BOOL lifting=fabs([[lift valueForKeyPath:@"transform.scale.x"] doubleValue]-sx)>.0001 || fabs([[lift valueForKeyPath:@"transform.translation.y"] doubleValue]-y)>.0001;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    motion.bounds=CGRectMake(0,0,width,height); motion.position=target;
    lift.bounds=motion.bounds; lift.position=CGPointMake(width*.5,height*.5);
    [lift setValue:@(sx) forKeyPath:@"transform.scale.x"];
    [lift setValue:@(1.0+0.04*progress) forKeyPath:@"transform.scale.y"];
    [lift setValue:@(y) forKeyPath:@"transform.translation.y"];
    _prepared=[self AxsHomeBackdropGlassTestRh23TabBarPrepareGlass:_lensGlass size:motion.bounds.size lens:YES];
    [CATransaction commit];
    if (moving) {
        if (animated && !_dragging && _lastSelection!=NSNotFound)
            AxsHomeBackdropGlassTestRh23TabBarSpring(motion,@"AxsHomeBackdropGlassTestRh23TabBar.position",@"position",[NSValue valueWithCGPoint:from],[NSValue valueWithCGPoint:target]);
        else [motion removeAnimationForKey:@"AxsHomeBackdropGlassTestRh23TabBar.position"];
    }
    if (lifting) {
        AxsHomeBackdropGlassTestRh23TabBarSpring(lift,@"AxsHomeBackdropGlassTestRh23TabBar.lift",@"transform.translation.y",oldY,@(y));
        AxsHomeBackdropGlassTestRh23TabBarSpring(lift,@"AxsHomeBackdropGlassTestRh23TabBar.scale",@"transform.scale.x",oldScale,@(sx));
    }
}
- (void)AxsHomeBackdropGlassTestRh23TabBarSynchronize {
    if(!NSThread.isMainThread)return;
    _failure=nil;
    @try {
        if (!NSThread.isMainThread || !_owner || !AxsHomeBackdropGlassTestRh23TabBarFinite(_platter)) @throw [NSException exceptionWithName:@"RH23Geometry" reason:@"Invalid owner or finite platter geometry" userInfo:nil];
        BOOL selectionChanged=_lastSelection!=NSNotFound && _lastSelection!=_owner.selectedIndex;
        [CATransaction begin]; [CATransaction setDisableActions:YES];
        BOOL base=[self AxsHomeBackdropGlassTestRh23TabBarPrepareGlass:_baseGlass size:_platter.size lens:NO];
        _baseGlass.frame=_platter;
        [CATransaction commit];
        [self AxsHomeBackdropGlassTestRh23TabBarPrepareMetalBase];
        [self AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:selectionChanged];
        _prepared=_prepared && base;
        _lastSelection=_owner.selectedIndex;
    } @catch (NSException *exception) {
        [_liquidifyBaseCanvas AxsLiquidifyInvalidateFrames];
        _liquidifyBaseCanvas.hidden=YES;_liquidifyBaseCanvas.paused=YES;
        _liquidifyMetalBaseActive=NO;_baseGlass.hidden=NO;
        _prepared=NO; _failure=[NSError errorWithDomain:@"AxsHomeBackdropGlassTestRh23TabBar" code:1 userInfo:@{NSLocalizedDescriptionKey:exception.reason ?: @"Native renderer exception"}];
    }
}
- (NSError *)AxsHomeBackdropGlassTestRh23TabBarRenderError {
    if (_failure) return _failure;
    BOOL ready=NO;
    @try { ready=NSThread.isMainThread && _prepared && _baseGlass.superview==self && _lensGlass.superview==_lensLift && [_baseGlass axs_homeBackdropNativeReady] && [_lensGlass axs_homeBackdropNativeReady]; }
    @catch (__unused NSException *exception) { ready=NO; }
    return ready?nil:[NSError errorWithDomain:@"AxsHomeBackdropGlassTestRh23TabBar" code:2 userInfo:@{NSLocalizedDescriptionKey:@"Both live CA/backdrop/mesh surfaces must pass structural readiness (not pixel proof)."}];
}
- (void)AxsHomeBackdropGlassTestRh23TabBarSetHighlightedIndex:(NSInteger)index anchor:(CGFloat)anchor dragging:(BOOL)dragging animated:(BOOL)animated {
    _highlight=index; _anchor=anchor; _dragging=dragging; _liftProgress=index==NSNotFound?0.0:1.0; _liftGeneration++;
    if (!dragging) _hasLocation=NO;
    [self AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:animated];
}
- (void)AxsHomeBackdropGlassTestRh23TabBarSetTrackingLocation:(CGPoint)location initialLocation:(CGPoint)initial {
    if (!isfinite(location.x) || !isfinite(location.y)) return;
    _hasLocation=YES; _location=location; _initial=initial;
    if (_dragging) [self AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:NO];
}
- (void)AxsHomeBackdropGlassTestRh23TabBarResetHighlightAnimated:(BOOL)animated {
    _highlight=NSNotFound; _dragging=NO; _hasLocation=NO; _anchor=.5;
    NSUInteger generation=++_liftGeneration;
    if (animated && !UIAccessibilityIsReduceMotionEnabled()) {
        _liftProgress=1.0;
        [self AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:YES];
        __weak typeof(self) weakSelf=self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.16*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            __strong typeof(weakSelf) strongSelf=weakSelf;
            if (!strongSelf || strongSelf.liftGeneration!=generation) return;
            strongSelf.liftProgress=0.0;
            [strongSelf AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:YES];
        });
    } else {
        _liftProgress=0.0;
        [self AxsHomeBackdropGlassTestRh23TabBarUpdateIndicatorAnimated:animated];
    }
}
- (UIView *)AxsHomeBackdropGlassTestRh23TabBarControlAtPoint:(CGPoint)point event:(UIEvent *)event {
    if (self.hidden || self.alpha<.01 || !self.userInteractionEnabled) return nil;
    // Enlarged frames fill the platter gaps; disabled controls never steal a touch.
    for (UIView *control in _controls.reverseObjectEnumerator) {
        if (control.hidden || !control.userInteractionEnabled || control.alpha<.01 || ([control isKindOfClass:UIControl.class] && !((UIControl *)control).enabled)) continue;
        if (!CGRectContainsPoint(CGRectInset(control.frame,-4,-5),point)) continue;
        UIView *hit=[control hitTest:[control convertPoint:point fromView:self] withEvent:event];
        return hit ?: control;
    }
    return nil;
}
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event { return [self AxsHomeBackdropGlassTestRh23TabBarControlAtPoint:point event:event]!=nil; }
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event { return [self AxsHomeBackdropGlassTestRh23TabBarControlAtPoint:point event:event]; }
@end

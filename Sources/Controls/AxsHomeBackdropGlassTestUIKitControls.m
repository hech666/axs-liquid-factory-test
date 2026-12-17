#import "AxsHomeBackdropGlassTestUIKitControls.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import "../UIKitNative/AxsHomeBackdropGlassTestUIKitNativeView.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <string.h>

extern void MSHookMessageEx(Class cls, SEL selector, IMP replacement, IMP *original);

static const void *AxsHomeBackdropGlassTestUIKitSwitchOverlayKey=&AxsHomeBackdropGlassTestUIKitSwitchOverlayKey;
static const void *AxsHomeBackdropGlassTestUIKitSliderOverlayKey=&AxsHomeBackdropGlassTestUIKitSliderOverlayKey;
static NSHashTable<UISwitch *> *AxsHomeBackdropGlassTestUIKitSwitchHosts;
static NSHashTable<UISlider *> *AxsHomeBackdropGlassTestUIKitSliderHosts;
static id AxsHomeBackdropGlassTestUIKitControlObserver;
static BOOL AxsHomeBackdropGlassTestUIKitControlsInstalled;

@interface AxsHomeBackdropGlassTestUIKitVisibilityRecord : NSObject
@property(nonatomic,weak) UIView *view;
@property(nonatomic) BOOL originalHidden;
@property(nonatomic) BOOL appliedHidden;
@end
@implementation AxsHomeBackdropGlassTestUIKitVisibilityRecord @end

static AxsHomeBackdropGlassTestUIKitVisibilityRecord *AxsHomeBackdropGlassTestUIKitFindVisibility(NSMutableArray *records,UIView *view) {
    for (AxsHomeBackdropGlassTestUIKitVisibilityRecord *record in records) if (record.view==view) return record;
    return nil;
}
static void AxsHomeBackdropGlassTestUIKitHideView(NSMutableArray *records,UIView *view) {
    if (!view) return;
    AxsHomeBackdropGlassTestUIKitVisibilityRecord *record=AxsHomeBackdropGlassTestUIKitFindVisibility(records,view);
    if (!record) {
        record=[AxsHomeBackdropGlassTestUIKitVisibilityRecord new]; record.view=view;
        record.originalHidden=view.hidden; record.appliedHidden=YES; [records addObject:record];
    } else if (view.hidden!=record.appliedHidden) {
        record.originalHidden=view.hidden; record.appliedHidden=YES;
    }
    if (!view.hidden) view.hidden=YES;
}
static void AxsHomeBackdropGlassTestUIKitRestoreVisibility(NSMutableArray *records) {
    for (AxsHomeBackdropGlassTestUIKitVisibilityRecord *record in records.copy) {
        UIView *view=record.view;
        if (view && view.hidden==record.appliedHidden) view.hidden=record.originalHidden;
    }
    [records removeAllObjects];
}
static BOOL AxsHomeBackdropGlassTestUIKitOwnControlView(UIView *view) {
    return [view isKindOfClass:AxsHomeBackdropGlassTestUIKitNativeView.class] ||
        [NSStringFromClass(object_getClass(view)) hasPrefix:@"AxsHomeBackdropGlassTestUIKitControl"];
}
static BOOL AxsHomeBackdropGlassTestUIKitHookSignature(Method method,NSUInteger args,const char *arg2,const char *arg3) {
    if (!method || method_getNumberOfArguments(method)!=args) return NO;
    char ret[16]={0},a2[32]={0},a3[32]={0};
    method_getReturnType(method,ret,sizeof(ret));
    if (ret[0]!='v') return NO;
    if (args>=3) { method_getArgumentType(method,2,a2,sizeof(a2)); if (arg2 && strcmp(a2,arg2)!=0) return NO; }
    if (args>=4) { method_getArgumentType(method,3,a3,sizeof(a3)); if (arg3 && strcmp(a3,arg3)!=0) return NO; }
    return YES;
}
static BOOL AxsHomeBackdropGlassTestUIKitInstallHook(Class cls,SEL selector,IMP replacement,IMP *original,BOOL *installed,NSUInteger args,const char *arg2,const char *arg3) {
    if (*installed) return YES;
    Method method=cls ? class_getInstanceMethod(cls,selector) : NULL;
    if (!AxsHomeBackdropGlassTestUIKitHookSignature(method,args,arg2,arg3)) return NO;
    IMP before=method_getImplementation(method),saved=NULL;
    if (!before || before==replacement) return NO;
    *original=before;
    MSHookMessageEx(cls,selector,replacement,&saved);
    if (saved && saved!=replacement) *original=saved;
    *installed=saved!=NULL && saved!=replacement;
    return *installed;
}

@interface AxsHomeBackdropGlassTestUIKitControlSlider : UIControl
@property(nonatomic,weak) UISlider *host;
@property(nonatomic,strong) UIView *track;
@property(nonatomic,strong) UIView *fill;
@property(nonatomic,strong) UIView *contractedThumb;
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *glassThumb;
@property(nonatomic,strong) UIImageView *minimumImageView;
@property(nonatomic,strong) UIImageView *maximumImageView;
@property(nonatomic) BOOL dragging;
@property(nonatomic) float lastValue;
@property(nonatomic) double thumbMinimumX;
@property(nonatomic) double thumbMaximumX;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestUIKitVisibilityRecord *> *hiddenViews;
- (BOOL)axs_syncFromHost;
- (void)axs_restore;
@end

@interface AxsHomeBackdropGlassTestUIKitControlSwitch : UIControl
@property(nonatomic,weak) UISwitch *host;
@property(nonatomic,strong) UIView *track;
@property(nonatomic,strong) UIView *contractedThumb;
@property(nonatomic,strong) AxsHomeBackdropGlassTestUIKitNativeView *glassThumb;
@property(nonatomic) BOOL on;
@property(nonatomic) BOOL dragging;
@property(nonatomic) BOOL moved;
@property(nonatomic) double startX;
@property(nonatomic) BOOL startOn;
@property(nonatomic) CGFloat minimumX;
@property(nonatomic) CGFloat maximumX;
@property(nonatomic,strong) NSMutableArray<AxsHomeBackdropGlassTestUIKitVisibilityRecord *> *hiddenViews;
- (BOOL)axs_syncFromHost;
- (void)axs_restore;
@end

@implementation AxsHomeBackdropGlassTestUIKitControlSlider
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor; self.clipsToBounds=NO; self.hiddenViews=[NSMutableArray array];
        _track=[UIView new]; _track.userInteractionEnabled=NO; _track.layer.cornerRadius=3.0; [self addSubview:_track];
        _fill=[UIView new]; _fill.userInteractionEnabled=NO; _fill.layer.cornerRadius=3.0; [self addSubview:_fill];
        _minimumImageView=[UIImageView new]; _minimumImageView.contentMode=UIViewContentModeScaleAspectFit; _minimumImageView.userInteractionEnabled=NO; [self addSubview:_minimumImageView];
        _maximumImageView=[UIImageView new]; _maximumImageView.contentMode=UIViewContentModeScaleAspectFit; _maximumImageView.userInteractionEnabled=NO; [self addSubview:_maximumImageView];
        _contractedThumb=[[UIView alloc] initWithFrame:CGRectMake(0,0,37,24)]; _contractedThumb.userInteractionEnabled=NO;
        _contractedThumb.layer.cornerRadius=12; _contractedThumb.layer.shadowOpacity=0.15f; _contractedThumb.layer.shadowRadius=5; [self addSubview:_contractedThumb];
        _glassThumb=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:CGRectMake(0,0,58,38.333)];
        if (_glassThumb) { _glassThumb.userInteractionEnabled=NO; _glassThumb.layer.cornerRadius=19.1665; _glassThumb.hidden=YES; [self addSubview:_glassThumb]; }
    }
    return self;
}
- (BOOL)axs_syncFromHost {
    UISlider *host=self.host;
    if (!host || !host.window || !self.glassThumb) return NO;
    CGRect b=host.bounds; self.frame=b; self.enabled=host.enabled && host.userInteractionEnabled;
    double min=host.minimumValue,max=host.maximumValue,value=host.value;
    if (!isfinite(min)) min=0; if (!isfinite(max) || max<=min) max=min+1;
    if (!isfinite(value)) value=min; value=fmax(min,fmin(max,value));
    CGFloat width=CGRectGetWidth(b),height=CGRectGetHeight(b);
    CGFloat leading=host.minimumValueImage ? 28.0 : 0.0;
    CGFloat trailing=host.maximumValueImage ? 28.0 : 0.0;
    self.thumbMinimumX=leading+18.5; self.thumbMaximumX=fmax(self.thumbMinimumX,width-trailing-18.5);
    double t=(max>min)?(value-min)/(max-min):0; t=fmax(0.0,fmin(1.0,t));
    CGFloat x=self.thumbMinimumX+(self.thumbMaximumX-self.thumbMinimumX)*t;
    CGFloat trackX=leading,trackWidth=fmax(0.0,width-leading-trailing),trackY=(height-6.0)*0.5;
    self.track.frame=CGRectMake(trackX,trackY,trackWidth,6.0); self.track.layer.cornerRadius=3.0;
    CGFloat fillWidth=fmax(0.0,x-trackX);
    self.fill.frame=CGRectMake(trackX,trackY,MIN(trackWidth,fillWidth),6.0); self.fill.layer.cornerRadius=3.0;
    self.track.backgroundColor=host.maximumTrackTintColor ?: UIColor.quaternaryLabelColor;
    self.fill.backgroundColor=host.minimumTrackTintColor ?: host.tintColor;
    self.contractedThumb.backgroundColor=host.thumbTintColor ?: UIColor.whiteColor;
    self.minimumImageView.image=host.minimumValueImage; self.minimumImageView.hidden=!host.minimumValueImage;
    self.maximumImageView.image=host.maximumValueImage; self.maximumImageView.hidden=!host.maximumValueImage;
    self.minimumImageView.frame=CGRectMake(0,(height-20.0)*0.5,20,20);
    self.maximumImageView.frame=CGRectMake(width-20.0,(height-20.0)*0.5,20,20);
    CGFloat cy=height*0.5;
    self.contractedThumb.center=CGPointMake(x,cy);
    self.glassThumb.frame=CGRectMake(0,0,58,38.333); self.glassThumb.layer.cornerRadius=19.1665;
    self.glassThumb.layer.cornerCurve=kCACornerCurveContinuous;
    self.glassThumb.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=AxsHomeBackdropGlassTestUIKitGlassConfiguration();
    [self.glassThumb axs_homeBackdropUpdateForHost:self.glassThumb style:1];
    BOOL ready=[self.glassThumb axs_homeBackdropNativeReady];
    if (!ready) ready=[self.glassThumb axs_homeBackdropRebuildForHost:self.glassThumb style:1];
    self.glassThumb.center=CGPointMake(x,cy);
    self.glassThumb.hidden=!ready;
    self.contractedThumb.hidden=ready;
    self.accessibilityLabel=host.accessibilityLabel; self.accessibilityValue=host.accessibilityValue;
    return ready;
}
- (void)axs_restore {
    self.dragging=NO; AxsHomeBackdropGlassTestUIKitRestoreVisibility(self.hiddenViews);
    self.hidden=YES; [self removeFromSuperview]; self.host=nil;
}
- (void)layoutSubviews { [super layoutSubviews]; (void)[self axs_syncFromHost]; }
- (CGFloat)axs_valueForX:(CGFloat)x {
    UISlider *host=self.host; if (!host) return 0;
    CGFloat lo=self.thumbMinimumX,hi=self.thumbMaximumX;
    double t=hi>lo ? (x-lo)/(hi-lo) : 0; t=fmax(0.0,fmin(1.0,t));
    return (CGFloat)(host.minimumValue+(host.maximumValue-host.minimumValue)*t);
}
- (void)axs_applyTouch:(UITouch *)touch sendValue:(BOOL)sendValue {
    UISlider *host=self.host; if (!host || !host.enabled) return;
    CGFloat x=[touch locationInView:self].x; float value=(float)[self axs_valueForX:x];
    if (fabsf(host.value-value)>0.000001f) {
        [host setValue:value animated:NO];
        if (sendValue && host.continuous) [host sendActionsForControlEvents:UIControlEventValueChanged];
    }
    (void)[self axs_syncFromHost];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.enabled || !self.host) return NO;
    self.dragging=YES; [self.host sendActionsForControlEvents:UIControlEventTouchDown];
    (void)[self axs_syncFromHost]; return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.dragging || !self.host) return NO;
    CGFloat x=[touch locationInView:self].x;
    [self.host sendActionsForControlEvents:(x>=0 && x<=CGRectGetWidth(self.bounds)) ? UIControlEventTouchDragInside : UIControlEventTouchDragOutside];
    [self axs_applyTouch:touch sendValue:YES]; return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.dragging || !self.host) return;
    UISlider *host=self.host; [self axs_applyTouch:touch sendValue:NO];
    if (!host.continuous) [host sendActionsForControlEvents:UIControlEventValueChanged];
    CGFloat x=[touch locationInView:self].x;
    [host sendActionsForControlEvents:(x>=0 && x<=CGRectGetWidth(self.bounds)) ? UIControlEventTouchUpInside : UIControlEventTouchUpOutside];
    self.dragging=NO; [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{ self.glassThumb.hidden=YES; self.contractedThumb.hidden=NO; } completion:nil];
    (void)[self axs_syncFromHost];
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    if (self.host) [self.host sendActionsForControlEvents:UIControlEventTouchCancel];
    self.dragging=NO; self.glassThumb.hidden=YES; self.contractedThumb.hidden=NO; (void)[self axs_syncFromHost];
}
@end

@implementation AxsHomeBackdropGlassTestUIKitControlSwitch
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor; self.clipsToBounds=NO; self.hiddenViews=[NSMutableArray array];
        _track=[UIView new]; _track.userInteractionEnabled=NO; [self addSubview:_track];
        _contractedThumb=[UIView new]; _contractedThumb.userInteractionEnabled=NO; [self addSubview:_contractedThumb];
        _glassThumb=[AxsHomeBackdropGlassTestUIKitNativeView axs_homeBackdropCreateWithFrame:CGRectMake(0,0,58,38.333)];
        if (_glassThumb) { _glassThumb.userInteractionEnabled=NO; _glassThumb.layer.cornerRadius=19.1665; _glassThumb.hidden=YES; [self addSubview:_glassThumb]; }
    }
    return self;
}
- (BOOL)axs_syncFromHost {
    UISwitch *host=self.host;
    if (!host || !host.window || !self.glassThumb) return NO;
    CGRect b=host.bounds; CGFloat width=MAX(CGRectGetWidth(b),63.0); CGFloat height=MAX(CGRectGetHeight(b),28.0);
    self.bounds=CGRectMake(0,0,width,height); self.center=CGPointMake(CGRectGetMidX(b),CGRectGetMidY(b));
    self.enabled=host.enabled && host.userInteractionEnabled; self.on=host.isOn;
    CGFloat trackX=(width-63.0)*0.5,trackY=(height-28.0)*0.5;
    self.minimumX=trackX+20.5; self.maximumX=trackX+63.0-20.5;
    self.track.frame=CGRectMake(trackX,trackY,63.0,28.0); self.track.layer.cornerRadius=14.0;
    self.track.backgroundColor=host.isOn ? (host.onTintColor ?: UIColor.systemGreenColor) : UIColor.tertiaryLabelColor;
    CGFloat thumbWidth=37.0,thumbHeight=24.0;
    CGFloat x=host.isOn ? self.maximumX : self.minimumX;
    self.contractedThumb.frame=CGRectMake(0,0,thumbWidth,thumbHeight); self.contractedThumb.layer.cornerRadius=12.0;
    self.contractedThumb.center=CGPointMake(x,height*0.5); self.contractedThumb.backgroundColor=host.thumbTintColor ?: UIColor.whiteColor;
    self.glassThumb.frame=CGRectMake(0,0,58.0,38.333); self.glassThumb.layer.cornerRadius=19.1665; self.glassThumb.layer.cornerCurve=kCACornerCurveContinuous;
    self.glassThumb.AxsHomeBackdropGlassTestUIKitNative_configurationNumbers=AxsHomeBackdropGlassTestUIKitGlassConfiguration();
    [self.glassThumb axs_homeBackdropUpdateForHost:self.glassThumb style:1];
    BOOL ready=[self.glassThumb axs_homeBackdropNativeReady];
    if (!ready) ready=[self.glassThumb axs_homeBackdropRebuildForHost:self.glassThumb style:1];
    self.glassThumb.center=CGPointMake(x,height*0.5);
    self.glassThumb.hidden=!ready; self.contractedThumb.hidden=ready;
    self.accessibilityLabel=host.accessibilityLabel; self.accessibilityValue=host.accessibilityValue;
    return ready;
}
- (void)axs_restore {
    self.dragging=NO; AxsHomeBackdropGlassTestUIKitRestoreVisibility(self.hiddenViews);
    self.hidden=YES; [self removeFromSuperview]; self.host=nil;
}
- (void)layoutSubviews { [super layoutSubviews]; (void)[self axs_syncFromHost]; }
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.enabled || !self.host) return NO;
    self.dragging=YES; self.moved=NO; self.startX=[touch locationInView:self].x; self.startOn=self.host.isOn;
    [self.host sendActionsForControlEvents:UIControlEventTouchDown]; (void)[self axs_syncFromHost]; return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.dragging || !self.host) return NO;
    CGFloat x=[touch locationInView:self].x;
    if (fabs(x-self.startX)>4.0) self.moved=YES;
    if (self.moved) {
        BOOL on=x >= (self.minimumX+self.maximumX)*0.5;
        if (on!=self.host.isOn) {
            [self.host setOn:on animated:NO];
            [self.host sendActionsForControlEvents:UIControlEventValueChanged];
        }
        (void)[self axs_syncFromHost];
    }
    [self.host sendActionsForControlEvents:(x>=0 && x<=CGRectGetWidth(self.bounds)) ? UIControlEventTouchDragInside : UIControlEventTouchDragOutside];
    return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.dragging || !self.host) return;
    UISwitch *host=self.host; CGFloat x=[touch locationInView:self].x; BOOL old=host.isOn;
    if (!self.moved) [host setOn:!old animated:YES];
    else [host setOn:(x >= (self.minimumX+self.maximumX)*0.5) animated:YES];
    if (host.isOn!=old) [host sendActionsForControlEvents:UIControlEventValueChanged];
    [host sendActionsForControlEvents:(x>=0 && x<=CGRectGetWidth(self.bounds)) ? UIControlEventTouchUpInside : UIControlEventTouchUpOutside];
    self.dragging=NO; self.moved=NO; (void)[self axs_syncFromHost];
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    if (self.host) [self.host sendActionsForControlEvents:UIControlEventTouchCancel];
    self.dragging=NO; self.moved=NO; (void)[self axs_syncFromHost];
}
@end

static BOOL AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(NSString *key) {
    return AxsHomeBackdropGlassTestUIKitFeatureEnabled(key);
}
static void AxsHomeBackdropGlassTestUIKitHideSliderNative(UISlider *host,AxsHomeBackdropGlassTestUIKitControlSlider *overlay) {
    for (UIView *child in host.subviews.copy) {
        if (child==overlay || AxsHomeBackdropGlassTestUIKitOwnControlView(child)) continue;
        NSString *name=NSStringFromClass(object_getClass(child));
        BOOL known=[name containsString:@"Slider"] || [name containsString:@"Track"] ||
            [name containsString:@"Thumb"] || [name containsString:@"Fluid"] ||
            [name hasPrefix:@"_"] || [child isKindOfClass:UIVisualEffectView.class];
        if (known) AxsHomeBackdropGlassTestUIKitHideView(overlay.hiddenViews,child);
    }
}
static void AxsHomeBackdropGlassTestUIKitHideSwitchNative(UISwitch *host,AxsHomeBackdropGlassTestUIKitControlSwitch *overlay) {
    Ivar ivar=class_getInstanceVariable([host class],"_visualElement");
    id value=ivar && ivar_getTypeEncoding(ivar)[0]=='@' ? object_getIvar(host,ivar) : nil;
    if ([value isKindOfClass:UIView.class] && value!=overlay)
        AxsHomeBackdropGlassTestUIKitHideView(overlay.hiddenViews,(UIView *)value);
    else {
        for (UIView *child in host.subviews.copy) {
            if (child==overlay || AxsHomeBackdropGlassTestUIKitOwnControlView(child)) continue;
            NSString *name=NSStringFromClass(object_getClass(child));
            if ([name containsString:@"Switch"] || [name containsString:@"Visual"] || [name hasPrefix:@"_"])
                AxsHomeBackdropGlassTestUIKitHideView(overlay.hiddenViews,child);
        }
    }
}
static void AxsHomeBackdropGlassTestUIKitRestoreSlider(UISlider *host) {
    AxsHomeBackdropGlassTestUIKitControlSlider *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey);
    if (overlay) { [overlay axs_restore]; objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static void AxsHomeBackdropGlassTestUIKitRestoreSwitch(UISwitch *host) {
    AxsHomeBackdropGlassTestUIKitControlSwitch *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey);
    if (overlay) { [overlay axs_restore]; objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
}
static void AxsHomeBackdropGlassTestUIKitReconcileSlider(UISlider *host) {
    if (!host) return;
    if (!AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(@"sliderEnabled") || !host.window || host.hidden || host.alpha<0.01) { AxsHomeBackdropGlassTestUIKitRestoreSlider(host); return; }
    AxsHomeBackdropGlassTestUIKitControlSlider *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey);
    if (!overlay) { overlay=[[AxsHomeBackdropGlassTestUIKitControlSlider alloc] initWithFrame:host.bounds]; overlay.host=host; objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSliderOverlayKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [AxsHomeBackdropGlassTestUIKitSliderHosts addObject:host]; }
    overlay.host=host;
    if (overlay.superview!=host) [host addSubview:overlay];
    BOOL ready=[overlay axs_syncFromHost];
    if (!ready) { AxsHomeBackdropGlassTestUIKitRestoreSlider(host); return; }
    AxsHomeBackdropGlassTestUIKitHideSliderNative(host,overlay); overlay.hidden=NO; [host bringSubviewToFront:overlay];
}
static void AxsHomeBackdropGlassTestUIKitReconcileSwitch(UISwitch *host) {
    if (!host) return;
    if (!AxsHomeBackdropGlassTestUIKitControlFeatureEnabled(@"switchEnabled") || !host.window || host.hidden || host.alpha<0.01) { AxsHomeBackdropGlassTestUIKitRestoreSwitch(host); return; }
    AxsHomeBackdropGlassTestUIKitControlSwitch *overlay=objc_getAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey);
    if (!overlay) { overlay=[[AxsHomeBackdropGlassTestUIKitControlSwitch alloc] initWithFrame:host.bounds]; overlay.host=host; objc_setAssociatedObject(host,AxsHomeBackdropGlassTestUIKitSwitchOverlayKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [AxsHomeBackdropGlassTestUIKitSwitchHosts addObject:host]; }
    overlay.host=host;
    if (overlay.superview!=host) [host addSubview:overlay];
    BOOL ready=[overlay axs_syncFromHost];
    if (!ready) { AxsHomeBackdropGlassTestUIKitRestoreSwitch(host); return; }
    AxsHomeBackdropGlassTestUIKitHideSwitchNative(host,overlay); overlay.hidden=NO; [host bringSubviewToFront:overlay];
}

static IMP AxsHomeBackdropGlassTestUIKitSliderOrigDidMove;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigLayout;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetValue;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetValueAnimated;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimum;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximum;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetContinuous;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetThumbTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetTint;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigTintChanged;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumImage;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumImage;
static IMP AxsHomeBackdropGlassTestUIKitSliderOrigSetEnabled;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigDidMove;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigLayout;
static IMP AxsHomeBackdropGlassTestUIKitSwitchOrigSetOnAnimated;
static BOOL AxsHomeBackdropGlassTestUIKitSliderDidMoveInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetValueInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetValueAnimatedInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMinimumInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMaximumInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetContinuousInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMinimumTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMaximumTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetThumbTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetTintInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderTintChangedInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMinimumImageInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetMaximumImageInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSliderSetEnabledInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchDidMoveInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimatedInstalled;

static void AxsHomeBackdropGlassTestUIKitSliderDidMove(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSliderOrigDidMove)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderLayout(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSliderOrigLayout)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetValue(id object,SEL selector,float value) {
    ((void(*)(id,SEL,float))AxsHomeBackdropGlassTestUIKitSliderOrigSetValue)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetValueAnimated(id object,SEL selector,float value,BOOL animated) {
    ((void(*)(id,SEL,float,BOOL))AxsHomeBackdropGlassTestUIKitSliderOrigSetValueAnimated)(object,selector,value,animated);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMinimum(id object,SEL selector,float value) {
    ((void(*)(id,SEL,float))AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimum)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMaximum(id object,SEL selector,float value) {
    ((void(*)(id,SEL,float))AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximum)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetContinuous(id object,SEL selector,BOOL value) {
    ((void(*)(id,SEL,BOOL))AxsHomeBackdropGlassTestUIKitSliderOrigSetContinuous)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMinimumTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMaximumTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetThumbTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetThumbTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetTint(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetTint)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderTintChanged(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSliderOrigTintChanged)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMinimumImage(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumImage)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetMaximumImage(id object,SEL selector,id value) {
    ((void(*)(id,SEL,id))AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumImage)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSliderSetEnabled(id object,SEL selector,BOOL value) {
    ((void(*)(id,SEL,BOOL))AxsHomeBackdropGlassTestUIKitSliderOrigSetEnabled)(object,selector,value);
    AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchDidMove(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSwitchOrigDidMove)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchLayout(id object,SEL selector) {
    ((void(*)(id,SEL))AxsHomeBackdropGlassTestUIKitSwitchOrigLayout)(object,selector);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}
static void AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimated(id object,SEL selector,BOOL on,BOOL animated) {
    ((void(*)(id,SEL,BOOL,BOOL))AxsHomeBackdropGlassTestUIKitSwitchOrigSetOnAnimated)(object,selector,on,animated);
    AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)object);
}

static void AxsHomeBackdropGlassTestUIKitScanControls(UIView *root,NSUInteger *budget) {
    if (!root || !*budget) return;
    --*budget;
    if ([root isKindOfClass:UISlider.class]) AxsHomeBackdropGlassTestUIKitReconcileSlider((UISlider *)root);
    else if ([root isKindOfClass:UISwitch.class]) AxsHomeBackdropGlassTestUIKitReconcileSwitch((UISwitch *)root);
    for (UIView *child in root.subviews.copy) { if (!*budget) break; AxsHomeBackdropGlassTestUIKitScanControls(child,budget); }
}
static void AxsHomeBackdropGlassTestUIKitScanWindows(void) {
    NSUInteger budget=3000;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows.copy) {
            AxsHomeBackdropGlassTestUIKitScanControls(window,&budget);
            if (!budget) return;
        }
    }
}
static void AxsHomeBackdropGlassTestUIKitRefreshControls(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestUIKitRefreshControls(); }); return; }
    for (UISlider *host in AxsHomeBackdropGlassTestUIKitSliderHosts.allObjects) AxsHomeBackdropGlassTestUIKitReconcileSlider(host);
    for (UISwitch *host in AxsHomeBackdropGlassTestUIKitSwitchHosts.allObjects) AxsHomeBackdropGlassTestUIKitReconcileSwitch(host);
    AxsHomeBackdropGlassTestUIKitScanWindows();
}
static void AxsHomeBackdropGlassTestUIKitInstallControlHooks(void) {
    if (AxsHomeBackdropGlassTestUIKitControlsInstalled) return;
    Class slider=UISlider.class,sw=UISwitch.class;
    const char *f=@encode(float), *b=@encode(BOOL), *obj="@";
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestUIKitSliderDidMove,&AxsHomeBackdropGlassTestUIKitSliderOrigDidMove,&AxsHomeBackdropGlassTestUIKitSliderDidMoveInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestUIKitSliderLayout,&AxsHomeBackdropGlassTestUIKitSliderOrigLayout,&AxsHomeBackdropGlassTestUIKitSliderLayoutInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setValue:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetValue,&AxsHomeBackdropGlassTestUIKitSliderOrigSetValue,&AxsHomeBackdropGlassTestUIKitSliderSetValueInstalled,3,f,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setValue:animated:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetValueAnimated,&AxsHomeBackdropGlassTestUIKitSliderOrigSetValueAnimated,&AxsHomeBackdropGlassTestUIKitSliderSetValueAnimatedInstalled,4,f,b);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMinimumValue:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMinimum,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimum,&AxsHomeBackdropGlassTestUIKitSliderSetMinimumInstalled,3,f,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMaximumValue:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMaximum,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximum,&AxsHomeBackdropGlassTestUIKitSliderSetMaximumInstalled,3,f,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setContinuous:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetContinuous,&AxsHomeBackdropGlassTestUIKitSliderOrigSetContinuous,&AxsHomeBackdropGlassTestUIKitSliderSetContinuousInstalled,3,b,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMinimumTrackTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMinimumTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumTint,&AxsHomeBackdropGlassTestUIKitSliderSetMinimumTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMaximumTrackTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMaximumTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumTint,&AxsHomeBackdropGlassTestUIKitSliderSetMaximumTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setThumbTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetThumbTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetThumbTint,&AxsHomeBackdropGlassTestUIKitSliderSetThumbTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setTintColor:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetTint,&AxsHomeBackdropGlassTestUIKitSliderOrigSetTint,&AxsHomeBackdropGlassTestUIKitSliderSetTintInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(tintColorDidChange),(IMP)AxsHomeBackdropGlassTestUIKitSliderTintChanged,&AxsHomeBackdropGlassTestUIKitSliderOrigTintChanged,&AxsHomeBackdropGlassTestUIKitSliderTintChangedInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMinimumValueImage:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMinimumImage,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMinimumImage,&AxsHomeBackdropGlassTestUIKitSliderSetMinimumImageInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setMaximumValueImage:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetMaximumImage,&AxsHomeBackdropGlassTestUIKitSliderOrigSetMaximumImage,&AxsHomeBackdropGlassTestUIKitSliderSetMaximumImageInstalled,3,obj,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(slider,@selector(setEnabled:),(IMP)AxsHomeBackdropGlassTestUIKitSliderSetEnabled,&AxsHomeBackdropGlassTestUIKitSliderOrigSetEnabled,&AxsHomeBackdropGlassTestUIKitSliderSetEnabledInstalled,3,b,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestUIKitSwitchDidMove,&AxsHomeBackdropGlassTestUIKitSwitchOrigDidMove,&AxsHomeBackdropGlassTestUIKitSwitchDidMoveInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestUIKitSwitchLayout,&AxsHomeBackdropGlassTestUIKitSwitchOrigLayout,&AxsHomeBackdropGlassTestUIKitSwitchLayoutInstalled,2,NULL,NULL);
    AxsHomeBackdropGlassTestUIKitInstallHook(sw,@selector(setOn:animated:),(IMP)AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimated,&AxsHomeBackdropGlassTestUIKitSwitchOrigSetOnAnimated,&AxsHomeBackdropGlassTestUIKitSwitchSetOnAnimatedInstalled,4,b,b);
    AxsHomeBackdropGlassTestUIKitControlsInstalled=YES;
}
void AxsHomeBackdropGlassTestUIKitControlsInstall(void) {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestUIKitControlsInstall(); }); return; }
    if (!AxsHomeBackdropGlassTestUIKitSwitchHosts) AxsHomeBackdropGlassTestUIKitSwitchHosts=[NSHashTable weakObjectsHashTable];
    if (!AxsHomeBackdropGlassTestUIKitSliderHosts) AxsHomeBackdropGlassTestUIKitSliderHosts=[NSHashTable weakObjectsHashTable];
    AxsHomeBackdropGlassTestUIKitStartPreferences();
    AxsHomeBackdropGlassTestUIKitInstallControlHooks();
    if (!AxsHomeBackdropGlassTestUIKitControlObserver) {
        AxsHomeBackdropGlassTestUIKitControlObserver=[NSNotificationCenter.defaultCenter addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
            AxsHomeBackdropGlassTestUIKitRefreshControls();
        }];
    }
    AxsHomeBackdropGlassTestUIKitRefreshControls();
}

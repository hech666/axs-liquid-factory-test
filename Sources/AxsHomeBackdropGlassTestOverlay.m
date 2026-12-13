#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestConfig.h"
#import "AxsLiquidFactoryGlassView.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <math.h>
#import <TargetConditionals.h>

static char AxsHomeBackdropGlassTestOverlayKey;
static char AxsHomeBackdropGlassTestAttemptedKey;
static char AxsHomeBackdropGlassTestOriginalHiddenKey;
static char AxsHomeBackdropGlassTestOriginalHiddenTargetKey;
static char AxsHomeBackdropGlassTestAppliedRouteKey;
static char AxsHomeBackdropGlassTestReplacementReadyKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestHosts;
/* An associated target must not retain its owning host (the usual target IS host). */
@interface AxsHomeBackdropGlassTestWeakTarget : NSObject
@property(nonatomic, weak) UIView *view;
@end
@implementation AxsHomeBackdropGlassTestWeakTarget
@end
static NSString *AxsHomeBackdropGlassTestClassName(UIView *view) { return view ? NSStringFromClass(object_getClass(view)) : @""; }
static AxsLiquidFactoryConfiguration AxsHomeBackdropGlassTestConfiguration(CGFloat thickness, CGFloat dispersion, CGFloat blur) {
    AxsLiquidFactoryConfiguration c={0};
    CGFloat t=isfinite(thickness)?fmax(0.0,fmin(1.0,thickness)):0.5, d=isfinite(dispersion)?fmax(0.0,fmin(1.0,dispersion)):0.5, b=isfinite(blur)?fmax(0.0,fmin(1.0,blur)):0.5;
    c.uniforms.cornerRoundnessExponent=2.0f; c.uniforms.glassThickness=(float)(2.0+38.0*t); c.uniforms.refractiveIndex=1.5f;
    c.uniforms.dispersionStrength=(float)(30.0*d); c.uniforms.fresnelDistanceRange=70.0f; c.uniforms.glareDistanceRange=30.0f;
    c.uniforms.glareAngleConvergence=0.1f; c.uniforms.glareOppositeSideBias=1.0f; c.uniforms.glareIntensity=0.1f;
    c.uniforms.glareEdgeSharpness=-0.15f; c.uniforms.glareDirectionOffset=-0.7853981853f;
    c.backgroundTextureSizeCoefficient=1.0; c.backgroundTextureScaleCoefficient=0.2; c.backgroundTextureBlurRadius=4.0*b;
    const float tint[4]={1.0f,1.0f,1.0f,0.10f}; memcpy(&c.tintColor,tint,sizeof(tint)); c.hasTintColor=1; c.useDynamicRegularTint=0; return c;
}
typedef NS_ENUM(NSInteger,AxsHomeBackdropGlassTestRoute){ AxsHomeBackdropGlassTestRouteNone=0,AxsHomeBackdropGlassTestRouteDock,AxsHomeBackdropGlassTestRouteQuick,AxsHomeBackdropGlassTestRouteBanner,AxsHomeBackdropGlassTestRouteNotification,AxsHomeBackdropGlassTestRouteSearch };
static UIView *AxsHomeBackdropGlassTestAncestor(UIView *v,NSString *name) { for(UIView*a=v.superview;a;a=a.superview) if([AxsHomeBackdropGlassTestClassName(a) isEqualToString:name]) return a; return nil; }
static BOOL AxsHomeBackdropGlassTestResponderHas(id start,NSString *name) { for(UIResponder*r=start;r;r=r.nextResponder) if([NSStringFromClass(object_getClass(r)) isEqualToString:name]) return YES; return NO; }
static UIView *AxsHomeBackdropGlassTestFindQuickBackdrop(UIView *root,NSUInteger depth) { if(!root||depth>2)return nil; for(UIView*c in root.subviews){NSString*n=AxsHomeBackdropGlassTestClassName(c);if([n hasPrefix:@"AxsLiquidFactory"]||[n hasPrefix:@"AxsHomeBackdropGlassTest"]||[n isEqualToString:@"UIVisualEffectView"])continue;if([n containsString:@"Backdrop"])return c;UIView*m=AxsHomeBackdropGlassTestFindQuickBackdrop(c,depth+1);if(m)return m;}return nil; }
static AxsHomeBackdropGlassTestRoute AxsHomeBackdropGlassTestRouteFor(UIView *v) {
 if(!v||!v.window)return AxsHomeBackdropGlassTestRouteNone;
 NSString *name=AxsHomeBackdropGlassTestClassName(v);
 if([name isEqualToString:@"UIVisualEffectView"]){for(UIView*a=v.superview;a;a=a.superview){NSString*n=AxsHomeBackdropGlassTestClassName(a);if([n isEqualToString:@"UIVisualEffectView"])return AxsHomeBackdropGlassTestRouteNone;if([n isEqualToString:@"CSQuickActionsButton"])return(v.window.safeAreaInsets.bottom>0&&v.bounds.size.width>=4&&v.bounds.size.height>=4)?AxsHomeBackdropGlassTestRouteQuick:AxsHomeBackdropGlassTestRouteNone;}return AxsHomeBackdropGlassTestRouteNone;}
 if(![name isEqualToString:@"MTMaterialView"])return AxsHomeBackdropGlassTestRouteNone;
 if(AxsHomeBackdropGlassTestAncestor(v,@"SBFolderScrollAccessoryView")&&v.bounds.size.width>0&&v.bounds.size.height>0)return AxsHomeBackdropGlassTestRouteSearch;
 BOOL dock=NO,floating=NO,stack=NO,nested=NO,bannerView=NO;UIView*platter=nil;
 for(UIView*a=v.superview;a;a=a.superview){NSString*n=AxsHomeBackdropGlassTestClassName(a);if([n containsString:@"StackViewBackground"])stack=YES;if([n isEqualToString:@"SBSwitcherAppSuggestionBannerView"])return AxsHomeBackdropGlassTestRouteNone;if([n isEqualToString:@"MTMaterialView"]&&!platter)return AxsHomeBackdropGlassTestRouteNone;if([n isEqualToString:@"SBDockView"])dock=YES;if([n isEqualToString:@"SBFloatingDockPlatterView"]){dock=YES;floating=YES;}if([n isEqualToString:@"BNContentViewControllerView"])bannerView=YES;if([n isEqualToString:@"PLPlatterView"]&&!platter)platter=a;}
 if(stack||nested)return AxsHomeBackdropGlassTestRouteNone;
 if(dock&&v.bounds.size.width>=160&&v.bounds.size.height>=40&&(!floating||v.bounds.size.width>=2*v.bounds.size.height))return AxsHomeBackdropGlassTestRouteDock;
 if(platter){BOOL banner=[AxsHomeBackdropGlassTestClassName(v.window)isEqualToString:@"SBBannerWindow"]||bannerView||AxsHomeBackdropGlassTestResponderHas(v,@"BNContentViewController")||AxsHomeBackdropGlassTestResponderHas(v,@"SBNotificationPresentableViewController");return banner?AxsHomeBackdropGlassTestRouteBanner:AxsHomeBackdropGlassTestRouteNotification;}
 return AxsHomeBackdropGlassTestRouteNone;
}
static BOOL AxsHomeBackdropGlassTestRouteEnabled(AxsHomeBackdropGlassTestRoute route,AxsHomeBackdropGlassTestSettings s){if(!s.enabled)return NO;switch(route){case AxsHomeBackdropGlassTestRouteDock:return s.dockEnabled;case AxsHomeBackdropGlassTestRouteQuick:return s.quickActionsEnabled;case AxsHomeBackdropGlassTestRouteBanner:case AxsHomeBackdropGlassTestRouteNotification:return s.bannerEnabled;case AxsHomeBackdropGlassTestRouteSearch:return s.searchPillEnabled;default:return NO;}}
static void AxsHomeBackdropGlassTestRefreshCapture(UIView *host,AxsLiquidFactoryGlassView *glass,AxsHomeBackdropGlassTestRoute route,BOOL force) {
 (void)host;
 glass.autoCapture=YES;
 glass.captureInterval=(route==AxsHomeBackdropGlassTestRouteNotification)?2.0:(route==AxsHomeBackdropGlassTestRouteBanner?0.75:(route==AxsHomeBackdropGlassTestRouteQuick?0.1:0.18));
 /* This only queues work. No CV buffer writes or capture calls outside drawRect. */
 if(force)[glass requestBackgroundCapture];
}
void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *host) {
 if(!host)return;if(!NSThread.isMainThread){__weak UIView*w=host;dispatch_async(dispatch_get_main_queue(),^{if(w)AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(w);});return;}
 AxsLiquidFactoryGlassView*g=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey);if(g){g.renderStateHandler=nil;g.captureExclusionView=nil;AxsLiquidFactorySetPaused(g,YES);AxsLiquidFactoryDetach(g);}
 AxsHomeBackdropGlassTestWeakTarget*box=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey);UIView*t=box.view;NSNumber*h=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey);if(t&&h)t.hidden=h.boolValue;
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAppliedRouteKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestReplacementReadyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void AxsHomeBackdropGlassTestRemoveOverlay(UIView *host){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);}
void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *host){
 if(!host)return;if(!NSThread.isMainThread){__weak UIView*w=host;dispatch_async(dispatch_get_main_queue(),^{if(w)AxsHomeBackdropGlassTestReconcileDockMaterial(w);});return;}
 AxsHomeBackdropGlassTestRoute route=AxsHomeBackdropGlassTestRouteFor(host);AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
 UIView*target=host,*container=nil;CGRect frame=CGRectZero;CGFloat radius=0;NSInteger index=0;AxsLiquidFactoryCaptureMode capture=AxsLiquidFactoryCaptureModeBackdrop;
 if(route==AxsHomeBackdropGlassTestRouteQuick){UIVisualEffectView*fx=(UIVisualEffectView*)host;container=fx.contentView;target=AxsHomeBackdropGlassTestFindQuickBackdrop(fx,0);if(!target){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}frame=container.bounds;radius=MIN(frame.size.width,frame.size.height)*.5;capture=AxsLiquidFactoryCaptureModeClippedBackdrop;index=0;}
 else {container=host.superview;frame=host.frame;radius=MAX(0.0,host.layer.cornerRadius);if(radius<=.5)radius=MAX(0.0,frame.size.height*.5);NSUInteger i=container?[container.subviews indexOfObjectIdenticalTo:host]:NSNotFound;if(i==NSNotFound){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}index=(NSInteger)i+1;}
 if(route==AxsHomeBackdropGlassTestRouteNone||!AxsHomeBackdropGlassTestRouteEnabled(route,settings)||!container){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}
 if(!AxsHomeBackdropGlassTestHosts)AxsHomeBackdropGlassTestHosts=[NSHashTable weakObjectsHashTable];[AxsHomeBackdropGlassTestHosts addObject:host];
 AxsLiquidFactoryGlassView*g=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey);NSNumber*oldRoute=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestAppliedRouteKey);AxsHomeBackdropGlassTestWeakTarget*oldBox=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey);UIView*oldTarget=oldBox.view;
 if(g&&(g.superview!=container||oldRoute.integerValue!=route||oldTarget!=target)){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);g=nil;}
 if(g){CGRect previous=g.frame;AxsLiquidFactoryUpdateGeometry(g,frame,radius);g.layer.cornerCurve=route==AxsHomeBackdropGlassTestRouteQuick?kCACornerCurveContinuous:host.layer.cornerCurve;if(g.paused){g.hidden=NO;AxsLiquidFactorySetPaused(g,NO);AxsHomeBackdropGlassTestRefreshCapture(host,g,route,YES);}else if(!CGRectEqualToRect(previous,frame))AxsHomeBackdropGlassTestRefreshCapture(host,g,route,YES);else AxsHomeBackdropGlassTestRefreshCapture(host,g,route,NO);return;}
 if([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey)boolValue])return;objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 g=AxsLiquidFactoryCreateConfigured(AxsHomeBackdropGlassTestConfiguration(settings.refractionThickness,settings.dispersion,settings.blur));if(!g)return;g.userInteractionEnabled=NO;g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;g.layer.cornerCurve=route==AxsHomeBackdropGlassTestRouteQuick?kCACornerCurveContinuous:host.layer.cornerCurve;g.clipsToBounds=route==AxsHomeBackdropGlassTestRouteQuick;g.layer.masksToBounds=route==AxsHomeBackdropGlassTestRouteQuick;
 g.preferredFramesPerSecond=(route==AxsHomeBackdropGlassTestRouteNotification)?1:((route==AxsHomeBackdropGlassTestRouteBanner)?4:((route==AxsHomeBackdropGlassTestRouteQuick)?10:12));
 if(!AxsLiquidFactorySetCaptureMode(g,capture)||!AxsLiquidFactoryAttach(g,container,frame,radius,index)){AxsLiquidFactoryDetach(g);return;}
 AxsHomeBackdropGlassTestWeakTarget*targetBox=[AxsHomeBackdropGlassTestWeakTarget new];targetBox.view=target;
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey,targetBox,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey,@(target.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAppliedRouteKey,@(route),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey,g,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestReplacementReadyKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 __weak UIView*weakHost=host;__weak AxsLiquidFactoryGlassView*weakGlass=g;
 g.captureExclusionView=target;
 g.renderStateHandler=^(BOOL ready){
   UIView*owner=weakHost;AxsLiquidFactoryGlassView*current=weakGlass;
   if(!owner||!current||objc_getAssociatedObject(owner,&AxsHomeBackdropGlassTestOverlayKey)!=current)return;
   AxsHomeBackdropGlassTestWeakTarget*savedBox=objc_getAssociatedObject(owner,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey);
   UIView*savedTarget=savedBox.view;NSNumber*savedHidden=objc_getAssociatedObject(owner,&AxsHomeBackdropGlassTestOriginalHiddenKey);
   if(ready && owner.window && AxsHomeBackdropGlassTestRouteFor(owner)==route && AxsHomeBackdropGlassTestRouteEnabled(route,AxsHomeBackdropGlassTestCurrentSettings())){
     objc_setAssociatedObject(owner,&AxsHomeBackdropGlassTestReplacementReadyKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
     if(savedTarget)savedTarget.hidden=YES;
   }else{
     /* A failed/late frame never leaves the stock backdrop hidden. Keep the
        bounded frame loop alive so a later valid capture can still replace it. */
     if(savedTarget&&savedHidden)savedTarget.hidden=savedHidden.boolValue;
     objc_setAssociatedObject(owner,&AxsHomeBackdropGlassTestReplacementReadyKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
     current.hidden=NO;
   }
 };
 /* Keep native material until valid capture and GPU completion. Capture only
    temporarily excludes it and always restores it via @finally. */
 AxsHomeBackdropGlassTestRefreshCapture(host,g,route,YES);AxsLiquidFactorySetPaused(g,NO);
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(2.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
   UIView*owner=weakHost;AxsLiquidFactoryGlassView*current=weakGlass;
   if(!owner||!current||objc_getAssociatedObject(owner,&AxsHomeBackdropGlassTestOverlayKey)!=current)return;
   if(![objc_getAssociatedObject(owner,&AxsHomeBackdropGlassTestReplacementReadyKey)boolValue] && current.renderStateHandler)current.renderStateHandler(NO);
 });
}
void AxsHomeBackdropGlassTestRefreshAllHosts(void){if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshAllHosts();});return;}for(UIView*v in AxsHomeBackdropGlassTestHosts.allObjects){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(v);if(v.window)AxsHomeBackdropGlassTestReconcileDockMaterial(v);}}
static void AxsHomeBackdropGlassTestScanNode(UIView*v,NSUInteger*budget){if(!v||!*budget)return;--*budget;if(AxsHomeBackdropGlassTestRouteFor(v)!=AxsHomeBackdropGlassTestRouteNone)AxsHomeBackdropGlassTestReconcileDockMaterial(v);for(UIView*c in v.subviews){if(!*budget)break;AxsHomeBackdropGlassTestScanNode(c,budget);}}
NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class unused){(void)unused;if(!NSThread.isMainThread)return 0;NSUInteger budget=16000;for(UIScene*s in UIApplication.sharedApplication.connectedScenes){if(![s isKindOfClass:UIWindowScene.class])continue;for(UIWindow*w in ((UIWindowScene*)s).windows){AxsHomeBackdropGlassTestScanNode(w,&budget);if(!budget)break;}if(!budget)break;}return 16000-budget;}

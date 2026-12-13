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
static char AxsHomeBackdropGlassTestLastCaptureTimeKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestHosts;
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
static UIView *AxsHomeBackdropGlassTestFindQuickBackdrop(UIView *root,NSUInteger depth) { if(!root||depth>2)return nil; for(UIView*c in root.subviews){NSString*n=AxsHomeBackdropGlassTestClassName(c);if([n containsString:@"Backdrop"]&&![n containsString:@"AxsHomeBackdropGlassTest"])return c;UIView*m=AxsHomeBackdropGlassTestFindQuickBackdrop(c,depth+1);if(m)return m;}return nil; }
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
 if(route==AxsHomeBackdropGlassTestRouteQuick){glass.autoCapture=YES;return;}
 glass.autoCapture=NO;
 NSTimeInterval interval=(route==AxsHomeBackdropGlassTestRouteNotification)?1.0:(route==AxsHomeBackdropGlassTestRouteBanner?0.75:0.18);
 NSDate*last=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestLastCaptureTimeKey);NSTimeInterval now=NSDate.timeIntervalSinceReferenceDate;
 if(!force&&last&&now-last.timeIntervalSinceReferenceDate<interval)return;
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestLastCaptureTimeKey,[NSDate date],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 [glass captureBackground];[glass setNeedsDisplay];
}
void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *host) {
 if(!host)return;if(!NSThread.isMainThread){__weak UIView*w=host;dispatch_async(dispatch_get_main_queue(),^{if(w)AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(w);});return;}
 AxsLiquidFactoryGlassView*g=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey);if(g){AxsLiquidFactorySetPaused(g,YES);AxsLiquidFactoryDetach(g);}
 UIView*t=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey);NSNumber*h=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey);if(t&&h)t.hidden=h.boolValue;
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAppliedRouteKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestLastCaptureTimeKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void AxsHomeBackdropGlassTestRemoveOverlay(UIView *host){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);}
void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *host){
 if(!host)return;if(!NSThread.isMainThread){__weak UIView*w=host;dispatch_async(dispatch_get_main_queue(),^{if(w)AxsHomeBackdropGlassTestReconcileDockMaterial(w);});return;}
 AxsHomeBackdropGlassTestRoute route=AxsHomeBackdropGlassTestRouteFor(host);AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
 UIView*target=host,*container=nil;CGRect frame=CGRectZero;CGFloat radius=0;NSInteger index=0;AxsLiquidFactoryCaptureMode capture=AxsLiquidFactoryCaptureModeBackdrop;
 if(route==AxsHomeBackdropGlassTestRouteQuick){UIVisualEffectView*fx=(UIVisualEffectView*)host;container=fx.contentView;target=AxsHomeBackdropGlassTestFindQuickBackdrop(container,0);if(!target){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}frame=container.bounds;radius=MIN(frame.size.width,frame.size.height)*.5;capture=AxsLiquidFactoryCaptureModeClippedBackdrop;index=0;}
 else {container=host.superview;frame=host.bounds;radius=MAX(0.0,host.layer.cornerRadius);if(radius<=.5)radius=MAX(0.0,frame.size.height*.5);NSUInteger i=container?[container.subviews indexOfObjectIdenticalTo:host]:NSNotFound;if(i==NSNotFound){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}index=(NSInteger)i+1;}
 if(route==AxsHomeBackdropGlassTestRouteNone||!AxsHomeBackdropGlassTestRouteEnabled(route,settings)||!container){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}
 if(!AxsHomeBackdropGlassTestHosts)AxsHomeBackdropGlassTestHosts=[NSHashTable weakObjectsHashTable];[AxsHomeBackdropGlassTestHosts addObject:host];
 AxsLiquidFactoryGlassView*g=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey);NSNumber*oldRoute=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestAppliedRouteKey);UIView*oldTarget=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey);
 if(g&&(g.superview!=container||oldRoute.integerValue!=route||oldTarget!=target)){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);g=nil;}
 if(g){CGRect previous=g.frame;AxsLiquidFactoryUpdateGeometry(g,frame,radius);g.layer.cornerCurve=route==AxsHomeBackdropGlassTestRouteQuick?kCACornerCurveContinuous:host.layer.cornerCurve;if(!CGRectEqualToRect(previous,frame))AxsHomeBackdropGlassTestRefreshCapture(host,g,route,YES);else AxsHomeBackdropGlassTestRefreshCapture(host,g,route,NO);return;}
 if([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey)boolValue])return;objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 g=AxsLiquidFactoryCreateConfigured(AxsHomeBackdropGlassTestConfiguration(settings.refractionThickness,settings.dispersion,settings.blur));if(!g)return;g.userInteractionEnabled=NO;g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;g.layer.cornerCurve=route==AxsHomeBackdropGlassTestRouteQuick?kCACornerCurveContinuous:host.layer.cornerCurve;g.clipsToBounds=route==AxsHomeBackdropGlassTestRouteQuick;g.layer.masksToBounds=route==AxsHomeBackdropGlassTestRouteQuick;
 g.preferredFramesPerSecond=(route==AxsHomeBackdropGlassTestRouteNotification)?2:((route==AxsHomeBackdropGlassTestRouteBanner)?4:((route==AxsHomeBackdropGlassTestRouteQuick)?10:12));
 if(!AxsLiquidFactorySetCaptureMode(g,capture)||!AxsLiquidFactoryAttach(g,container,frame,radius,index)){AxsLiquidFactoryDetach(g);return;}
 objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenTargetKey,target,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey,@(target.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAppliedRouteKey,@(route),OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey,g,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 target.hidden=YES;AxsLiquidFactorySetPaused(g,NO);if(route!=AxsHomeBackdropGlassTestRouteQuick)AxsHomeBackdropGlassTestRefreshCapture(host,g,route,YES);
}
void AxsHomeBackdropGlassTestRefreshAllHosts(void){if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshAllHosts();});return;}for(UIView*v in AxsHomeBackdropGlassTestHosts.allObjects){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(v);if(v.window)AxsHomeBackdropGlassTestReconcileDockMaterial(v);}}
static void AxsHomeBackdropGlassTestScanNode(UIView*v,NSUInteger*budget){if(!v||!*budget)return;--*budget;if(AxsHomeBackdropGlassTestRouteFor(v)!=AxsHomeBackdropGlassTestRouteNone)AxsHomeBackdropGlassTestReconcileDockMaterial(v);for(UIView*c in v.subviews){if(!*budget)break;AxsHomeBackdropGlassTestScanNode(c,budget);}}
NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class unused){(void)unused;if(!NSThread.isMainThread)return 0;NSUInteger budget=16000;for(UIScene*s in UIApplication.sharedApplication.connectedScenes){if(![s isKindOfClass:UIWindowScene.class])continue;for(UIWindow*w in ((UIWindowScene*)s).windows){AxsHomeBackdropGlassTestScanNode(w,&budget);if(!budget)break;}if(!budget)break;}return 16000-budget;}

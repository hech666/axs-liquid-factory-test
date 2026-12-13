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
typedef NS_ENUM(NSInteger,AxsHomeBackdropGlassTestRoute){ AxsHomeBackdropGlassTestRouteNone=0,AxsHomeBackdropGlassTestRouteDock,AxsHomeBackdropGlassTestRouteQuick,AxsHomeBackdropGlassTestRouteBanner,AxsHomeBackdropGlassTestRouteSearch };
static BOOL AxsHomeBackdropGlassTestHasAncestor(UIView *v, NSString *name) { for(UIView *a=v.superview;a;a=a.superview) if([AxsHomeBackdropGlassTestClassName(a) isEqualToString:name]) return YES; return NO; }
static AxsHomeBackdropGlassTestRoute AxsHomeBackdropGlassTestRouteFor(UIView *v) {
    if(!v || !v.window) return AxsHomeBackdropGlassTestRouteNone;
    if([AxsHomeBackdropGlassTestClassName(v) isEqualToString:@"MTMaterialView"]){
        if(AxsHomeBackdropGlassTestHasAncestor(v,@"SBFolderScrollAccessoryView")) return v.bounds.size.width>=100.0 && v.bounds.size.height>=20.0 ? AxsHomeBackdropGlassTestRouteSearch : AxsHomeBackdropGlassTestRouteNone;
        BOOL dock=NO,floating=NO; for(UIView*a=v.superview;a;a=a.superview){NSString*n=AxsHomeBackdropGlassTestClassName(a);if([n containsString:@"StackViewBackground"])return AxsHomeBackdropGlassTestRouteNone;if([n isEqualToString:@"SBDockView"])dock=YES;if([n isEqualToString:@"SBFloatingDockPlatterView"]){dock=YES;floating=YES;}}
        if(dock && v.bounds.size.width>=160.0 && v.bounds.size.height>=40.0 && (!floating || v.bounds.size.width>=2.0*v.bounds.size.height)) return AxsHomeBackdropGlassTestRouteDock;
        for(UIView*a=v.superview;a;a=a.superview){NSString*n=AxsHomeBackdropGlassTestClassName(a);if([n containsString:@"Notification"]||[n containsString:@"Banner"])return AxsHomeBackdropGlassTestRouteBanner;}
    }
    if([AxsHomeBackdropGlassTestClassName(v) isEqualToString:@"UIVisualEffectView"] && AxsHomeBackdropGlassTestHasAncestor(v,@"CSQuickActionsButton")) return AxsHomeBackdropGlassTestRouteQuick;
    return AxsHomeBackdropGlassTestRouteNone;
}
static BOOL AxsHomeBackdropGlassTestRouteEnabled(AxsHomeBackdropGlassTestRoute route,AxsHomeBackdropGlassTestSettings s){if(!s.enabled)return NO;switch(route){case AxsHomeBackdropGlassTestRouteDock:return s.dockEnabled;case AxsHomeBackdropGlassTestRouteQuick:return s.quickActionsEnabled;case AxsHomeBackdropGlassTestRouteBanner:return s.bannerEnabled;case AxsHomeBackdropGlassTestRouteSearch:return s.searchPillEnabled;default:return NO;}}
void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *host) {
    if(!host)return;if(!NSThread.isMainThread){__weak UIView*w=host;dispatch_async(dispatch_get_main_queue(),^{if(w)AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(w);});return;}
    AxsLiquidFactoryGlassView*g=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey);if(g){AxsLiquidFactorySetPaused(g,YES);AxsLiquidFactoryDetach(g);}
    NSNumber*hidden=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey);if(hidden)host.hidden=hidden.boolValue;
    objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void AxsHomeBackdropGlassTestRemoveOverlay(UIView *host){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);}
void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *host){
    if(!host)return;if(!NSThread.isMainThread){__weak UIView*w=host;dispatch_async(dispatch_get_main_queue(),^{if(w)AxsHomeBackdropGlassTestReconcileDockMaterial(w);});return;}
    AxsHomeBackdropGlassTestRoute route=AxsHomeBackdropGlassTestRouteFor(host);UIView*parent=host.superview;
    if(route!=AxsHomeBackdropGlassTestRouteNone){if(!AxsHomeBackdropGlassTestHosts)AxsHomeBackdropGlassTestHosts=[NSHashTable weakObjectsHashTable];[AxsHomeBackdropGlassTestHosts addObject:host];}
    if(!parent || !AxsHomeBackdropGlassTestRouteEnabled(route,AxsHomeBackdropGlassTestCurrentSettings())){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);return;}
    if(!AxsHomeBackdropGlassTestHosts)AxsHomeBackdropGlassTestHosts=[NSHashTable weakObjectsHashTable];[AxsHomeBackdropGlassTestHosts addObject:host];
    AxsLiquidFactoryGlassView*g=objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey);if(g&&g.superview!=parent){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host);g=nil;}
    CGRect frame=host.frame;CGFloat radius=MAX(0.0,host.layer.cornerRadius);if(g){AxsLiquidFactoryUpdateGeometry(g,frame,radius);g.layer.cornerCurve=host.layer.cornerCurve;return;}
    if([objc_getAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey) boolValue])return;objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestAttemptedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    g=AxsLiquidFactoryCreateConfigured(AxsHomeBackdropGlassTestConfiguration(AxsHomeBackdropGlassTestCurrentSettings().refractionThickness,AxsHomeBackdropGlassTestCurrentSettings().dispersion,AxsHomeBackdropGlassTestCurrentSettings().blur));if(!g)return;
    g.userInteractionEnabled=NO;g.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;g.layer.cornerCurve=host.layer.cornerCurve;
    NSUInteger index=[parent.subviews indexOfObjectIdenticalTo:host];if(index==NSNotFound){AxsLiquidFactoryDetach(g);return;}
    if(!AxsLiquidFactorySetCaptureMode(g,AxsLiquidFactoryCaptureModeDefault)||!AxsLiquidFactoryAttach(g,parent,frame,radius,(NSInteger)index+1)){AxsLiquidFactoryDetach(g);return;}
    objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOriginalHiddenKey,@(host.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);objc_setAssociatedObject(host,&AxsHomeBackdropGlassTestOverlayKey,g,OBJC_ASSOCIATION_RETAIN_NONATOMIC);host.hidden=YES;AxsLiquidFactorySetPaused(g,NO);
}
void AxsHomeBackdropGlassTestRefreshAllHosts(void){if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshAllHosts();});return;}for(UIView*v in AxsHomeBackdropGlassTestHosts.allObjects){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(v);if(v.window)AxsHomeBackdropGlassTestReconcileDockMaterial(v);}}
static void AxsHomeBackdropGlassTestScanNode(UIView*v,NSUInteger*budget){if(!v||!*budget)return;--*budget;if(AxsHomeBackdropGlassTestRouteFor(v)!=AxsHomeBackdropGlassTestRouteNone)AxsHomeBackdropGlassTestReconcileDockMaterial(v);for(UIView*c in v.subviews){if(!*budget)break;AxsHomeBackdropGlassTestScanNode(c,budget);}}
NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class unused){(void)unused;if(!NSThread.isMainThread)return 0;NSUInteger budget=16000;for(UIScene*s in UIApplication.sharedApplication.connectedScenes){if(![s isKindOfClass:UIWindowScene.class])continue;for(UIWindow*w in ((UIWindowScene*)s).windows){AxsHomeBackdropGlassTestScanNode(w,&budget);if(!budget)break;}if(!budget)break;}return 16000-budget;}

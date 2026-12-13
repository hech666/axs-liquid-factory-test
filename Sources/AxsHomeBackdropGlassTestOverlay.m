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
static char AxsHomeBackdropGlassTestDockHostKey;
static char AxsHomeBackdropGlassTestMaterialOriginalHiddenKey;
static NSHashTable<UIView *> *AxsHomeBackdropGlassTestHosts;

static AxsLiquidFactoryConfiguration AxsHomeBackdropGlassTestConfiguration(CGFloat thickness, CGFloat dispersion, CGFloat blur) {
    AxsLiquidFactoryConfiguration c = {0};
    CGFloat t = isfinite(thickness) ? fmax(0.0, fmin(1.0, thickness)) : 0.5;
    CGFloat d = isfinite(dispersion) ? fmax(0.0, fmin(1.0, dispersion)) : 0.5;
    CGFloat b = isfinite(blur) ? fmax(0.0, fmin(1.0, blur)) : 0.5;
    c.uniforms.cornerRoundnessExponent = 2.0f;
    c.uniforms.glassThickness = (float)(2.0 + 38.0 * t);
    c.uniforms.refractiveIndex = 1.5f;
    c.uniforms.dispersionStrength = (float)(30.0 * d);
    c.uniforms.fresnelDistanceRange = 70.0f;
    c.uniforms.glareDistanceRange = 30.0f;
    c.uniforms.glareAngleConvergence = 0.1f;
    c.uniforms.glareOppositeSideBias = 1.0f;
    c.uniforms.glareIntensity = 0.1f;
    c.uniforms.glareEdgeSharpness = -0.15f;
    c.uniforms.glareDirectionOffset = -0.7853981853f;
    c.backgroundTextureSizeCoefficient = 1.0;
    c.backgroundTextureScaleCoefficient = 0.2;
    c.backgroundTextureBlurRadius = 4.0 * b;
    /* Avoid the original dynamic regular-light tint (alpha ~0.80), which the
     * shader mixes at 0.8x and visibly washes the wallpaper white. Keep a
     * deliberately subtle neutral tint so refraction/dispersion stay visible. */
    const float neutralTint[4] = {1.0f, 1.0f, 1.0f, 0.10f};
    memcpy(&c.tintColor, neutralTint, sizeof(neutralTint));
    c.hasTintColor = 1;
    c.useDynamicRegularTint = 0;
    return c;
}

static BOOL AxsHomeBackdropGlassTestIsDockMaterial(UIView *material) {
    Class exact=objc_getClass("MTMaterialView");
    if (!exact || object_getClass(material)!=exact || !material.window ||
        material.bounds.size.width<160.0 || material.bounds.size.height<40.0) return NO;
    BOOL floating=NO, dock=NO;
    for (UIView *ancestor=material.superview; ancestor; ancestor=ancestor.superview) {
        NSString *name=NSStringFromClass(object_getClass(ancestor));
        if ([name containsString:@"StackViewBackground"]) return NO;
        if ([name isEqualToString:@"SBDockView"]) dock=YES;
        if ([name isEqualToString:@"SBFloatingDockPlatterView"]) { dock=YES; floating=YES; }
    }
    if (!dock || (floating && material.bounds.size.width<2.0*material.bounds.size.height)) return NO;
    return YES;
}
void AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(UIView *material) {
    if (!material) return;
    if (!NSThread.isMainThread) { __weak UIView *weak=material; dispatch_async(dispatch_get_main_queue(),^{if(weak)AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(weak);}); return; }
    AxsLiquidFactoryGlassView *glass=objc_getAssociatedObject(material,&AxsHomeBackdropGlassTestOverlayKey);
    if (glass) { AxsLiquidFactorySetPaused(glass,YES); AxsLiquidFactoryDetach(glass); }
    NSNumber *wasHidden=objc_getAssociatedObject(material,&AxsHomeBackdropGlassTestMaterialOriginalHiddenKey);
    if (wasHidden) material.hidden=wasHidden.boolValue;
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestMaterialOriginalHiddenKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestOverlayKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestAttemptedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
void AxsHomeBackdropGlassTestRemoveOverlay(UIView *host) { AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(host); }
void AxsHomeBackdropGlassTestReconcileDockMaterial(UIView *material) {
    if (!material) return;
    if (!NSThread.isMainThread) { __weak UIView *weak=material; dispatch_async(dispatch_get_main_queue(),^{if(weak)AxsHomeBackdropGlassTestReconcileDockMaterial(weak);}); return; }
    UIView *parent=material.superview;
    if (!AxsHomeBackdropGlassTestIsDockMaterial(material) || !parent) {
        AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(material);
        return;
    }
    if (!AxsHomeBackdropGlassTestHosts) AxsHomeBackdropGlassTestHosts=[NSHashTable weakObjectsHashTable];
    [AxsHomeBackdropGlassTestHosts addObject:material];
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestDockHostKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(parent,&AxsHomeBackdropGlassTestDockHostKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    
    AxsHomeBackdropGlassTestSettings settings=AxsHomeBackdropGlassTestCurrentSettings();
    if (!settings.enabled || !settings.dockEnabled) {  AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(material); return; }
    AxsLiquidFactoryGlassView *glass=objc_getAssociatedObject(material,&AxsHomeBackdropGlassTestOverlayKey);
    if (glass && glass.superview != parent) { AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(material); glass=nil; }
    CGRect frame=material.frame; CGFloat radius=MAX(0.0,material.layer.cornerRadius);
    if(glass){ AxsLiquidFactoryUpdateGeometry(glass,frame,radius); glass.layer.cornerCurve=material.layer.cornerCurve; return; }
    if([objc_getAssociatedObject(material,&AxsHomeBackdropGlassTestAttemptedKey) boolValue]) return;
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestAttemptedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    glass=AxsLiquidFactoryCreateConfigured(AxsHomeBackdropGlassTestConfiguration(settings.refractionThickness,settings.dispersion,settings.blur));
    if(!glass){return;}
    glass.userInteractionEnabled=NO; glass.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; glass.layer.cornerCurve=material.layer.cornerCurve;
    NSUInteger index=[parent.subviews indexOfObjectIdenticalTo:material]; if(index==NSNotFound){AxsLiquidFactoryDetach(glass);return;}
    if(!AxsLiquidFactorySetCaptureMode(glass,AxsLiquidFactoryCaptureModeDefault)||!AxsLiquidFactoryAttach(glass,parent,frame,radius,(NSInteger)index+1)) {AxsLiquidFactoryDetach(glass);return;}
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestMaterialOriginalHiddenKey,@(material.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(material,&AxsHomeBackdropGlassTestOverlayKey,glass,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    material.hidden=YES;
    
    AxsLiquidFactorySetPaused(glass,NO);
}
void AxsHomeBackdropGlassTestRefreshAllHosts(void) {
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestRefreshAllHosts();});return;}
    for(UIView *material in AxsHomeBackdropGlassTestHosts.allObjects){AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(material);if(material.window)AxsHomeBackdropGlassTestReconcileDockMaterial(material);}
}
static void AxsHomeBackdropGlassTestScanNode(UIView *v,Class dockClass,NSUInteger *count,NSUInteger *budget) {
    if(!v||!*budget)return;--*budget;
    if(object_getClass(v)==objc_getClass("MTMaterialView")){BOOL match=NO;for(UIView *a=v.superview;a;a=a.superview){NSString*n=NSStringFromClass(object_getClass(a));if([n containsString:@"StackViewBackground"])break;if(object_getClass(a)==dockClass||[n isEqualToString:@"SBDockView"]||[n isEqualToString:@"SBFloatingDockPlatterView"]){match=AxsHomeBackdropGlassTestIsDockMaterial(v);break;}}if(match){++*count;AxsHomeBackdropGlassTestReconcileDockMaterial(v);}}
    for(UIView*c in v.subviews){if(!*budget)break;AxsHomeBackdropGlassTestScanNode(c,dockClass,count,budget);}
}
NSUInteger AxsHomeBackdropGlassTestScanDockMaterials(Class dockClass) {
    if(!NSThread.isMainThread)return 0;NSUInteger n=0,budget=16000;
    for(UIScene*scene in UIApplication.sharedApplication.connectedScenes){if(![scene isKindOfClass:UIWindowScene.class])continue;for(UIWindow*w in ((UIWindowScene*)scene).windows){AxsHomeBackdropGlassTestScanNode(w,dockClass,&n,&budget);if(!budget)break;}if(!budget)break;}
    return n;
}

#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

static IMP AxsHomeBackdropGlassTestMaterialLayoutOriginal, AxsHomeBackdropGlassTestMaterialWindowOriginal;
static IMP AxsHomeBackdropGlassTestEffectLayoutOriginal, AxsHomeBackdropGlassTestEffectWindowOriginal;
static BOOL AxsHomeBackdropGlassTestMaterialLayoutInstalled, AxsHomeBackdropGlassTestMaterialWindowInstalled;
static BOOL AxsHomeBackdropGlassTestEffectLayoutInstalled, AxsHomeBackdropGlassTestEffectWindowInstalled;
static NSUInteger AxsHomeBackdropGlassTestInstallAttempts;
static BOOL AxsHomeBackdropGlassTestScannedExistingHosts;
static void AxsHomeBackdropGlassTestReconcileCallback(UIView*v){if(!v.window)AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(v);else AxsHomeBackdropGlassTestReconcileDockMaterial(v);}
static void AxsHomeBackdropGlassTestMaterialLayout(id self,SEL cmd){if(AxsHomeBackdropGlassTestMaterialLayoutOriginal)((void(*)(id,SEL))AxsHomeBackdropGlassTestMaterialLayoutOriginal)(self,cmd);AxsHomeBackdropGlassTestReconcileDockMaterial((UIView*)self);}
static void AxsHomeBackdropGlassTestMaterialWindow(id self,SEL cmd){if(AxsHomeBackdropGlassTestMaterialWindowOriginal)((void(*)(id,SEL))AxsHomeBackdropGlassTestMaterialWindowOriginal)(self,cmd);AxsHomeBackdropGlassTestReconcileCallback((UIView*)self);}
static void AxsHomeBackdropGlassTestEffectLayout(id self,SEL cmd){if(AxsHomeBackdropGlassTestEffectLayoutOriginal)((void(*)(id,SEL))AxsHomeBackdropGlassTestEffectLayoutOriginal)(self,cmd);AxsHomeBackdropGlassTestReconcileDockMaterial((UIView*)self);}
static void AxsHomeBackdropGlassTestEffectWindow(id self,SEL cmd){if(AxsHomeBackdropGlassTestEffectWindowOriginal)((void(*)(id,SEL))AxsHomeBackdropGlassTestEffectWindowOriginal)(self,cmd);AxsHomeBackdropGlassTestReconcileCallback((UIView*)self);}
static BOOL AxsHomeBackdropGlassTestIsUIViewClass(Class cls){for(Class c=cls;c;c=class_getSuperclass(c))if(c==UIView.class)return YES;return NO;}
static BOOL AxsHomeBackdropGlassTestInstallMethod(Class cls,SEL sel,IMP repl,IMP*orig,BOOL*installed){if(*installed)return YES;Method m=class_getInstanceMethod(cls,sel);if(!m)return NO;IMP prior=method_getImplementation(m);const char*types=method_getTypeEncoding(m);if(class_addMethod(cls,sel,repl,types))*orig=prior;else{IMP old=class_replaceMethod(cls,sel,repl,types);*orig=old?:prior;}*installed=*orig&&*orig!=repl;return *installed;}
static void AxsHomeBackdropGlassTestTryInstall(void){
    Class material=objc_getClass("MTMaterialView"), effect=objc_getClass("UIVisualEffectView");
    BOOL validMaterial=material&&AxsHomeBackdropGlassTestIsUIViewClass(material), validEffect=effect&&AxsHomeBackdropGlassTestIsUIViewClass(effect);
    if(validMaterial){AxsHomeBackdropGlassTestInstallMethod(material,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestMaterialLayout,&AxsHomeBackdropGlassTestMaterialLayoutOriginal,&AxsHomeBackdropGlassTestMaterialLayoutInstalled);AxsHomeBackdropGlassTestInstallMethod(material,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestMaterialWindow,&AxsHomeBackdropGlassTestMaterialWindowOriginal,&AxsHomeBackdropGlassTestMaterialWindowInstalled);}
    if(validEffect){AxsHomeBackdropGlassTestInstallMethod(effect,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestEffectLayout,&AxsHomeBackdropGlassTestEffectLayoutOriginal,&AxsHomeBackdropGlassTestEffectLayoutInstalled);AxsHomeBackdropGlassTestInstallMethod(effect,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestEffectWindow,&AxsHomeBackdropGlassTestEffectWindowOriginal,&AxsHomeBackdropGlassTestEffectWindowInstalled);}
    BOOL materialReady=validMaterial&&AxsHomeBackdropGlassTestMaterialLayoutInstalled&&AxsHomeBackdropGlassTestMaterialWindowInstalled;
    BOOL effectReady=validEffect&&AxsHomeBackdropGlassTestEffectLayoutInstalled&&AxsHomeBackdropGlassTestEffectWindowInstalled;
    BOOL ready=materialReady||effectReady;
    if(ready&&!AxsHomeBackdropGlassTestScannedExistingHosts){(void)AxsHomeBackdropGlassTestScanDockMaterials(material);AxsHomeBackdropGlassTestScannedExistingHosts=YES;}
    if(!ready&&++AxsHomeBackdropGlassTestInstallAttempts<120)dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(NSEC_PER_SEC/2)),dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestTryInstall();});
}
__attribute__((constructor)) static void AxsHomeBackdropGlassTestInitialize(void){dispatch_async(dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestStartPreferenceObserver();AxsHomeBackdropGlassTestTryInstall();});}

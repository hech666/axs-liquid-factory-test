#import "AxsHomeBackdropGlassTestOverlay.h"
#import "AxsHomeBackdropGlassTestPreferences.h"
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

static IMP AxsHomeBackdropGlassTestMaterialLayoutOriginal;
static IMP AxsHomeBackdropGlassTestMaterialWindowOriginal;
static BOOL AxsHomeBackdropGlassTestMaterialLayoutInstalled;
static BOOL AxsHomeBackdropGlassTestMaterialWindowInstalled;
static NSUInteger AxsHomeBackdropGlassTestInstallAttempts;
static BOOL AxsHomeBackdropGlassTestScannedExistingHosts;

static void AxsHomeBackdropGlassTestMaterialLayout(id self, SEL command) {
    if (AxsHomeBackdropGlassTestMaterialLayoutOriginal)
        ((void (*)(id, SEL))AxsHomeBackdropGlassTestMaterialLayoutOriginal)(self, command);
    AxsHomeBackdropGlassTestReconcileDockMaterial((UIView *)self);
}
static void AxsHomeBackdropGlassTestMaterialWindow(id self, SEL command) {
    if (AxsHomeBackdropGlassTestMaterialWindowOriginal)
        ((void (*)(id, SEL))AxsHomeBackdropGlassTestMaterialWindowOriginal)(self, command);
    UIView *material=(UIView *)self;
    if (!material.window) AxsHomeBackdropGlassTestRemoveDockMaterialOverlay(material);
    else AxsHomeBackdropGlassTestReconcileDockMaterial(material);
}

static BOOL AxsHomeBackdropGlassTestIsUIViewClass(Class cls) {
    for (Class cursor = cls; cursor; cursor = class_getSuperclass(cursor))
        if (cursor == UIView.class) return YES;
    return NO;
}

static BOOL AxsHomeBackdropGlassTestInstallMethod(Class cls, SEL selector, IMP replacement,
                                                   IMP *original, BOOL *installed) {
    if (*installed) return YES;
    Method method = class_getInstanceMethod(cls, selector);
    if (!method) return NO;
    IMP prior = method_getImplementation(method);
    const char *types = method_getTypeEncoding(method);
    if (class_addMethod(cls, selector, replacement, types)) {
        *original = prior;
    } else {
        IMP replaced = class_replaceMethod(cls, selector, replacement, types);
        *original = replaced ?: prior;
    }
    *installed = (*original != NULL && *original != replacement);
    return *installed;
}

static void AxsHomeBackdropGlassTestTryInstall(void) {
    Class materialClass=objc_getClass("MTMaterialView");
    BOOL validMaterial=materialClass && AxsHomeBackdropGlassTestIsUIViewClass(materialClass);
    if(validMaterial){
        AxsHomeBackdropGlassTestInstallMethod(materialClass,@selector(layoutSubviews),(IMP)AxsHomeBackdropGlassTestMaterialLayout,&AxsHomeBackdropGlassTestMaterialLayoutOriginal,&AxsHomeBackdropGlassTestMaterialLayoutInstalled);
        AxsHomeBackdropGlassTestInstallMethod(materialClass,@selector(didMoveToWindow),(IMP)AxsHomeBackdropGlassTestMaterialWindow,&AxsHomeBackdropGlassTestMaterialWindowOriginal,&AxsHomeBackdropGlassTestMaterialWindowInstalled);
    }
    BOOL hookReady=AxsHomeBackdropGlassTestMaterialLayoutInstalled&&AxsHomeBackdropGlassTestMaterialWindowInstalled;
    if(hookReady&&!AxsHomeBackdropGlassTestScannedExistingHosts){
        (void)AxsHomeBackdropGlassTestScanDockMaterials(objc_getClass("SBDockView"));AxsHomeBackdropGlassTestScannedExistingHosts=YES;
    }
    if(!hookReady&&++AxsHomeBackdropGlassTestInstallAttempts<120)
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(NSEC_PER_SEC/2)),dispatch_get_main_queue(),^{AxsHomeBackdropGlassTestTryInstall();});
}

__attribute__((constructor)) static void AxsHomeBackdropGlassTestInitialize(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestStartPreferenceObserver();
        AxsHomeBackdropGlassTestTryInstall();
    });
}

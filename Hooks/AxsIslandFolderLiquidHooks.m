#import "AxsIslandFolderLiquidAperture.h"
#import "AxsIslandFolderLiquidAperturePackageLayers.h"
#import "AxsIslandFolderLiquidFolder.h"
#import "AxsIslandFolderLiquidPreferences.h"
#import <dispatch/dispatch.h>
#import <UIKit/UIKit.h>

static NSMutableArray *AxsIslandFolderLiquidObservers;

static void AxsIslandFolderLiquidInstall(void) {
    AxsIslandFolderLiquidInstallApertureHooks();
    AxsIslandFolderLiquidInstallAperturePackageLayerHooks();
    AxsIslandFolderLiquidInstallFolderHooks();
}

static void AxsIslandFolderLiquidRefresh(void) {
    AxsIslandFolderLiquidRefreshAperture();
    AxsIslandFolderLiquidRefreshAperturePackageLayers();
    AxsIslandFolderLiquidRefreshFolders();
}

__attribute__((constructor)) static void AxsIslandFolderLiquidInitialize(void) {
    // Install before UIKit asks _SBGainMapView for layerClass.
    @autoreleasepool { AxsIslandFolderLiquidInstallApertureGainMapHooksEarly(); }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsIslandFolderLiquidStartPreferenceObserver();
        AxsIslandFolderLiquidObservers = [NSMutableArray array];
        for (NSNotificationName name in @[UIApplicationDidFinishLaunchingNotification,
                                          UIApplicationDidBecomeActiveNotification,
                                          NSBundleDidLoadNotification]) {
            id token = [NSNotificationCenter.defaultCenter
                addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
                usingBlock:^(__unused NSNotification *note) {
                    AxsIslandFolderLiquidInstall();
                    AxsIslandFolderLiquidRefresh();
                }];
            if (token) [AxsIslandFolderLiquidObservers addObject:token];
        }
        AxsIslandFolderLiquidInstall();
    });
}

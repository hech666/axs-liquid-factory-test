#import "AxsIslandFolderLiquidPreferences.h"
#import "AxsIslandFolderLiquidAperture.h"
#import "AxsIslandFolderLiquidAperturePackageLayers.h"
#import "AxsIslandFolderLiquidFolder.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
#include <math.h>

@interface AxsIslandFolderLiquidPreferences : NSObject
@end
@implementation AxsIslandFolderLiquidPreferences
@end

static NSString * const AxsIslandFolderLiquidDomain = @"com.axs.island-folder-liquid";
static NSString * const AxsIslandFolderLiquidChangedName = @"com.axs.island-folder-liquid.preferences-changed";
static AxsIslandFolderLiquidSettings AxsIslandFolderLiquidCached = {
    .enabled=YES, .folderEnabled=NO, .dynamicIslandEnabled=NO,
    .dynamicIslandGlowEnabled=YES, .refractionThickness=0.5,
    .dispersion=0.5, .blur=0.5
};
static dispatch_once_t AxsIslandFolderLiquidObserverOnce;

static AxsIslandFolderLiquidSettings AxsIslandFolderLiquidReadSnapshot(void) {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsIslandFolderLiquidDomain];
    [defaults synchronize];
    NSDictionary *snapshot = [defaults persistentDomainForName:AxsIslandFolderLiquidDomain] ?: @{};
    id enabled=snapshot[@"enabled"], thickness=snapshot[@"refractionThickness"];
    id dispersion=snapshot[@"dispersion"], blur=snapshot[@"blur"];
    double t=[thickness respondsToSelector:@selector(doubleValue)]?[thickness doubleValue]:0.5;
    double d=[dispersion respondsToSelector:@selector(doubleValue)]?[dispersion doubleValue]:0.5;
    double b=[blur respondsToSelector:@selector(doubleValue)]?[blur doubleValue]:0.5;
    if (!isfinite(t)) t=0.5;
    if (!isfinite(d)) d=0.5;
    if (!isfinite(b)) b=0.5;
    return (AxsIslandFolderLiquidSettings){
        .enabled=enabled?[enabled boolValue]:YES,
        .folderEnabled=[snapshot[@"folderEnabled"] respondsToSelector:@selector(boolValue)]?[snapshot[@"folderEnabled"] boolValue]:NO,
        .dynamicIslandEnabled=[snapshot[@"dynamicIslandEnabled"] respondsToSelector:@selector(boolValue)]?[snapshot[@"dynamicIslandEnabled"] boolValue]:NO,
        .dynamicIslandGlowEnabled=[snapshot[@"dynamicIslandGlowEnabled"] respondsToSelector:@selector(boolValue)]?[snapshot[@"dynamicIslandGlowEnabled"] boolValue]:YES,
        .refractionThickness=(CGFloat)fmax(0.0,fmin(1.0,t)),
        .dispersion=(CGFloat)fmax(0.0,fmin(1.0,d)),
        .blur=(CGFloat)fmax(0.0,fmin(1.0,b))
    };
}

static void AxsIslandFolderLiquidPreferencesChanged(CFNotificationCenterRef center, void *observer,
    CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    AxsIslandFolderLiquidSettings latest=AxsIslandFolderLiquidReadSnapshot();
    @synchronized([AxsIslandFolderLiquidPreferences class]) { AxsIslandFolderLiquidCached=latest; }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsIslandFolderLiquidRefreshAperture();
        AxsIslandFolderLiquidRefreshAperturePackageLayers();
        AxsIslandFolderLiquidRefreshFolders();
    });
}

void AxsIslandFolderLiquidStartPreferenceObserver(void) {
    dispatch_once(&AxsIslandFolderLiquidObserverOnce, ^{
        AxsIslandFolderLiquidCached=AxsIslandFolderLiquidReadSnapshot();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            AxsIslandFolderLiquidPreferencesChanged,
            (__bridge CFStringRef)AxsIslandFolderLiquidChangedName, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    });
}

AxsIslandFolderLiquidSettings AxsIslandFolderLiquidCurrentSettings(void) {
    AxsIslandFolderLiquidStartPreferenceObserver();
    @synchronized([AxsIslandFolderLiquidPreferences class]) { return AxsIslandFolderLiquidCached; }
}

#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>

NSNotificationName const AxsHomeBackdropGlassTestAdditionsPreferencesDidChangeNotification = @"AxsHomeBackdropGlassTestAdditionsPreferencesDidChange";
static NSString * const AxsHomeBackdropGlassTestAdditionsDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsHomeBackdropGlassTestAdditionsDarwinName = @"com.axs.home-backdrop-glass-test.preferences-changed";

@interface AxsHomeBackdropGlassTestAdditionsConfig : NSObject
@end
@implementation AxsHomeBackdropGlassTestAdditionsConfig
@end

static NSDictionary *AxsHomeBackdropGlassTestAdditionsSnapshot;
static NSDictionary *AxsHomeBackdropGlassTestAdditionsDefaults;
static NSDictionary *AxsHomeBackdropGlassTestAdditionsKeyMap;
static dispatch_once_t AxsHomeBackdropGlassTestAdditionsOnce;

static NSDictionary *AxsHomeBackdropGlassTestAdditionsReadSnapshot(void) {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsHomeBackdropGlassTestAdditionsDomain];
    [defaults synchronize];
    return [[defaults persistentDomainForName:AxsHomeBackdropGlassTestAdditionsDomain] copy] ?: @{};
}
static void AxsHomeBackdropGlassTestAdditionsReload(CFNotificationCenterRef center,
    void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    (void)center; (void)observer; (void)name; (void)object; (void)info;
    NSDictionary *latest = AxsHomeBackdropGlassTestAdditionsReadSnapshot();
    @synchronized (AxsHomeBackdropGlassTestAdditionsConfig.class) {
        AxsHomeBackdropGlassTestAdditionsSnapshot = latest;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:
            AxsHomeBackdropGlassTestAdditionsPreferencesDidChangeNotification object:nil];
    });
}
void AxsHomeBackdropGlassTestAdditionsStartPreferences(void) {
    dispatch_once(&AxsHomeBackdropGlassTestAdditionsOnce, ^{
        AxsHomeBackdropGlassTestAdditionsKeyMap = @{
            @"LiquidifyEnabled": @"enabled",
            @"LiquidifyVolumeHUDEnabled": @"volumeHUDEnabled",
            @"LiquidifyKeyboardEnabled": @"keyboardEnabled",
            @"LiquidifyTabBarEnabled": @"tabBarEnabled",
            @"LiquidifyKeyboardLiquidGlassEnabled": @"keyboardLiquidGlassEnabled",
            @"LiquidifyKeyboardCornerRadius": @"keyboardCornerRadius",
            @"LiquidifyKeyboardForceDarkModeEnabled": @"keyboardForceDarkModeEnabled",
            @"LiquidifyGlassRefractionStrength": @"additionsRefractionStrength",
            @"LiquidifyGlassBlurRadius": @"additionsBlurRadius",
            @"LiquidifyGlassRefractionEdgeDistance": @"additionsEdgeDistance",
            @"LiquidifyGlassRefractionOuterEdgeDistance": @"additionsOuterEdgeDistance",
            @"LiquidifyGlassMeshCornerResolution": @"additionsMeshCornerResolution",
            @"LiquidifyTabBarGlassRefractionStrength": @"additionsRefractionStrength",
            @"LiquidifyTabBarGlassBlurRadius": @"additionsBlurRadius",
            @"LiquidifyTabBarGlassRefractionEdgeDistance": @"additionsEdgeDistance",
            @"LiquidifyTabBarGlassRefractionOuterEdgeDistance": @"additionsOuterEdgeDistance",
            @"LiquidifyTabBarGlassMeshCornerResolution": @"additionsMeshCornerResolution"
        };
        AxsHomeBackdropGlassTestAdditionsDefaults = @{
            @"enabled": @YES,
            @"volumeHUDEnabled": @NO, @"keyboardEnabled": @NO, @"tabBarEnabled": @NO,
            @"keyboardLiquidGlassEnabled": @YES,
            @"keyboardCornerRadius": @30.0,
            @"keyboardForceDarkModeEnabled": @NO,
            @"additionsRefractionStrength": @20.0,
            @"additionsBlurRadius": @2.0,
            @"additionsEdgeDistance": @12.0,
            @"additionsOuterEdgeDistance": @2.0,
            @"additionsMeshCornerResolution": @12.0
        };
        AxsHomeBackdropGlassTestAdditionsSnapshot = AxsHomeBackdropGlassTestAdditionsReadSnapshot();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            AxsHomeBackdropGlassTestAdditionsReload,
            (__bridge CFStringRef)AxsHomeBackdropGlassTestAdditionsDarwinName, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    });
}
id AxsHomeBackdropGlassTestAdditionsPreference(NSString *originalKey) {
    if (![originalKey isKindOfClass:NSString.class] || !originalKey.length) return nil;
    AxsHomeBackdropGlassTestAdditionsStartPreferences();
    NSString *key = AxsHomeBackdropGlassTestAdditionsKeyMap[originalKey] ?: originalKey;
    @synchronized (AxsHomeBackdropGlassTestAdditionsConfig.class) {
        return AxsHomeBackdropGlassTestAdditionsSnapshot[key] ?: AxsHomeBackdropGlassTestAdditionsDefaults[key];
    }
}
BOOL AxsHomeBackdropGlassTestAdditionsFeatureEnabled(NSString *originalKey) {
    id global = AxsHomeBackdropGlassTestAdditionsPreference(@"LiquidifyEnabled");
    id feature = AxsHomeBackdropGlassTestAdditionsPreference(originalKey);
    return [global respondsToSelector:@selector(boolValue)] && [global boolValue] &&
        [feature respondsToSelector:@selector(boolValue)] && [feature boolValue];
}

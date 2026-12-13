#import "AxsHomeBackdropGlassTestPreferences.h"
#import "AxsHomeBackdropGlassTestOverlay.h"
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
#include <math.h>

@interface AxsHomeBackdropGlassTestPreferences : NSObject
@end
@implementation AxsHomeBackdropGlassTestPreferences
@end

static NSString * const AxsHomeBackdropGlassTestDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsHomeBackdropGlassTestChangedName = @"com.axs.home-backdrop-glass-test.preferences-changed";
static AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestCached = { YES, NO, NO, NO, NO, 0.5, 0.5, 0.5 };
static dispatch_once_t AxsHomeBackdropGlassTestObserverOnce;

static AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestReadSnapshot(void) {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsHomeBackdropGlassTestDomain];
    [defaults synchronize];
    NSDictionary *snapshot = [defaults persistentDomainForName:AxsHomeBackdropGlassTestDomain] ?: @{};
    id enabled = snapshot[@"enabled"];
    id dock = snapshot[@"dockEnabled"];
    id quick = snapshot[@"quickActionsEnabled"];
    id notifications = snapshot[@"notificationEnabled"];
    id searchPill = snapshot[@"searchPillEnabled"];
    id thickness = snapshot[@"refractionThickness"];
    id dispersion = snapshot[@"dispersion"];
    id blur = snapshot[@"blur"];
    double t = [thickness respondsToSelector:@selector(doubleValue)] ? [thickness doubleValue] : 0.5;
    double d = [dispersion respondsToSelector:@selector(doubleValue)] ? [dispersion doubleValue] : 0.5;
    double b = [blur respondsToSelector:@selector(doubleValue)] ? [blur doubleValue] : 0.5;
    if (!isfinite(t)) t = 0.5;
    if (!isfinite(d)) d = 0.5;
    if (!isfinite(b)) b = 0.5;
    AxsHomeBackdropGlassTestSettings settings = {
        enabled ? [enabled boolValue] : YES,
        dock ? [dock boolValue] : NO,
        quick ? [quick boolValue] : NO,
        notifications ? [notifications boolValue] : NO,
        searchPill ? [searchPill boolValue] : NO,
        (CGFloat)fmax(0.0, fmin(1.0, t)),
        (CGFloat)fmax(0.0, fmin(1.0, d)),
        (CGFloat)fmax(0.0, fmin(1.0, b))
    };
    return settings;
}

static void AxsHomeBackdropGlassTestPreferencesChanged(CFNotificationCenterRef center,
                                                        void *observer,
                                                        CFStringRef name,
                                                        const void *object,
                                                        CFDictionaryRef userInfo) {
    (void)center; (void)observer; (void)name; (void)object; (void)userInfo;
    AxsHomeBackdropGlassTestSettings latest = AxsHomeBackdropGlassTestReadSnapshot();
    @synchronized ([AxsHomeBackdropGlassTestPreferences class]) {
        AxsHomeBackdropGlassTestCached = latest;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestRefreshAllHosts();
    });
}

void AxsHomeBackdropGlassTestStartPreferenceObserver(void) {
    dispatch_once(&AxsHomeBackdropGlassTestObserverOnce, ^{
        AxsHomeBackdropGlassTestCached = AxsHomeBackdropGlassTestReadSnapshot();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            AxsHomeBackdropGlassTestPreferencesChanged,
            (__bridge CFStringRef)AxsHomeBackdropGlassTestChangedName, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
    });
}

AxsHomeBackdropGlassTestSettings AxsHomeBackdropGlassTestCurrentSettings(void) {
    AxsHomeBackdropGlassTestStartPreferenceObserver();
    @synchronized ([AxsHomeBackdropGlassTestPreferences class]) {
        return AxsHomeBackdropGlassTestCached;
    }
}

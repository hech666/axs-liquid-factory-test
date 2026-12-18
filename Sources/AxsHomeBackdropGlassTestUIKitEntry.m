#import "AxsHomeBackdropGlassTestUIKitPreferences.h"
#import "Keyboard/AxsHomeBackdropGlassTestRh15Keyboard.h"
#import "TabBar/AxsHomeBackdropGlassTestRh15TabBar.h"
#import "Controls/AxsHomeBackdropGlassTestUIKitControls.h"
#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

static BOOL AxsHomeBackdropGlassTestUIKitProcessIsExtension(void) {
    NSBundle *bundle=NSBundle.mainBundle;
    NSDictionary *info=bundle.infoDictionary;
    if ([info[@"NSExtension"] isKindOfClass:NSDictionary.class]) return YES;
    NSString *path=bundle.bundlePath ?: @"";
    if ([path.pathExtension.lowercaseString isEqualToString:@"appex"]) return YES;
    return [path rangeOfString:@".appex/"].location!=NSNotFound;
}

static BOOL AxsHomeBackdropGlassTestUIKitKeyboardInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitTabBarInstalled;
static BOOL AxsHomeBackdropGlassTestUIKitControlsInstalled;
static id AxsHomeBackdropGlassTestUIKitEntryObserver;
static id AxsHomeBackdropGlassTestUIKitLaunchObserver;
static id AxsHomeBackdropGlassTestUIKitActiveObserver;

static void AxsHomeBackdropGlassTestUIKitActivateEnabledModules(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ AxsHomeBackdropGlassTestUIKitActivateEnabledModules(); });
        return;
    }
    if (AxsHomeBackdropGlassTestUIKitProcessIsExtension()) return;
    if (AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"keyboardEnabled") && !AxsHomeBackdropGlassTestUIKitKeyboardInstalled) {
        AxsHomeBackdropGlassTestUIKitKeyboardInstalled=YES;
        AxsHomeBackdropGlassTestRh15KeyboardInstall();
    }
    if (AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled") && !AxsHomeBackdropGlassTestUIKitTabBarInstalled) {
        AxsHomeBackdropGlassTestUIKitTabBarInstalled=YES;
        AxsHomeBackdropGlassTestRh15TabBarInstall();
    }
    if ((AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"switchEnabled") ||
         AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"sliderEnabled")) &&
        !AxsHomeBackdropGlassTestUIKitControlsInstalled) {
        AxsHomeBackdropGlassTestUIKitControlsInstalled=YES;
        AxsHomeBackdropGlassTestUIKitControlsInstall();
    }
}

__attribute__((constructor)) static void AxsHomeBackdropGlassTestRh15UIKitInitialize(void) {
    if (AxsHomeBackdropGlassTestUIKitProcessIsExtension()) return;
    dispatch_async(dispatch_get_main_queue(),^{
        AxsHomeBackdropGlassTestUIKitStartPreferences();
        if (!AxsHomeBackdropGlassTestUIKitEntryObserver) {
            AxsHomeBackdropGlassTestUIKitEntryObserver=[NSNotificationCenter.defaultCenter
                addObserverForName:AxsHomeBackdropGlassTestUIKitPreferencesDidChangeNotification
                object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    AxsHomeBackdropGlassTestUIKitActivateEnabledModules();
                }];
            AxsHomeBackdropGlassTestUIKitLaunchObserver=[NSNotificationCenter.defaultCenter
                addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    AxsHomeBackdropGlassTestUIKitActivateEnabledModules();
                }];
            AxsHomeBackdropGlassTestUIKitActiveObserver=[NSNotificationCenter.defaultCenter
                addObserverForName:UIApplicationDidBecomeActiveNotification object:nil
                queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                    AxsHomeBackdropGlassTestUIKitActivateEnabledModules();
                }];
        }
        if (UIApplication.sharedApplication.applicationState==UIApplicationStateActive)
            AxsHomeBackdropGlassTestUIKitActivateEnabledModules();
    });
}

#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import "AxsHomeBackdropGlassTestKeyboard.h"
#import "AxsHomeBackdropGlassTestTabBar.h"
#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

__attribute__((constructor)) static void AxsHomeBackdropGlassTestUIKitInitialize(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        AxsHomeBackdropGlassTestAdditionsStartPreferences();
        AxsHomeBackdropGlassTestKeyboardInstall();
        AxsHomeBackdropGlassTestTabBarInstall();
    });
}

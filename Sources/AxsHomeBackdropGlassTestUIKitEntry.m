#import "AxsHomeBackdropGlassTestUIKitPreferences.h"
#import "Keyboard/AxsHomeBackdropGlassTestRh15Keyboard.h"
#import "TabBar/AxsHomeBackdropGlassTestRh15TabBar.h"
#import "Controls/AxsHomeBackdropGlassTestUIKitControls.h"
#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

__attribute__((constructor)) static void AxsHomeBackdropGlassTestRh15UIKitInitialize(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        AxsHomeBackdropGlassTestUIKitStartPreferences();
        AxsHomeBackdropGlassTestRh15KeyboardInstall();
        AxsHomeBackdropGlassTestRh15TabBarInstall();
        AxsHomeBackdropGlassTestUIKitControlsInstall();
    });
}

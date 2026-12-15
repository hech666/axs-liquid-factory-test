#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import "AxsHomeBackdropGlassTestKeyboardGlassView.h"
#include <stdint.h>

extern const void *AxsHomeBackdropGlassTestKeyboard_Key_786b8;


typedef NS_OPTIONS(NSUInteger,AxsHomeBackdropGlassTestKeyboardRole) {
    AxsHomeBackdropGlassTestKeyboardRoleBackdrop=1,
    AxsHomeBackdropGlassTestKeyboardRoleHost=2,
    AxsHomeBackdropGlassTestKeyboardRoleStock=4
};
BOOL AxsHomeBackdropGlassTestKeyboardActive(void);
void AxsHomeBackdropGlassTestKeyboardObserve(UIView *view,AxsHomeBackdropGlassTestKeyboardRole role);
void AxsHomeBackdropGlassTestKeyboardRefresh(void);

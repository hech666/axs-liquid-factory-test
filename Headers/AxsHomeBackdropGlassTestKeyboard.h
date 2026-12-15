#pragma once
#import <Foundation/Foundation.h>
// Idempotent main-thread installer. Only UIKit keyboard classes are hooked.
// Parent supplies AdditionsConfig, calls this from the independent UIKit dylib.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestKeyboardInstall(void);

#ifndef AXS_LIQUID_FACTORY_H
#define AXS_LIQUID_FACTORY_H
#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import "AxsLiquidFactoryTypes.h"

NS_ASSUME_NONNULL_BEGIN
@class AxsLiquidFactoryGlassView;
typedef NS_ENUM(NSInteger, AxsLiquidFactoryPreset) {
    AxsLiquidFactoryPresetRegular = 0,
    AxsLiquidFactoryPresetLens = 1,
    AxsLiquidFactoryPresetThumb = 2,
};
typedef NS_ENUM(NSInteger, AxsLiquidFactoryCaptureMode) {
    AxsLiquidFactoryCaptureModeDefault = 0,
    AxsLiquidFactoryCaptureModeRootView = 1,
    AxsLiquidFactoryCaptureModeClippedBackdrop = 2,
    /* Snapshot the view immediately below the glass without promoting to the full window root. */
    AxsLiquidFactoryCaptureModeBackdrop = 3,
};
/* No hook, category, constructor or injection is installed. Returned views
 * are unattached; the caller's hook owns the host selection and attachment. */
FOUNDATION_EXPORT BOOL AxsLiquidFactoryIsSupported(void);
FOUNDATION_EXPORT AxsLiquidFactoryConfiguration AxsLiquidFactoryRegularConfiguration(void);
FOUNDATION_EXPORT AxsLiquidFactoryConfiguration AxsLiquidFactoryLensConfiguration(void);
FOUNDATION_EXPORT AxsLiquidFactoryConfiguration AxsLiquidFactoryThumbConfiguration(CGFloat magnification);
FOUNDATION_EXPORT AxsLiquidFactoryGlassView * _Nullable
AxsLiquidFactoryCreate(AxsLiquidFactoryPreset preset, CGFloat magnification);
FOUNDATION_EXPORT AxsLiquidFactoryGlassView * _Nullable
AxsLiquidFactoryCreateConfigured(AxsLiquidFactoryConfiguration configuration);
FOUNDATION_EXPORT BOOL AxsLiquidFactoryAttach(AxsLiquidFactoryGlassView *view,
                                              UIView *host,
                                              CGRect frame,
                                              CGFloat cornerRadius,
                                              NSInteger insertionIndex);
FOUNDATION_EXPORT BOOL AxsLiquidFactoryUpdateGeometry(AxsLiquidFactoryGlassView *view,
                                                       CGRect frame,
                                                       CGFloat cornerRadius);
FOUNDATION_EXPORT BOOL AxsLiquidFactorySetCaptureMode(AxsLiquidFactoryGlassView *view,
                                                      AxsLiquidFactoryCaptureMode mode);
FOUNDATION_EXPORT BOOL AxsLiquidFactorySetPaused(AxsLiquidFactoryGlassView *view,
                                                 BOOL paused);
FOUNDATION_EXPORT void AxsLiquidFactoryDetach(AxsLiquidFactoryGlassView *view);
NS_ASSUME_NONNULL_END
#endif

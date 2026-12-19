#pragma once
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import "AxsHomeBackdropGlassTestLiquidifyLegacyABI.h"
NS_ASSUME_NONNULL_BEGIN
FOUNDATION_EXPORT NSDictionary * _Nullable AxsHomeBackdropGlassTestLiquidifyLegacyBaseRecipe(NSBundle *bundle, NSError **error);
/** frame and screen are renderer-local logical POINTS; pixelScale only converts pixel-dependent optics. */
FOUNDATION_EXPORT BOOL AxsHomeBackdropGlassTestLiquidifyPackLegacyBase(NSDictionary *recipe, CGRect frame, CGSize screen, CGFloat pixelScale, AxsLiquidifyLegacyBaseUniforms *out);
NS_ASSUME_NONNULL_END

#pragma once
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>

NS_ASSUME_NONNULL_BEGIN

/** Loads the original LiquidGlassTabBar source resources by our UIKit image path. */
@interface AxsHomeBackdropGlassTestLiquidifyMetalLibrary : NSObject
+ (nullable id<MTLLibrary>)libraryWithDevice:(id<MTLDevice>)device
                                   glass27:(BOOL)glass27
                              foreground27:(BOOL)foreground27
                                 renderBox:(BOOL)renderBox
                                     error:(NSError * _Nullable * _Nullable)error;
+ (nullable id<MTLRenderPipelineState>)baseBackgroundPipelineWithDevice:(id<MTLDevice>)device
                                                         pixelFormat:(MTLPixelFormat)pixelFormat
                                                              error:(NSError * _Nullable * _Nullable)error;
+ (nullable NSBundle *)resourceBundle;
@end

NS_ASSUME_NONNULL_END

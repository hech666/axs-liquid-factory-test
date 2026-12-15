#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <dispatch/dispatch.h>
#include <stdint.h>
// +0 object return. Implementation MUST be MRC.
id AxsHomeBackdropGlassTestUIKitNativeCreateMesh(double width,double height,double radius,double strength,
    double edge,double outerEdge,NSInteger resolution,BOOL native);
id AxsHomeBackdropGlassTestUIKitNative_GlassNativeOuterMesh(CGSize size,double radius);
double AxsHomeBackdropGlassTestUIKitNative_GlassNativeRoundedRectDistance(double x,double y,double width,double height,double radius);
NSUInteger AxsHomeBackdropGlassTestUIKitNative_GlassNativeCeilUnsigned(double value);
// Explicit configuration/default-provider adapter, NOT the original reader.
double AxsHomeBackdropGlassTestUIKitNativeDefaultNumber(NSDictionary *configuration,NSString *key,double suppliedDefault);
// Deliberate public Foundation replacement for the original shared-clock/dlsym chain.
BOOL AxsHomeBackdropGlassTestUIKitNativeIsOperatingSystemAtLeast(uint32_t platform,uint32_t major,uint32_t minor,uint32_t patch);

#ifndef AXS_LIQUID_FACTORY_TYPES_H
#define AXS_LIQUID_FACTORY_TYPES_H
#import <UIKit/UIKit.h>
#import <simd/simd.h>
#include <stdbool.h>
// These are SIMD vectors, not C arrays: their absent ObjC vector encoding and
// natural padding exactly match the original anonymous struct encodings.
typedef struct {
    vector_float2 resolution;
    float contentsScale;
    vector_float2 touchPoint;
    float shapeMergeSmoothness;
    float cornerRadius;
    float cornerRoundnessExponent;
    vector_float4 materialTint;
    float glassThickness;
    float refractiveIndex;
    float dispersionStrength;
    float fresnelDistanceRange;
    float fresnelIntensity;
    float fresnelEdgeSharpness;
    float glareDistanceRange;
    float glareAngleConvergence;
    float glareOppositeSideBias;
    float glareIntensity;
    float glareEdgeSharpness;
    float glareDirectionOffset;
    int32_t rectangleCount;
    vector_float4 rectangles[16];
} AxsLiquidFactoryShaderUniforms;

typedef struct {
    AxsLiquidFactoryShaderUniforms uniforms;
    double backgroundTextureSizeCoefficient;
    double backgroundTextureScaleCoefficient;
    double backgroundTextureBlurRadius;
    bool shadowOverlay;
    bool hasTintColor;
    vector_float4 tintColor;
    bool useDynamicRegularTint;
} AxsLiquidFactoryConfiguration;


_Static_assert(sizeof(AxsLiquidFactoryShaderUniforms)==384,"uniform ABI");
_Static_assert(sizeof(AxsLiquidFactoryConfiguration)==448,"configuration ABI");
#endif

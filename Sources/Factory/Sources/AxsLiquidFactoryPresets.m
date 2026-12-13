#import "AxsLiquidFactory.h"
#include <string.h>
AxsLiquidFactoryConfiguration AxsLiquidFactoryThumbConfiguration(CGFloat magnification) {
    AxsLiquidFactoryConfiguration c = {0};
    CGFloat scale = magnification <= 0.0 ? 1.0 : magnification;
    c.uniforms.cornerRoundnessExponent = 2.0f;
    const float tint[4] = {0.9f, 0.95f, 1.0f, 0.15f};
    memcpy(&c.uniforms.materialTint, tint, sizeof(tint));
    c.uniforms.glassThickness = 10.0f;
    c.uniforms.refractiveIndex = 1.11f;
    c.uniforms.dispersionStrength = 5.0f;
    c.uniforms.fresnelDistanceRange = 70.0f;
    c.uniforms.glareDistanceRange = 30.0f;
    c.uniforms.glareOppositeSideBias = 0.0f;
    c.uniforms.glareIntensity = 0.01f;
    c.uniforms.glareEdgeSharpness = -0.2f;
    c.uniforms.glareDirectionOffset = 2.8274333477f;
    c.backgroundTextureSizeCoefficient = 1.0 / scale;
    c.backgroundTextureScaleCoefficient = scale;
    c.shadowOverlay = 1;
    return c;
}

AxsLiquidFactoryConfiguration AxsLiquidFactoryLensConfiguration(void) {
    AxsLiquidFactoryConfiguration c = {0};
    c.uniforms.cornerRoundnessExponent = 2.0f;
    c.uniforms.glassThickness = 6.0f;
    c.uniforms.refractiveIndex = 1.1f;
    c.uniforms.dispersionStrength = 15.0f;
    c.uniforms.fresnelDistanceRange = 70.0f;
    c.uniforms.glareDistanceRange = 30.0f;
    c.uniforms.glareAngleConvergence = 0.1f;
    c.uniforms.glareOppositeSideBias = 1.0f;
    c.uniforms.glareIntensity = 0.1f;
    c.uniforms.glareEdgeSharpness = -0.1f;
    c.uniforms.glareDirectionOffset = -0.7853981853f;
    c.backgroundTextureSizeCoefficient = 1.1;
    c.backgroundTextureScaleCoefficient = 0.8;
    c.shadowOverlay = 1;
    return c;
}

AxsLiquidFactoryConfiguration AxsLiquidFactoryRegularConfiguration(void) {
    AxsLiquidFactoryConfiguration c = {0};
    c.uniforms.cornerRoundnessExponent = 2.0f;
    c.uniforms.glassThickness = 10.0f;
    c.uniforms.refractiveIndex = 1.5f;
    c.uniforms.dispersionStrength = 5.0f;
    c.uniforms.fresnelDistanceRange = 70.0f;
    c.uniforms.glareDistanceRange = 30.0f;
    c.uniforms.glareAngleConvergence = 0.1f;
    c.uniforms.glareOppositeSideBias = 1.0f;
    c.uniforms.glareIntensity = 0.1f;
    c.uniforms.glareEdgeSharpness = -0.15f;
    c.uniforms.glareDirectionOffset = -0.7853981853f;
    c.backgroundTextureSizeCoefficient = 1.0;
    c.backgroundTextureScaleCoefficient = 0.2;
    c.backgroundTextureBlurRadius = 0.3;
    c.useDynamicRegularTint = 1;
    return c;
}


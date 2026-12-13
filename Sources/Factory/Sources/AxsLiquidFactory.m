#import "AxsLiquidFactory.h"
#import "AxsLiquidFactoryGlassView.h"
#import "AxsLiquidFactoryGraphics.h"
#import <dispatch/dispatch.h>
#import <TargetConditionals.h>
#include <math.h>

static void AxsLFAssertMainThread(void) {
#if DEBUG
    NSCAssert(NSThread.isMainThread, @"AxsLiquidFactory view lifecycle is main-thread only");
#endif
}
static BOOL AxsLFValidGeometry(CGRect r, CGFloat radius) {
    return isfinite(r.origin.x) && isfinite(r.origin.y) &&
        isfinite(r.size.width) && isfinite(r.size.height) &&
        isfinite(radius) && r.size.width > 0.0 && r.size.height > 0.0 && radius >= 0.0;
}
static BOOL AxsLFValidConfiguration(AxsLiquidFactoryConfiguration c) {
    const AxsLiquidFactoryShaderUniforms *u = &c.uniforms;
    const float scalar[] = {u->resolution[0],u->resolution[1],u->contentsScale,
        u->touchPoint[0],u->touchPoint[1],u->shapeMergeSmoothness,u->cornerRadius,
        u->cornerRoundnessExponent,u->glassThickness,u->refractiveIndex,u->dispersionStrength,
        u->fresnelDistanceRange,u->fresnelIntensity,u->fresnelEdgeSharpness,u->glareDistanceRange,
        u->glareAngleConvergence,u->glareOppositeSideBias,u->glareIntensity,u->glareEdgeSharpness,
        u->glareDirectionOffset,(float)c.backgroundTextureSizeCoefficient,
        (float)c.backgroundTextureScaleCoefficient,(float)c.backgroundTextureBlurRadius,
        c.tintColor[0],c.tintColor[1],c.tintColor[2],c.tintColor[3]};
    for (NSUInteger i=0;i<sizeof(scalar)/sizeof(scalar[0]);++i) if (!isfinite(scalar[i])) return NO;
    if (u->rectangleCount < 0 || u->rectangleCount > 16 ||
        c.backgroundTextureSizeCoefficient <= 0.0 || c.backgroundTextureScaleCoefficient <= 0.0 ||
        c.backgroundTextureBlurRadius < 0.0 || u->glassThickness < 0.0 ||
        u->refractiveIndex <= 0.0f || u->cornerRoundnessExponent <= 0.0f) return NO;
    for (int32_t i=0;i<u->rectangleCount;++i)
        for (int j=0;j<4;++j) if (!isfinite(u->rectangles[i][j])) return NO;
    return YES;
}
BOOL AxsLiquidFactoryIsSupported(void) {
    AxsLiquidFactoryRenderer *renderer = AxsLiquidFactoryRenderer.shared;
    return renderer.device != nil && renderer.pipelineState != nil;
}
AxsLiquidFactoryGlassView *AxsLiquidFactoryCreate(AxsLiquidFactoryPreset preset,
                                                   CGFloat magnification) {
    AxsLFAssertMainThread();
    if (!AxsLiquidFactoryIsSupported()) return nil;
    switch (preset) {
        case AxsLiquidFactoryPresetRegular: return [AxsLiquidFactoryGlassView regularView];
        case AxsLiquidFactoryPresetLens: return [AxsLiquidFactoryGlassView lensView];
        case AxsLiquidFactoryPresetThumb:
            if (!isfinite(magnification)) return nil;
            return [AxsLiquidFactoryGlassView thumbViewWithMagnification:magnification];
        default: return nil;
    }
}
AxsLiquidFactoryGlassView *AxsLiquidFactoryCreateConfigured(AxsLiquidFactoryConfiguration c) {
    AxsLFAssertMainThread();
    if (!AxsLFValidConfiguration(c) || !AxsLiquidFactoryIsSupported()) return nil;
    return [[AxsLiquidFactoryGlassView alloc] initWithLiquidGlass:c];
}
BOOL AxsLiquidFactoryAttach(AxsLiquidFactoryGlassView *view, UIView *host,
                            CGRect frame, CGFloat cornerRadius, NSInteger insertionIndex) {
    AxsLFAssertMainThread();
    if (!view || !host || !AxsLFValidGeometry(frame, cornerRadius)) return NO;
    if (view.superview && view.superview != host) return NO;
    view.frame = frame;
    view.layer.cornerRadius = cornerRadius;
    view.userInteractionEnabled = NO;
    view.autoCapture = YES;
    view.paused = NO;
    if (!view.superview) {
        NSInteger count = (NSInteger)host.subviews.count;
        NSInteger index = MIN(MAX(insertionIndex, 0), count);
        [host insertSubview:view atIndex:(NSUInteger)index];
    }
    [view setNeedsLayout];
    [view setNeedsDisplay];
    return YES;
}
BOOL AxsLiquidFactoryUpdateGeometry(AxsLiquidFactoryGlassView *view,
                                   CGRect frame, CGFloat cornerRadius) {
    AxsLFAssertMainThread();
    if (!view || !AxsLFValidGeometry(frame, cornerRadius)) return NO;
    view.frame = frame;
    view.layer.cornerRadius = cornerRadius;
    [view setNeedsLayout];
    [view setNeedsDisplay];
    return YES;
}
BOOL AxsLiquidFactorySetCaptureMode(AxsLiquidFactoryGlassView *view,
                                    AxsLiquidFactoryCaptureMode mode) {
    AxsLFAssertMainThread();
    if (!view || mode < AxsLiquidFactoryCaptureModeDefault ||
        mode > AxsLiquidFactoryCaptureModeBackdrop) return NO;
    view.prefersRootViewCapture = (mode == AxsLiquidFactoryCaptureModeRootView);
    view.prefersClippedBackdropCapture = (mode == AxsLiquidFactoryCaptureModeClippedBackdrop);
    view.prefersBackdropOnlyCapture = (mode == AxsLiquidFactoryCaptureModeBackdrop);
    [view setNeedsDisplay];
    return YES;
}
BOOL AxsLiquidFactorySetPaused(AxsLiquidFactoryGlassView *view, BOOL paused) {
    AxsLFAssertMainThread();
    if (!view) return NO;
    view.autoCapture = !paused;
    view.paused = paused;
    if (!paused) [view setNeedsDisplay];
    return YES;
}
void AxsLiquidFactoryDetach(AxsLiquidFactoryGlassView *view) {
    AxsLFAssertMainThread();
    if (!view) return;
    view.autoCapture = NO;
    view.paused = YES;
    [view removeFromSuperview]; /* original lifecycle removes its backdrop sibling */
}

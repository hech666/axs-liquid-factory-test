#import "AxsIslandFolderLiquidApertureGlow.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>

#pragma clang fp contract(off)

static const double AxsIslandFolderLiquidApertureGlowWidth = 240.0;
static const double AxsIslandFolderLiquidApertureGlowHeight = 72.0;
static const double AxsIslandFolderLiquidApertureGlowSpread = 120.0;
static const double AxsIslandFolderLiquidApertureGlowPower = 1.55;
static const double AxsIslandFolderLiquidApertureGlowX = 0.0;
static const double AxsIslandFolderLiquidApertureGlowY = 0.0;
static const double AxsIslandFolderLiquidApertureGlowDefaultAlpha = 0.92;
static const double AxsIslandFolderLiquidApertureGlowMaximumScale = 8.0;
static const size_t AxsIslandFolderLiquidApertureGlowMaximumPixels =
    (size_t)16 * 1024 * 1024;
static const size_t AxsIslandFolderLiquidApertureGlowMaximumDimension = 8192;

static char AxsIslandFolderLiquidApertureGlowViewKey;
static UIImage *AxsIslandFolderLiquidApertureGlowCachedImage;
static double AxsIslandFolderLiquidApertureGlowCachedAlpha = -1.0;
static double AxsIslandFolderLiquidApertureGlowCachedScale = -1.0;

static double AxsIslandFolderLiquidApertureGlowLower(double value,
                                                        double lowerBound) {
    return value < lowerBound ? lowerBound : value;
}

static double AxsIslandFolderLiquidApertureGlowSignedDistance(double x,
                                                                  double y,
                                                                  double halfWidth,
                                                                  double halfHeight,
                                                                  double radius) {
    const double right = halfWidth - radius;
    const double bottom = halfHeight - radius;
    const BOOL corner = x > right && y > bottom;
    const BOOL inside = y >= -halfHeight && y <= halfHeight && x <= halfWidth &&
        (!corner || hypot(x - right, y - bottom) <= radius);
    if (inside) {
        double distance = halfWidth - x;
        if (halfHeight + y < distance || y > bottom) distance = halfHeight + y;
        if (!(distance < halfHeight - y || x > right || y < bottom))
            distance = halfHeight - y;
        if (corner) {
            const double arc = radius - hypot(x - right, y - bottom);
            distance = distance < arc ? distance : arc;
        }
        return distance < 0.0 ? -0.0 : -distance;
    }
    if (y < -halfHeight)
        return hypot(AxsIslandFolderLiquidApertureGlowLower(x - halfWidth, 0.0),
                     -halfHeight - y);
    if (y > bottom) {
        if (x > right) return hypot(x - right, y - bottom) - radius;
        return y - halfHeight;
    }
    return x - halfWidth;
}

static BOOL AxsIslandFolderLiquidApertureGlowPixelDimension(double pixels,
                                                                size_t *result) {
    if (!isfinite(pixels) || pixels < 2.0 ||
        pixels > (double)AxsIslandFolderLiquidApertureGlowMaximumDimension)
        return NO;
    const double rounded = ceil(pixels);
    if (!isfinite(rounded) || rounded < 2.0 ||
        rounded > (double)AxsIslandFolderLiquidApertureGlowMaximumDimension)
        return NO;
    *result = (size_t)rounded;
    return YES;
}

static UIImage * _Nullable AxsIslandFolderLiquidApertureGlowRender(double alpha,
                                                                       double scale) {
    const double width = AxsIslandFolderLiquidApertureGlowWidth;
    const double height = AxsIslandFolderLiquidApertureGlowHeight;
    const double spread = AxsIslandFolderLiquidApertureGlowSpread;
    size_t pixelsWide = 0;
    size_t pixelsHigh = 0;
    const double requestedWidth = fma(spread, 2.0, width) * scale;
    const double requestedHeight = fma(spread, 2.0, height) * scale;
    if (!AxsIslandFolderLiquidApertureGlowPixelDimension(requestedWidth, &pixelsWide) ||
        !AxsIslandFolderLiquidApertureGlowPixelDimension(requestedHeight, &pixelsHigh) ||
        pixelsWide > SIZE_MAX / 4 ||
        pixelsWide > AxsIslandFolderLiquidApertureGlowMaximumPixels / pixelsHigh)
        return nil;

    const size_t rowBytes = pixelsWide * 4;
    uint8_t *pixels = calloc(pixelsHigh, rowBytes);
    if (!pixels) return nil;

    const double halfWidth = fmax(width * scale * 0.5, 1.0);
    const double halfHeight = fmax(height * scale * 0.5, 1.0);
    const double a = halfHeight * 1.32;
    const double b = halfWidth * 0.5;
    const double radius = a < b ? a : b;
    const double smaller = halfWidth < halfHeight ? halfWidth : halfHeight;
    const double inner = fmax(smaller * 0.72, 1.0);
    const double outer = fmax(spread * scale, 1.0);

    for (size_t row = 0; row < pixelsHigh; ++row) {
        const double y = ((double)row + 0.5) - (double)pixelsHigh / 2.0;
        for (size_t column = 0; column < pixelsWide; ++column) {
            const double x = fabs(((double)column + 0.5) -
                                  (double)pixelsWide / 2.0);
            const double distance = AxsIslandFolderLiquidApertureGlowSignedDistance(
                x, y, halfWidth, halfHeight, radius);
            const double t = fmin(AxsIslandFolderLiquidApertureGlowLower(
                (inner + distance) / (outer + inner), 0.0), 1.0);
            double opacity = alpha * pow(1.0 - t * t * fma(t, -2.0, 3.0),
                                           AxsIslandFolderLiquidApertureGlowPower);
            opacity = fmin(AxsIslandFolderLiquidApertureGlowLower(opacity, 0.0), 1.0);
            const size_t offset = row * rowBytes + column * 4;
            pixels[offset] = pixels[offset + 1] = pixels[offset + 2] = 0;
            pixels[offset + 3] = (uint8_t)(int64_t)rint(opacity * 255.0);
        }
    }

    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = colorSpace ? CGBitmapContextCreate(
        pixels, pixelsWide, pixelsHigh, 8, rowBytes, colorSpace, (CGBitmapInfo)0x4001) : NULL;
    UIImage *image = nil;
    if (context) {
        CGImageRef bitmap = CGBitmapContextCreateImage(context);
        if (bitmap) {
            image = [UIImage imageWithCGImage:bitmap scale:scale
                                  orientation:UIImageOrientationUp];
            CGImageRelease(bitmap);
        }
        CGContextRelease(context);
    }
    if (colorSpace) CGColorSpaceRelease(colorSpace);
    free(pixels);
    return image;
}

static UIImage * _Nullable AxsIslandFolderLiquidApertureGlowImage(double alpha,
                                                                      double scale) {
    UIImage *cachedImage = AxsIslandFolderLiquidApertureGlowCachedImage;
    if (cachedImage && AxsIslandFolderLiquidApertureGlowCachedAlpha == alpha &&
        AxsIslandFolderLiquidApertureGlowCachedScale == scale)
        return cachedImage;

    UIImage *image = AxsIslandFolderLiquidApertureGlowRender(alpha, scale);
    if (image) {
        AxsIslandFolderLiquidApertureGlowCachedImage = image;
        AxsIslandFolderLiquidApertureGlowCachedAlpha = alpha;
        AxsIslandFolderLiquidApertureGlowCachedScale = scale;
    }
    return image;
}

UIView * _Nullable AxsIslandFolderLiquidApertureGlowUpdate(UIView *container,
                                                               UIView *host,
                                                               BOOL inactive,
                                                               BOOL enabled,
                                                               CGFloat alpha) {
    if (!container) return nil;
    if (!enabled) {
        AxsIslandFolderLiquidApertureGlowRemove(container);
        return nil;
    }
    if (!host) return nil;

    id associated = objc_getAssociatedObject(
        container, &AxsIslandFolderLiquidApertureGlowViewKey);
    UIImageView *view = [associated isKindOfClass:UIImageView.class] ? associated : nil;
    if (!view) {
        view = [[UIImageView alloc] initWithFrame:CGRectZero];
        view.userInteractionEnabled = NO;
        view.opaque = NO;
        view.contentMode = UIViewContentModeScaleToFill;
        view.clipsToBounds = NO;
        view.autoresizingMask = (UIViewAutoresizing)0x25;
        objc_setAssociatedObject(container,
            &AxsIslandFolderLiquidApertureGlowViewKey, view,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    double safeAlpha = (double)alpha;
    if (!isfinite(safeAlpha)) safeAlpha = AxsIslandFolderLiquidApertureGlowDefaultAlpha;
    if (safeAlpha < 0.0) safeAlpha = 0.0;
    else if (safeAlpha > 1.0) safeAlpha = 1.0;
    double scale = (double)UIScreen.mainScreen.scale;
    if (!isfinite(scale) || scale < 1.0) scale = 1.0;
    if (scale > AxsIslandFolderLiquidApertureGlowMaximumScale)
        scale = AxsIslandFolderLiquidApertureGlowMaximumScale;

    UIImage *image = AxsIslandFolderLiquidApertureGlowImage(safeAlpha, scale);
    if (!image) {
        view.hidden = YES;
        return view;
    }
    const BOOL sameImage = view.image == image;
    const BOOL sameHost = view.superview == host;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (!sameImage) view.image = image;
    if (!sameHost) [host insertSubview:view atIndex:0];
    // Preserve the original cache-hit behavior: unchanged image and host skip geometry.
    if (!sameImage || !sameHost) {
        const CGSize size = image.size;
        view.frame = CGRectIntegral(CGRectMake(
            fma(CGRectGetWidth(host.bounds) - size.width, 0.5,
                AxsIslandFolderLiquidApertureGlowX),
            AxsIslandFolderLiquidApertureGlowY - AxsIslandFolderLiquidApertureGlowSpread,
            size.width, size.height));
    }
    view.hidden = inactive;
    [CATransaction commit];
    return view;
}

void AxsIslandFolderLiquidApertureGlowRemove(UIView *container) {
    if (!container) return;
    id associated = objc_getAssociatedObject(
        container, &AxsIslandFolderLiquidApertureGlowViewKey);
    if ([associated isKindOfClass:UIView.class]) [associated removeFromSuperview];
    objc_setAssociatedObject(container,
        &AxsIslandFolderLiquidApertureGlowViewKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

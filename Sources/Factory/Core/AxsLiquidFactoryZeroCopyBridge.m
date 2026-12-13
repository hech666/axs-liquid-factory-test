#import "AxsLiquidFactoryZeroCopyBridge.h"

@implementation AxsLiquidFactoryZeroCopyBridge
// IMP 0x134d8. A cache-creation error is logged but does not fail init.
- (instancetype)initWithDevice:(id<MTLDevice>)device {
    self = [super init];
    if (self) {
        _device = device;
        CVReturn AxsLiquidFactoryResult = CVMetalTextureCacheCreate(kCFAllocatorDefault, NULL,
            device, NULL, &_textureCache);
        if (AxsLiquidFactoryResult != kCVReturnSuccess) {
            NSLog(@"[AxsLiquidFactory] Failed to create texture cache: %d", AxsLiquidFactoryResult);
        }
    }
    return self;
}
- (BOOL)hasTextureCache { return _textureCache != NULL; }

// Standalone-factory guard: fail closed at each CoreVideo allocation/lock edge.
- (BOOL)setupBufferWithWidth:(NSInteger)width height:(NSInteger)height {
    /* A transient zero/invalid frame does not destroy a previously usable buffer. */
    if (width < 1 || height < 1 || !_textureCache) return NO;
    NSDictionary *AxsLiquidFactoryAttributes = @{
        (__bridge NSString *)kCVPixelBufferMetalCompatibilityKey: (__bridge id)kCFBooleanTrue,
        (__bridge NSString *)kCVPixelBufferCGImageCompatibilityKey: (__bridge id)kCFBooleanTrue,
        (__bridge NSString *)kCVPixelBufferIOSurfacePropertiesKey: @{}
    };
    if (_pixelBuffer) { CVPixelBufferRelease(_pixelBuffer); _pixelBuffer = NULL; }
    CVReturn result = CVPixelBufferCreate(kCFAllocatorDefault, (size_t)width,
        (size_t)height, kCVPixelFormatType_32BGRA,
        (__bridge CFDictionaryRef)AxsLiquidFactoryAttributes, &_pixelBuffer);
    if (result != kCVReturnSuccess || !_pixelBuffer) {
        NSLog(@"[AxsLiquidFactory] Failed to create pixel buffer: %d", result);
        return NO;
    }
    if (_cvTexture) { CFRelease(_cvTexture); _cvTexture = NULL; }
    result = CVMetalTextureCacheCreateTextureFromImage(kCFAllocatorDefault,
        _textureCache, _pixelBuffer, NULL, MTLPixelFormatBGRA8Unorm,
        (size_t)width, (size_t)height, 0, &_cvTexture);
    if (result != kCVReturnSuccess || !_cvTexture) {
        NSLog(@"[AxsLiquidFactory] Failed to create Metal texture: %d", result);
        if (_cvTexture) { CFRelease(_cvTexture); _cvTexture = NULL; }
        return NO;
    }
    return YES;
}

// Drawing/capture code is internal and must never leave a CoreVideo buffer locked.
- (id<MTLTexture>)renderWithActions:(void (^)(CGContextRef context))actions {
    if (!_pixelBuffer || !_textureCache || !_cvTexture) return nil;
    size_t width = CVPixelBufferGetWidth(_pixelBuffer);
    size_t height = CVPixelBufferGetHeight(_pixelBuffer);
    CVReturn lockResult = CVPixelBufferLockBaseAddress(_pixelBuffer, 0);
    if (lockResult != kCVReturnSuccess) return nil;
    id<MTLTexture> texture = nil;
    @try {
        void *base = CVPixelBufferGetBaseAddress(_pixelBuffer);
        size_t stride = CVPixelBufferGetBytesPerRow(_pixelBuffer);
        CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
        if (!base || !colorSpace) {
            if (colorSpace) CGColorSpaceRelease(colorSpace);
            return nil;
        }
        @try {
            CGContextRef context = CGBitmapContextCreate(base, width, height, 8,
                stride, colorSpace, kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
            if (!context) return nil;
            @try {
                CGContextClearRect(context, CGRectMake(0, 0, width, height));
                if (actions) actions(context);
            }
            @finally { CGContextRelease(context); }
        } @finally {
            CGColorSpaceRelease(colorSpace);
        }
        /* A non-nil CVMetalTexture can still contain no captured background.
         * Sample a bounded 32x32 alpha grid; rejecting sparse/empty captures is
         * safer than hiding native material behind an empty drawable. */
        const unsigned char *pixels = (const unsigned char *)base;
        size_t stepX = width / 32; if (stepX == 0) stepX = 1;
        size_t stepY = height / 32; if (stepY == 0) stepY = 1;
        BOOL hasVisiblePixels = NO;
        for (size_t y = 0; y < height && !hasVisiblePixels; y += stepY) {
            for (size_t x = 0; x < width; x += stepX) {
                if (pixels[y * stride + x * 4 + 3] > 8) { hasVisiblePixels = YES; break; }
            }
        }
        if (!hasVisiblePixels) return nil;
        CVMetalTextureCacheFlush(_textureCache, 0);
        texture = CVMetalTextureGetTexture(_cvTexture);
    } @finally {
        CVPixelBufferUnlockBaseAddress(_pixelBuffer, 0);
    }
    return texture;
}
// IMP 0x1385c; ARC adds the super dealloc call and .cxx_destruct (0x138c4).
- (void)dealloc {
    if (_cvTexture) CFRelease(_cvTexture);
    if (_pixelBuffer) CVPixelBufferRelease(_pixelBuffer);
    if (_textureCache) CFRelease(_textureCache);
}
@end

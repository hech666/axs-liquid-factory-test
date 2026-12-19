#import "AxsHomeBackdropGlassTestLiquidifyCaptureSurface.h"
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <pthread.h>
#include <math.h>

@interface AxsHomeBackdropGlassTestLiquidifyCaptureSurface () {
    CVMetalTextureCacheRef _cache;
    CVPixelBufferRef _pixelBuffer;
    CVMetalTextureRef _cvTexture;
    CGContextRef _context;
    pthread_mutex_t _mutex;
    NSUInteger _gpuReaders;
    BOOL _writing;
}
@property(nonatomic) size_t width;
@property(nonatomic) size_t height;
@property(nonatomic) size_t bytesPerRow;
@property(nonatomic,strong) id<MTLTexture> texture;
@end

@implementation AxsHomeBackdropGlassTestLiquidifyCaptureSurface
- (instancetype)initWithDevice:(id<MTLDevice>)device width:(size_t)width height:(size_t)height {
    if(!device||!width||!height)return nil;
    if((self=[super init])) {
        pthread_mutex_init(&_mutex,NULL);
        _width=width;_height=height;
        NSDictionary *attrs=@{
            (__bridge NSString *)kCVPixelBufferMetalCompatibilityKey:@YES,
            (__bridge NSString *)kCVPixelBufferCGImageCompatibilityKey:@YES,
            (__bridge NSString *)kCVPixelBufferIOSurfacePropertiesKey:@{}
        };
        CVReturn status=CVMetalTextureCacheCreate(kCFAllocatorDefault,NULL,device,NULL,&_cache);
        if(status!=kCVReturnSuccess||!_cache)goto fail;
        status=CVPixelBufferCreate(kCFAllocatorDefault,width,height,kCVPixelFormatType_32BGRA,(__bridge CFDictionaryRef)attrs,&_pixelBuffer);
        if(status!=kCVReturnSuccess||!_pixelBuffer)goto fail;
        status=CVMetalTextureCacheCreateTextureFromImage(kCFAllocatorDefault,_cache,_pixelBuffer,NULL,MTLPixelFormatBGRA8Unorm,width,height,0,&_cvTexture);
        if(status!=kCVReturnSuccess||!_cvTexture)goto fail;
        _texture=CVMetalTextureGetTexture(_cvTexture);
        _bytesPerRow=CVPixelBufferGetBytesPerRow(_pixelBuffer);
        if(CVPixelBufferLockBaseAddress(_pixelBuffer,0)!=kCVReturnSuccess)goto fail;
        CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
        _context=CGBitmapContextCreate(CVPixelBufferGetBaseAddress(_pixelBuffer),width,height,8,_bytesPerRow,cs,kCGBitmapByteOrder32Little|kCGImageAlphaPremultipliedFirst);
        CGColorSpaceRelease(cs);
        CVPixelBufferUnlockBaseAddress(_pixelBuffer,0);
        if(!_context)goto fail;
    }
    return self;
fail:
    return nil;
}
- (CGContextRef)beginWrite {
    pthread_mutex_lock(&_mutex);
    if(_writing||_gpuReaders||!_pixelBuffer||!_context||CVPixelBufferLockBaseAddress(_pixelBuffer,0)!=kCVReturnSuccess){pthread_mutex_unlock(&_mutex);return NULL;}
    _writing=YES;
    pthread_mutex_unlock(&_mutex);
    return _context;
}
- (void)endWrite {
    pthread_mutex_lock(&_mutex);
    if(_writing){_writing=NO;CVPixelBufferUnlockBaseAddress(_pixelBuffer,0);}
    pthread_mutex_unlock(&_mutex);
}
- (BOOL)isGPUIdle { pthread_mutex_lock(&_mutex);BOOL idle=_gpuReaders==0&&!_writing;pthread_mutex_unlock(&_mutex);return idle; }
- (void)retainGPURead { pthread_mutex_lock(&_mutex);_gpuReaders++;pthread_mutex_unlock(&_mutex); }
- (void)releaseGPURead { pthread_mutex_lock(&_mutex);if(_gpuReaders)_gpuReaders--;pthread_mutex_unlock(&_mutex); }
- (BOOL)captureView:(UIView *)view sourceRect:(CGRect)sourceRect excludingViews:(NSArray<UIView *> *)excludedViews scale:(CGFloat)scale {
    if(!NSThread.isMainThread||!view||!isfinite(scale)||scale<=0||CGRectIsEmpty(view.bounds)||CGRectIsEmpty(sourceRect))return NO;
    if(fabs((double)self.width-sourceRect.size.width*scale)>1.0||fabs((double)self.height-sourceRect.size.height*scale)>1.0)return NO;
    CGContextRef ctx=[self beginWrite];
    if(!ctx)return NO;
    NSMutableArray<NSArray *> *states=[NSMutableArray array];
    for(UIView *v in excludedViews){
        if(![v isKindOfClass:UIView.class]||v==view)continue;
        [states addObject:@[v,@(v.hidden)]];
        v.hidden=YES;
    }
    BOOL drawn=NO;
    CGContextSaveGState(ctx);
    @try {
        /* This is the original capture direction: flip the bitmap context,
           scale in screen pixels, then place the source-view rect at origin. */
        CGContextClearRect(ctx,CGRectMake(0,0,self.width,self.height));
        CGContextTranslateCTM(ctx,0,(CGFloat)self.height);
        CGContextScaleCTM(ctx,scale,-scale);
        CGContextTranslateCTM(ctx,-sourceRect.origin.x,-sourceRect.origin.y);
        [view.layer renderInContext:ctx];
        drawn=YES;
    } @catch(__unused NSException *exception) {
        drawn=NO;
    } @finally {
        CGContextRestoreGState(ctx);
        for(NSArray *entry in states){UIView *v=entry[0];v.hidden=[entry[1] boolValue];}
        [self endWrite];
    }
    return drawn;
}
- (void)dealloc {
    if(_context)CGContextRelease(_context);
    if(_cvTexture)CFRelease(_cvTexture);
    if(_pixelBuffer)CVPixelBufferRelease(_pixelBuffer);
    if(_cache)CFRelease(_cache);
    pthread_mutex_destroy(&_mutex);
}
@end

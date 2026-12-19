#import "AxsHomeBackdropGlassTestLiquidifyMetalLibrary.h"

#import <dlfcn.h>
#import <dispatch/dispatch.h>

static NSString *const AxsLiquidifyMetalErrorDomain = @"com.axs.home-backdrop-glass-test.liquidify-metal";
static NSMutableDictionary<NSString *, id<MTLLibrary>> *AxsLiquidifyMetalLibraryCache;
static NSMutableDictionary<NSString *, id<MTLRenderPipelineState>> *AxsLiquidifyMetalPipelineCache;
static NSBundle *AxsLiquidifyMetalResourceBundle(void);

static NSString *AxsLiquidifyMetalLibraryKey(id<MTLDevice> device, BOOL glass27, BOOL foreground27, BOOL renderBox) {
    return [NSString stringWithFormat:@"%p:%d:%d:%d", (__bridge void *)device, glass27, foreground27, renderBox];
}

@implementation AxsHomeBackdropGlassTestLiquidifyMetalLibrary

+ (NSBundle *)resourceBundle {
    return AxsLiquidifyMetalResourceBundle();
}

+ (id<MTLLibrary>)libraryWithDevice:(id<MTLDevice>)device
                           glass27:(BOOL)glass27
                      foreground27:(BOOL)foreground27
                         renderBox:(BOOL)renderBox
                             error:(NSError **)error {
    if (error) *error = nil;
    if (!device) {
        if (error) *error = [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:1
                                           userInfo:@{NSLocalizedDescriptionKey:@"No Metal device"}];
        return nil;
    }
    NSString *libraryKey = AxsLiquidifyMetalLibraryKey(device,glass27,foreground27,renderBox);
    @synchronized (self) {
        if (!AxsLiquidifyMetalLibraryCache) AxsLiquidifyMetalLibraryCache = [NSMutableDictionary dictionary];
        id<MTLLibrary> cached = AxsLiquidifyMetalLibraryCache[libraryKey];
        if (cached) return cached;
    }
    NSBundle *bundle = AxsLiquidifyMetalResourceBundle();
    if (!bundle) {
        if (error) *error = [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:2
                                           userInfo:@{NSLocalizedDescriptionKey:@"LiquidGlassTabBar.bundle not found beside UIKit dylib"}];
        return nil;
    }

    // This is the source order inferred from the original 0x20dcc loader and
    // the original shader dependency comments. NativeBlur.metal is present in
    // the payload but is not referenced by the confirmed TabBar loader strings.
    NSMutableArray<NSString *> *names = [NSMutableArray arrayWithArray:@[
        @"NativeOptics", @"NativeOpticsNoBleed", @"NativeHighlightCore",
        @"TabVertex", @"NativeDisplacement"
    ]];
    if (glass27) [names addObject:@"NativeGlass27"];
    if (foreground27) [names addObjectsFromArray:@[@"NativeForeground27", @"NativeForeground27Adapter"]];
    if (renderBox) [names addObject:@"NativeRenderBoxBackground27"];

    NSMutableString *source = [NSMutableString string];
    for (NSString *name in names) {
        NSURL *url = [bundle URLForResource:name withExtension:@"metal"];
        NSError *readError = nil;
        NSString *text = url ? [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:&readError] : nil;
        if (!text) {
            if (error) *error = readError ?: [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:3
                                                               userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"Missing shader %@.metal",name]}];
            return nil;
        }
        if ([name isEqualToString:@"NativeDisplacement"]) {
            // The original loader removes the leading helper prefix at the
            // LTBDisplacementUniforms declaration before concatenating TU text.
            NSRange marker = [text rangeOfString:@"struct LTBDisplacementUniforms"];
            if (marker.location == NSNotFound) {
                if (error) *error = [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:4
                                                   userInfo:@{NSLocalizedDescriptionKey:@"NativeDisplacement source marker not found"}];
                return nil;
            }
            text = [text substringFromIndex:marker.location];
        }
        [source appendString:text];
        [source appendString:@"\n"];
    }

    MTLCompileOptions *options = [MTLCompileOptions new];
    options.languageVersion = MTLLanguageVersion2_4;
    NSError *compileError = nil;
    id<MTLLibrary> library = [device newLibraryWithSource:source options:options error:&compileError];
    if (!library) {
        if (error) *error = compileError ?: [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:5
                                                             userInfo:@{NSLocalizedDescriptionKey:@"Metal source compilation failed without diagnostics"}];
        return nil;
    }

    NSMutableArray<NSString *> *required = [NSMutableArray arrayWithArray:@[
        @"lg_demo_vertex", @"lg_portable_background_no_bleed", @"lg_demo_highlight",
        @"lg_demo_source_placed", @"ltb_sample_map_placed", @"lg_portable_foreground",
        @"ltb_pocket_background"
    ]];
    if (glass27) [required addObject:@"lg27_portable_background"];
    if (foreground27) [required addObjectsFromArray:@[@"lg27_foreground_vertex", @"lg27_foreground_sdf_field", @"lg27_portable_foreground_v1"]];
    if (renderBox) [required addObject:@"lg27_renderbox_background_v1"];
    for (NSString *functionName in required) {
        if (![library newFunctionWithName:functionName]) {
            if (error) *error = [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:6
                                               userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"Compiled Metal library is missing %@",functionName]}];
            return nil;
        }
    }
    @synchronized (self) { AxsLiquidifyMetalLibraryCache[libraryKey] = library; }
    return library;
}

+ (id<MTLRenderPipelineState>)baseBackgroundPipelineWithDevice:(id<MTLDevice>)device
                                                     pixelFormat:(MTLPixelFormat)pixelFormat
                                                          error:(NSError **)error {
    if (error) *error = nil;
    NSString *pipelineKey = [NSString stringWithFormat:@"%p:base:%lu", (__bridge void *)device, (unsigned long)pixelFormat];
    @synchronized (self) {
        if (!AxsLiquidifyMetalPipelineCache) AxsLiquidifyMetalPipelineCache = [NSMutableDictionary dictionary];
        id<MTLRenderPipelineState> cached = AxsLiquidifyMetalPipelineCache[pipelineKey];
        if (cached) return cached;
    }
    id<MTLLibrary> library = [self libraryWithDevice:device glass27:NO foreground27:NO renderBox:NO error:error];
    if (!library) return nil;
    id<MTLFunction> vertex = [library newFunctionWithName:@"lg_demo_vertex"];
    id<MTLFunction> fragment = [library newFunctionWithName:@"lg_portable_background_no_bleed"];
    if (!vertex || !fragment) {
        if (error) *error = [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:7
                                           userInfo:@{NSLocalizedDescriptionKey:@"Base background vertex/fragment entry missing"}];
        return nil;
    }
    MTLRenderPipelineDescriptor *descriptor = [MTLRenderPipelineDescriptor new];
    descriptor.vertexFunction = vertex;
    descriptor.fragmentFunction = fragment;
    descriptor.colorAttachments[0].pixelFormat = pixelFormat;
    // Recovered from original FUN_20dcc pipeline index 0: premultiplied-alpha
    // blending, source=One and destination=OneMinusSourceAlpha, both channels.
    MTLRenderPipelineColorAttachmentDescriptor *color = descriptor.colorAttachments[0];
    color.blendingEnabled = YES;
    color.sourceRGBBlendFactor = MTLBlendFactorOne;
    color.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    color.sourceAlphaBlendFactor = MTLBlendFactorOne;
    color.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    NSError *pipelineError = nil;
    id<MTLRenderPipelineState> state = [device newRenderPipelineStateWithDescriptor:descriptor error:&pipelineError];
    if (!state && error) *error = pipelineError ?: [NSError errorWithDomain:AxsLiquidifyMetalErrorDomain code:8
                                                                         userInfo:@{NSLocalizedDescriptionKey:@"Base Metal pipeline creation failed"}];
    if (state) { @synchronized (self) { AxsLiquidifyMetalPipelineCache[pipelineKey] = state; } }
    return state;
}

@end

static NSBundle *AxsLiquidifyMetalResourceBundle(void) {
    static NSBundle *cached;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Dl_info info = {0};
        if (dladdr((const void *)&AxsLiquidifyMetalResourceBundle, &info) == 0 || !info.dli_fname) return;
        NSString *imagePath = [NSString stringWithUTF8String:info.dli_fname];
        NSString *directory = [imagePath stringByDeletingLastPathComponent];
        NSString *bundlePath = [directory stringByAppendingPathComponent:@"LiquidGlassTabBar.bundle"];
        NSBundle *candidate = [NSBundle bundleWithPath:bundlePath];
        if (candidate && [[NSFileManager defaultManager] fileExistsAtPath:bundlePath isDirectory:nil]) cached = candidate;
    });
    return cached;
}

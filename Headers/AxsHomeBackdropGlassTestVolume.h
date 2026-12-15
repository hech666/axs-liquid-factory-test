#pragma once
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
NS_ASSUME_NONNULL_BEGIN

/* Parent-injected isolated renderer surface. Must be implemented on a copied,
   namespaced renderer; the frozen rh15 implementation stays untouched. */
@protocol AxsHomeBackdropGlassTestVolumeRenderer <NSObject>
+ (nullable instancetype)AxsHomeBackdropGlassTestVolumeCreateWithFrame:(CGRect)frame;
- (void)AxsHomeBackdropGlassTestVolumeUpdateForHostView:(UIView *)host
                                      preferredStyle:(NSInteger)style
                                          sourceView:(nullable UIView *)source;
- (BOOL)AxsHomeBackdropGlassTestVolumeNativeReady;
@property (nonatomic, readonly) UIView *AxsHomeBackdropGlassTestVolumeContentView;
@property (nonatomic, readonly) UIImageView *AxsHomeBackdropGlassTestVolumeForegroundView;
@property (nonatomic, readonly) CALayer *AxsHomeBackdropGlassTestVolumeBackdropLayer;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, NSNumber *> *AxsHomeBackdropGlassTestVolumeConfigurationNumbers;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestVolumeMeshEnabled;
@property (nonatomic, strong, nullable) NSNumber *AxsHomeBackdropGlassTestVolumeBlurRadiusOverride;
@property (nonatomic, strong, nullable) NSNumber *AxsHomeBackdropGlassTestVolumeRefractionStrengthOverride;
@property (nonatomic, strong, nullable) NSNumber *AxsHomeBackdropGlassTestVolumeRefractionHeightOverride;
@property (nonatomic, strong, nullable) UIColor *AxsHomeBackdropGlassTestVolumeGlassFillColorOverride;
@property (nonatomic, copy, nullable) NSArray<NSNumber *> *AxsHomeBackdropGlassTestVolumeBackdropColorMatrixOverride;
@end

/* Main-thread only; pass nil to select the compatibility NativeView adapter. */
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestVolumeSetRendererClass(Class _Nullable rendererClass);
typedef UIView * _Nullable (^AxsHomeBackdropGlassTestVolumeSourceViewProvider)(UIView *volumeRoot);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestVolumeSetSourceViewProvider(AxsHomeBackdropGlassTestVolumeSourceViewProvider _Nullable provider);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestVolumeInstallHooks(void);
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestVolumeRefreshAll(void);
FOUNDATION_EXPORT NSDictionary<NSString *, id> *AxsHomeBackdropGlassTestVolumeImplementationStatus(void);
NS_ASSUME_NONNULL_END

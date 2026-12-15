#import "AxsHomeBackdropGlassTestVolume.h"
#import "AxsHomeBackdropGlassTestKeyboardGlassView.h"

@interface AxsHomeBackdropGlassTestKeyboardGlassView (AxsHomeBackdropGlassTestVolumeRenderer) <AxsHomeBackdropGlassTestVolumeRenderer>
@end

@implementation AxsHomeBackdropGlassTestKeyboardGlassView (AxsHomeBackdropGlassTestVolumeRenderer)
+ (instancetype)AxsHomeBackdropGlassTestVolumeCreateWithFrame:(CGRect)frame {
    return [[self alloc] initWithFrame:frame];
}
- (void)AxsHomeBackdropGlassTestVolumeUpdateForHostView:(UIView *)host preferredStyle:(NSInteger)style sourceView:(UIView *)source {
    [self AxsHomeBackdropGlassTestKeyboard_updateForHostView:host preferredStyle:style sourceView:source];
}
- (BOOL)AxsHomeBackdropGlassTestVolumeNativeReady {
    UIView *content=self.AxsHomeBackdropGlassTestKeyboard_contentView;
    CALayer *source=self.AxsHomeBackdropGlassTestKeyboard_nativeSourceBackdrop;
    CALayer *material=self.AxsHomeBackdropGlassTestKeyboard_nativeInnerMaterial;
    id mesh=self.AxsHomeBackdropGlassTestKeyboard_cachedMeshTransform;
    return content && content.superview==self && self.AxsHomeBackdropGlassTestKeyboard_backdropLayer &&
        source && material && mesh && self.AxsHomeBackdropGlassTestKeyboard_foregroundView;
}
- (UIView *)AxsHomeBackdropGlassTestVolumeContentView { return self.AxsHomeBackdropGlassTestKeyboard_contentView; }
- (UIImageView *)AxsHomeBackdropGlassTestVolumeForegroundView { return self.AxsHomeBackdropGlassTestKeyboard_foregroundView; }
- (CALayer *)AxsHomeBackdropGlassTestVolumeBackdropLayer { return self.AxsHomeBackdropGlassTestKeyboard_backdropLayer; }
- (NSDictionary<NSString *,NSNumber *> *)AxsHomeBackdropGlassTestVolumeConfigurationNumbers {
    return @{};
}
- (void)setAxsHomeBackdropGlassTestVolumeConfigurationNumbers:(NSDictionary<NSString *,NSNumber *> *)configuration {
    if (![configuration isKindOfClass:NSDictionary.class]) return;
    NSNumber *blur=configuration[@"blurRadius"];
    NSNumber *strength=configuration[@"refractionStrength"];
    NSNumber *height=configuration[@"refractionEdgeDistance"];
    if ([blur isKindOfClass:NSNumber.class]) self.AxsHomeBackdropGlassTestKeyboard_blurRadiusOverride=blur;
    if ([strength isKindOfClass:NSNumber.class]) self.AxsHomeBackdropGlassTestKeyboard_refractionStrengthOverride=strength;
    if ([height isKindOfClass:NSNumber.class]) self.AxsHomeBackdropGlassTestKeyboard_refractionHeightOverride=height;
}
- (BOOL)AxsHomeBackdropGlassTestVolumeMeshEnabled { return self.AxsHomeBackdropGlassTestKeyboard_meshEnabled; }
- (void)setAxsHomeBackdropGlassTestVolumeMeshEnabled:(BOOL)value { self.AxsHomeBackdropGlassTestKeyboard_meshEnabled=value; }
- (NSNumber *)AxsHomeBackdropGlassTestVolumeBlurRadiusOverride { return self.AxsHomeBackdropGlassTestKeyboard_blurRadiusOverride; }
- (void)setAxsHomeBackdropGlassTestVolumeBlurRadiusOverride:(NSNumber *)value { self.AxsHomeBackdropGlassTestKeyboard_blurRadiusOverride=value; }
- (NSNumber *)AxsHomeBackdropGlassTestVolumeRefractionStrengthOverride { return self.AxsHomeBackdropGlassTestKeyboard_refractionStrengthOverride; }
- (void)setAxsHomeBackdropGlassTestVolumeRefractionStrengthOverride:(NSNumber *)value { self.AxsHomeBackdropGlassTestKeyboard_refractionStrengthOverride=value; }
- (NSNumber *)AxsHomeBackdropGlassTestVolumeRefractionHeightOverride { return self.AxsHomeBackdropGlassTestKeyboard_refractionHeightOverride; }
- (void)setAxsHomeBackdropGlassTestVolumeRefractionHeightOverride:(NSNumber *)value { self.AxsHomeBackdropGlassTestKeyboard_refractionHeightOverride=value; }
- (UIColor *)AxsHomeBackdropGlassTestVolumeGlassFillColorOverride { return self.AxsHomeBackdropGlassTestKeyboard_glassFillColorOverride; }
- (void)setAxsHomeBackdropGlassTestVolumeGlassFillColorOverride:(UIColor *)value { self.AxsHomeBackdropGlassTestKeyboard_glassFillColorOverride=value; }
- (NSArray<NSNumber *> *)AxsHomeBackdropGlassTestVolumeBackdropColorMatrixOverride { return self.AxsHomeBackdropGlassTestKeyboard_backdropColorMatrixOverride; }
- (void)setAxsHomeBackdropGlassTestVolumeBackdropColorMatrixOverride:(NSArray<NSNumber *> *)value { self.AxsHomeBackdropGlassTestKeyboard_backdropColorMatrixOverride=value; }
@end

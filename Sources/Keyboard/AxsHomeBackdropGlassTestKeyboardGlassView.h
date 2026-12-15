// Offline arm64e recovery. Original superclass and ivar layout, no runtime patching.
#ifndef AXSHOMEBACKDROPGLASSTESTKEYBOARD_GLASS_VIEW_H
#define AXSHOMEBACKDROPGLASSTESTKEYBOARD_GLASS_VIEW_H
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <dispatch/dispatch.h>
// Keyboard class_ro 0x70a48: 0x194,8,344,0; metadata audited independently.
__attribute__((visibility("hidden")))
@interface AxsHomeBackdropGlassTestKeyboardGlassView : UIView {
@private
    BOOL _AxsHomeBackdropGlassTestKeyboard_meshEnabled; // original +8, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_usesLockScreenCoverPreferences; // original +9, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_usesTabBarPreferences; // original +10, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_glassShellEnabled; // original +11, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_directionalBorderEnabled; // original +12, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_cachedShellPrepared; // original +13, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_cachedIsDark; // original +14, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_cachedUsesManualBackdrop; // original +15, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_cachedMeshEnabled; // original +16, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_cachedMeshUsesManualBackdrop; // original +17, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_outerRefractionIsDark; // original +18, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_cachedShellEnabled; // original +19, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_loggedBackdropUnavailable; // original +20, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_loggedMeshUnavailable; // original +21, 1 bytes
    BOOL _AxsHomeBackdropGlassTestKeyboard_loggedMeshApplyFailed; // original +22, 1 bytes
    UIView * _AxsHomeBackdropGlassTestKeyboard_contentView; // original +24, 8 bytes
    UIColor * _AxsHomeBackdropGlassTestKeyboard_glassFillColorOverride; // original +32, 8 bytes
    NSNumber * _AxsHomeBackdropGlassTestKeyboard_blurRadiusOverride; // original +40, 8 bytes
    NSNumber * _AxsHomeBackdropGlassTestKeyboard_refractionStrengthOverride; // original +48, 8 bytes
    NSNumber * _AxsHomeBackdropGlassTestKeyboard_refractionHeightOverride; // original +56, 8 bytes
    NSArray * _AxsHomeBackdropGlassTestKeyboard_backdropColorMatrixOverride; // original +64, 8 bytes
    UIImageView * _AxsHomeBackdropGlassTestKeyboard_manualBackdropView; // original +72, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_backdropLayer; // original +80, 8 bytes
    UIImageView * _AxsHomeBackdropGlassTestKeyboard_shadowView; // original +88, 8 bytes
    UIImageView * _AxsHomeBackdropGlassTestKeyboard_foregroundView; // original +96, 8 bytes
    CAGradientLayer * _AxsHomeBackdropGlassTestKeyboard_directionalBorderLayer; // original +104, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_directionalBorderMaskLayer; // original +112, 8 bytes
    double _AxsHomeBackdropGlassTestKeyboard_cachedCornerRadius; // original +120, 8 bytes
    NSInteger _AxsHomeBackdropGlassTestKeyboard_cachedStyle; // original +128, 8 bytes
    double _AxsHomeBackdropGlassTestKeyboard_cachedMeshCornerRadius; // original +136, 8 bytes
    id _AxsHomeBackdropGlassTestKeyboard_cachedMeshTransform; // original +144, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_outerRefractionBackdrop; // original +152, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_outerRefractionMask; // original +160, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeOuterContainer; // original +168, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeRingShadow; // original +176, 8 bytes
    CAShapeLayer * _AxsHomeBackdropGlassTestKeyboard_nativeRingShadowClip; // original +184, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeAmbientShadow; // original +192, 8 bytes
    CAShapeLayer * _AxsHomeBackdropGlassTestKeyboard_nativeAmbientShadowClip; // original +200, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeEdgeAttenuation; // original +208, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeEdgeAddition; // original +216, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeEdgeDarkening; // original +224, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeEdgeDarkMask; // original +232, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeEdgeDarkBackdrop; // original +240, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeEdgeAdditionImage; // original +248, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeInnerMaterial; // original +256, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeSourceBackdrop; // original +264, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeFillExtreme; // original +272, 8 bytes
    CALayer * _AxsHomeBackdropGlassTestKeyboard_nativeFillNormal; // original +280, 8 bytes
    double _AxsHomeBackdropGlassTestKeyboard_outerRefractionRadius; // original +288, 8 bytes
    double _AxsHomeBackdropGlassTestKeyboard_outerRefractionScale; // original +296, 8 bytes
    NSString * _AxsHomeBackdropGlassTestKeyboard_cachedFillColorSignature; // original +304, 8 bytes
    CGSize _AxsHomeBackdropGlassTestKeyboard_cachedMeshSize; // original +312, 16 bytes
    CGSize _AxsHomeBackdropGlassTestKeyboard_outerRefractionSize; // original +328, 16 bytes
}
@property (nonatomic, strong) UIView * AxsHomeBackdropGlassTestKeyboard_contentView;
@property (nonatomic, strong) UIImageView * AxsHomeBackdropGlassTestKeyboard_manualBackdropView;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_backdropLayer;
@property (nonatomic, strong) UIImageView * AxsHomeBackdropGlassTestKeyboard_shadowView;
@property (nonatomic, strong) UIImageView * AxsHomeBackdropGlassTestKeyboard_foregroundView;
@property (nonatomic, strong) CAGradientLayer * AxsHomeBackdropGlassTestKeyboard_directionalBorderLayer;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_directionalBorderMaskLayer;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_cachedShellPrepared;
@property (nonatomic) double AxsHomeBackdropGlassTestKeyboard_cachedCornerRadius;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_cachedIsDark;
@property (nonatomic) NSInteger AxsHomeBackdropGlassTestKeyboard_cachedStyle;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_cachedUsesManualBackdrop;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_cachedMeshEnabled;
@property (nonatomic) CGSize AxsHomeBackdropGlassTestKeyboard_cachedMeshSize;
@property (nonatomic) double AxsHomeBackdropGlassTestKeyboard_cachedMeshCornerRadius;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_cachedMeshUsesManualBackdrop;
@property (nonatomic, strong) id AxsHomeBackdropGlassTestKeyboard_cachedMeshTransform;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_outerRefractionBackdrop;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_outerRefractionMask;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeOuterContainer;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeRingShadow;
@property (nonatomic, strong) CAShapeLayer * AxsHomeBackdropGlassTestKeyboard_nativeRingShadowClip;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeAmbientShadow;
@property (nonatomic, strong) CAShapeLayer * AxsHomeBackdropGlassTestKeyboard_nativeAmbientShadowClip;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeEdgeAttenuation;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeEdgeAddition;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeEdgeDarkening;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeEdgeDarkMask;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeEdgeDarkBackdrop;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeEdgeAdditionImage;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeInnerMaterial;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeSourceBackdrop;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeFillExtreme;
@property (nonatomic, strong) CALayer * AxsHomeBackdropGlassTestKeyboard_nativeFillNormal;
@property (nonatomic) CGSize AxsHomeBackdropGlassTestKeyboard_outerRefractionSize;
@property (nonatomic) double AxsHomeBackdropGlassTestKeyboard_outerRefractionRadius;
@property (nonatomic) double AxsHomeBackdropGlassTestKeyboard_outerRefractionScale;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_outerRefractionIsDark;
@property (nonatomic, copy) NSString * AxsHomeBackdropGlassTestKeyboard_cachedFillColorSignature;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_cachedShellEnabled;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_loggedBackdropUnavailable;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_loggedMeshUnavailable;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_loggedMeshApplyFailed;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_meshEnabled;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_usesLockScreenCoverPreferences;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_usesTabBarPreferences;
@property (nonatomic, strong) UIColor * AxsHomeBackdropGlassTestKeyboard_glassFillColorOverride;
@property (nonatomic, strong) NSNumber * AxsHomeBackdropGlassTestKeyboard_blurRadiusOverride;
@property (nonatomic, strong) NSNumber * AxsHomeBackdropGlassTestKeyboard_refractionStrengthOverride;
@property (nonatomic, strong) NSNumber * AxsHomeBackdropGlassTestKeyboard_refractionHeightOverride;
@property (nonatomic, copy) NSArray * AxsHomeBackdropGlassTestKeyboard_backdropColorMatrixOverride;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_glassShellEnabled;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestKeyboard_directionalBorderEnabled;
- (UIColor *)AxsHomeBackdropGlassTestKeyboard_cc_currentGlassFillColor;
- (NSInteger)AxsHomeBackdropGlassTestKeyboard_cc_preferenceScope;
- (void)AxsHomeBackdropGlassTestKeyboard_cc_applyBackdropBlurRadius;
- (void)AxsHomeBackdropGlassTestKeyboard_cc_applyGlassRefractionStrength;
- (void)AxsHomeBackdropGlassTestKeyboard_cc_applyGlassFillAppearance;
- (void)AxsHomeBackdropGlassTestKeyboard_cc_updateDirectionalLensBorderForBounds:(CGRect)bounds cornerRadius:(double)radius cornerCurve:(NSString *)curve maskedCorners:(NSUInteger)corners isDark:(BOOL)dark;
- (void)AxsHomeBackdropGlassTestKeyboard_cc_updateNativeOuterRefraction:(BOOL)enabled bounds:(CGRect)bounds radius:(double)radius;
- (void)AxsHomeBackdropGlassTestKeyboard_cc_installBackdropFiltersForStyle:(NSInteger)style;
- (void)AxsHomeBackdropGlassTestKeyboard_updateForHostView:(UIView *)host;
- (void)AxsHomeBackdropGlassTestKeyboard_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style;
- (void)AxsHomeBackdropGlassTestKeyboard_updateForHostView:(UIView *)host preferredStyle:(NSInteger)style sourceView:(UIView *)source;
@end

// Real implementations are included in the companion .m; no project-VA extern remains.
extern double AxsHomeBackdropGlassTestKeyboard_VA_11190(NSString *key, double fallback);
extern id AxsHomeBackdropGlassTestKeyboard_VA_1186c(double width,double height,double radius,double strength,double edge,double outer,NSInteger resolution,BOOL native);
#endif

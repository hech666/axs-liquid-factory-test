// Independent UIKit renderer for the rh20 tab-bar port.
// This is an app-owned composition built from public UIKit/QuartzCore APIs;
// it does not load the recovered bundle, private CA filters, or binary assets.
#import "AxsHomeBackdropGlassTestTabBarDependencies.h"
#import "AxsHomeBackdropGlassTestKeyboardGlassView.h"
#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import <QuartzCore/QuartzCore.h>
#import <math.h>

#if !__has_feature(objc_arc)
#error AxsHomeBackdropGlassTestTabBarView requires ARC
#endif

static NSString * const AxsHomeBackdropGlassTestTabBarRenderErrorDomain =
    @"AxsHomeBackdropGlassTestTabBarRenderer";

typedef NS_ENUM(NSInteger, AxsHomeBackdropGlassTestTabBarRenderErrorCode) {
    AxsHomeBackdropGlassTestTabBarRenderErrorWrongThread = 1,
    AxsHomeBackdropGlassTestTabBarRenderErrorNoController = 2,
    AxsHomeBackdropGlassTestTabBarRenderErrorInvalidBounds = 3,
    AxsHomeBackdropGlassTestTabBarRenderErrorInvalidPlatter = 4,
    AxsHomeBackdropGlassTestTabBarRenderErrorIncompleteComposition = 5,
};

static BOOL AxsHomeBackdropGlassTestTabBarFiniteRect(CGRect rect) {
    return isfinite(rect.origin.x) && isfinite(rect.origin.y) &&
        isfinite(rect.size.width) && isfinite(rect.size.height);
}

static CGFloat AxsHomeBackdropGlassTestTabBarClamp(CGFloat value, CGFloat low, CGFloat high) {
    if (!isfinite(value)) return low;
    return MIN(MAX(value, low), high);
}

static UIBezierPath *AxsHomeBackdropGlassTestTabBarPillPath(CGRect rect, CGFloat radius) {
    if (CGRectIsEmpty(rect) || !AxsHomeBackdropGlassTestTabBarFiniteRect(rect))
        return [UIBezierPath bezierPath];
    return [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:
            MIN(MAX(0.0, radius), MIN(CGRectGetWidth(rect), CGRectGetHeight(rect)) * 0.5)];
}

@interface AxsHomeBackdropGlassTestTabBarView ()
@property (nonatomic, weak) UITabBarController *AxsHomeBackdropGlassTestTabBarController;
@property (nonatomic, strong) UIVisualEffectView *AxsHomeBackdropGlassTestTabBarBackdrop;
@property (nonatomic, strong) UIView *AxsHomeBackdropGlassTestTabBarChrome;
@property (nonatomic, strong) AxsHomeBackdropGlassTestKeyboardGlassView *AxsHomeBackdropGlassTestTabBarOpticalRenderer;
@property (nonatomic, strong) CAGradientLayer *AxsHomeBackdropGlassTestTabBarShellGradient;
@property (nonatomic, strong) CAShapeLayer *AxsHomeBackdropGlassTestTabBarShellMask;
@property (nonatomic, strong) CAShapeLayer *AxsHomeBackdropGlassTestTabBarRim;
@property (nonatomic, strong) CAGradientLayer *AxsHomeBackdropGlassTestTabBarPocketFill;
@property (nonatomic, strong) CAShapeLayer *AxsHomeBackdropGlassTestTabBarPocketMask;
@property (nonatomic, strong) CAShapeLayer *AxsHomeBackdropGlassTestTabBarPocketRim;
@property (nonatomic, strong) CAGradientLayer *AxsHomeBackdropGlassTestTabBarLensFill;
@property (nonatomic, strong) CAShapeLayer *AxsHomeBackdropGlassTestTabBarLensMask;
@property (nonatomic, strong) CAShapeLayer *AxsHomeBackdropGlassTestTabBarLensRim;
@property (nonatomic, copy) NSArray<UIView *> *AxsHomeBackdropGlassTestTabBarControls;
@property (nonatomic) CGRect AxsHomeBackdropGlassTestTabBarPlatterFrame;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestTabBarHasExplicitPlatter;
@property (nonatomic) NSInteger AxsHomeBackdropGlassTestTabBarHighlightedIndex;
@property (nonatomic) CGFloat AxsHomeBackdropGlassTestTabBarAnchor;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestTabBarDragging;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestTabBarHasTrackingLocation;
@property (nonatomic) CGPoint AxsHomeBackdropGlassTestTabBarTrackingLocation;
@property (nonatomic) CGPoint AxsHomeBackdropGlassTestTabBarInitialLocation;
@property (nonatomic) BOOL AxsHomeBackdropGlassTestTabBarCompositionReady;
@property (nonatomic, strong) NSError *AxsHomeBackdropGlassTestTabBarSetupError;
@end

@implementation AxsHomeBackdropGlassTestTabBarView

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _AxsHomeBackdropGlassTestTabBarControls = @[];
        _AxsHomeBackdropGlassTestTabBarHighlightedIndex = NSNotFound;
        _AxsHomeBackdropGlassTestTabBarAnchor = 0.5;
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.clipsToBounds = NO;
        self.accessibilityElementsHidden = NO;
        self.isAccessibilityElement = NO;
        self.userInteractionEnabled = YES; // hit/point tests only admit our controls below.

        // systemUltraThinMaterial gives a real, live backdrop rather than a
        // screenshot/fake blur; the shape, tint and lens remain app-owned.
        UIBlurEffect *effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
        _AxsHomeBackdropGlassTestTabBarBackdrop = [[UIVisualEffectView alloc] initWithEffect:effect];
        _AxsHomeBackdropGlassTestTabBarBackdrop.userInteractionEnabled = NO;
        _AxsHomeBackdropGlassTestTabBarBackdrop.accessibilityElementsHidden = YES;
        _AxsHomeBackdropGlassTestTabBarBackdrop.isAccessibilityElement = NO;
        _AxsHomeBackdropGlassTestTabBarBackdrop.backgroundColor = UIColor.clearColor;
        _AxsHomeBackdropGlassTestTabBarBackdrop.clipsToBounds = YES;
        [self addSubview:_AxsHomeBackdropGlassTestTabBarBackdrop];

        _AxsHomeBackdropGlassTestTabBarChrome = [[UIView alloc] initWithFrame:CGRectZero];
        _AxsHomeBackdropGlassTestTabBarChrome.userInteractionEnabled = NO;
        _AxsHomeBackdropGlassTestTabBarChrome.accessibilityElementsHidden = YES;
        _AxsHomeBackdropGlassTestTabBarChrome.isAccessibilityElement = NO;
        _AxsHomeBackdropGlassTestTabBarChrome.backgroundColor = UIColor.clearColor;
        _AxsHomeBackdropGlassTestTabBarChrome.opaque = NO;
        [self addSubview:_AxsHomeBackdropGlassTestTabBarChrome];

        CALayer *chromeLayer = _AxsHomeBackdropGlassTestTabBarChrome.layer;
        chromeLayer.shadowColor = UIColor.blackColor.CGColor;
        chromeLayer.shadowOpacity = 0.16;
        chromeLayer.shadowRadius = 8.0;
        chromeLayer.shadowOffset = CGSizeMake(0.0, 3.0);
        chromeLayer.masksToBounds = NO;

        _AxsHomeBackdropGlassTestTabBarShellGradient = [CAGradientLayer layer];
        _AxsHomeBackdropGlassTestTabBarShellGradient.startPoint = CGPointMake(0.5, 0.0);
        _AxsHomeBackdropGlassTestTabBarShellGradient.endPoint = CGPointMake(0.5, 1.0);
        _AxsHomeBackdropGlassTestTabBarShellMask = [CAShapeLayer layer];
        _AxsHomeBackdropGlassTestTabBarShellGradient.mask = _AxsHomeBackdropGlassTestTabBarShellMask;
        [chromeLayer addSublayer:_AxsHomeBackdropGlassTestTabBarShellGradient];

        _AxsHomeBackdropGlassTestTabBarRim = [CAShapeLayer layer];
        _AxsHomeBackdropGlassTestTabBarRim.fillColor = UIColor.clearColor.CGColor;
        _AxsHomeBackdropGlassTestTabBarRim.lineWidth = 0.8;
        [chromeLayer addSublayer:_AxsHomeBackdropGlassTestTabBarRim];

        _AxsHomeBackdropGlassTestTabBarPocketFill = [CAGradientLayer layer];
        _AxsHomeBackdropGlassTestTabBarPocketFill.startPoint = CGPointMake(0.5, 0.0);
        _AxsHomeBackdropGlassTestTabBarPocketFill.endPoint = CGPointMake(0.5, 1.0);
        _AxsHomeBackdropGlassTestTabBarPocketMask = [CAShapeLayer layer];
        _AxsHomeBackdropGlassTestTabBarPocketFill.mask = _AxsHomeBackdropGlassTestTabBarPocketMask;
        [chromeLayer addSublayer:_AxsHomeBackdropGlassTestTabBarPocketFill];

        _AxsHomeBackdropGlassTestTabBarPocketRim = [CAShapeLayer layer];
        _AxsHomeBackdropGlassTestTabBarPocketRim.fillColor = UIColor.clearColor.CGColor;
        _AxsHomeBackdropGlassTestTabBarPocketRim.lineWidth = 0.7;
        [chromeLayer addSublayer:_AxsHomeBackdropGlassTestTabBarPocketRim];

        _AxsHomeBackdropGlassTestTabBarLensFill = [CAGradientLayer layer];
        _AxsHomeBackdropGlassTestTabBarLensFill.startPoint = CGPointMake(0.5, 0.0);
        _AxsHomeBackdropGlassTestTabBarLensFill.endPoint = CGPointMake(0.5, 1.0);
        _AxsHomeBackdropGlassTestTabBarLensMask = [CAShapeLayer layer];
        _AxsHomeBackdropGlassTestTabBarLensFill.mask = _AxsHomeBackdropGlassTestTabBarLensMask;
        [chromeLayer addSublayer:_AxsHomeBackdropGlassTestTabBarLensFill];

        _AxsHomeBackdropGlassTestTabBarLensRim = [CAShapeLayer layer];
        _AxsHomeBackdropGlassTestTabBarLensRim.fillColor = UIColor.clearColor.CGColor;
        _AxsHomeBackdropGlassTestTabBarLensRim.lineWidth = 0.8;
        [chromeLayer addSublayer:_AxsHomeBackdropGlassTestTabBarLensRim];

        _AxsHomeBackdropGlassTestTabBarCompositionReady = YES;
        [self AxsHomeBackdropGlassTestTabBarUpdatePalette];
        [self AxsHomeBackdropGlassTestTabBarSetDefaultPlatterIfNeeded];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    // Call the superclass designated initializer so strict ObjC diagnostics stay
    // enabled; this renderer is intentionally programmatic-only.
    self = [super initWithCoder:coder];
    @throw [NSException exceptionWithName:NSInternalInconsistencyException
                                   reason:@"AxsHomeBackdropGlassTestTabBarView is created programmatically"
                                 userInfo:nil];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if (@available(iOS 13.0, *)) {
        if (!previousTraitCollection ||
            [self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
            [self AxsHomeBackdropGlassTestTabBarUpdatePalette];
            [self setNeedsLayout];
        }
    }
}

- (void)AxsHomeBackdropGlassTestTabBarUpdatePalette {
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    UIColor *shellTop = [UIColor colorWithWhite:1.0 alpha:(dark ? 0.20 : 0.42)];
    UIColor *shellMiddle = [UIColor colorWithWhite:1.0 alpha:(dark ? 0.08 : 0.16)];
    UIColor *shellBottom = [UIColor colorWithWhite:(dark ? 0.90 : 1.0) alpha:(dark ? 0.10 : 0.25)];
    _AxsHomeBackdropGlassTestTabBarShellGradient.colors = @[
        (id)shellTop.CGColor, (id)shellMiddle.CGColor, (id)shellBottom.CGColor];
    _AxsHomeBackdropGlassTestTabBarRim.strokeColor =
        [UIColor colorWithWhite:1.0 alpha:(dark ? 0.35 : 0.72)].CGColor;

    UIColor *pocketTop = [UIColor colorWithWhite:(dark ? 0.0 : 0.12) alpha:(dark ? 0.18 : 0.10)];
    UIColor *pocketBottom = [UIColor colorWithWhite:(dark ? 0.0 : 0.0) alpha:(dark ? 0.11 : 0.06)];
    _AxsHomeBackdropGlassTestTabBarPocketFill.colors = @[
        (id)pocketTop.CGColor, (id)pocketBottom.CGColor];
    _AxsHomeBackdropGlassTestTabBarPocketRim.strokeColor =
        [UIColor colorWithWhite:1.0 alpha:(dark ? 0.19 : 0.30)].CGColor;

    UIColor *lensTop = [UIColor colorWithWhite:1.0 alpha:(dark ? 0.42 : 0.64)];
    UIColor *lensMid = [UIColor colorWithWhite:1.0 alpha:(dark ? 0.17 : 0.30)];
    UIColor *lensBottom = [UIColor colorWithWhite:(dark ? 0.92 : 1.0) alpha:(dark ? 0.12 : 0.20)];
    _AxsHomeBackdropGlassTestTabBarLensFill.colors = @[
        (id)lensTop.CGColor, (id)lensMid.CGColor, (id)lensBottom.CGColor];
    _AxsHomeBackdropGlassTestTabBarLensRim.strokeColor =
        [UIColor colorWithWhite:1.0 alpha:(dark ? 0.48 : 0.72)].CGColor;
    _AxsHomeBackdropGlassTestTabBarChrome.layer.shadowColor = UIColor.blackColor.CGColor;
    _AxsHomeBackdropGlassTestTabBarChrome.layer.shadowOpacity = dark ? 0.28 : 0.13;
}

- (void)AxsHomeBackdropGlassTestTabBarSetDefaultPlatterIfNeeded {
    if (_AxsHomeBackdropGlassTestTabBarHasExplicitPlatter) return;
    CGRect bounds = CGRectMake(0.0, 0.0, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds));
    if (!AxsHomeBackdropGlassTestTabBarFiniteRect(bounds) || CGRectIsEmpty(bounds)) {
        _AxsHomeBackdropGlassTestTabBarPlatterFrame = CGRectZero;
        return;
    }
    BOOL compact = CGRectGetHeight(bounds) < 60.0;
    CGFloat height = MIN(CGRectGetHeight(bounds), compact ? 44.0 : 62.0);
    CGFloat width = MIN(CGRectGetWidth(bounds), MAX(compact ? 176.0 : 208.0,
                                                     CGRectGetWidth(bounds) - 32.0));
    _AxsHomeBackdropGlassTestTabBarPlatterFrame = CGRectMake(
        (CGRectGetWidth(bounds) - width) * 0.5,
        (CGRectGetHeight(bounds) - height) * 0.5, width, height);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self AxsHomeBackdropGlassTestTabBarSetDefaultPlatterIfNeeded];
    CGRect bounds = CGRectMake(0.0, 0.0, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds));
    CGRect platter = _AxsHomeBackdropGlassTestTabBarPlatterFrame;
    if (!AxsHomeBackdropGlassTestTabBarFiniteRect(bounds) || !AxsHomeBackdropGlassTestTabBarFiniteRect(platter))
        return;

    CGFloat width = CGRectGetWidth(bounds), height = CGRectGetHeight(bounds);
    CGFloat corner = MIN(CGRectGetHeight(platter) * 0.5, CGRectGetWidth(platter) * 0.5);
    CGFloat scale = self.window.screen.scale ?: UIScreen.mainScreen.scale;
    CGFloat pixel = scale > 0.0 ? 1.0 / scale : 1.0;
    CGRect inner = CGRectInset(platter, pixel, pixel);
    CGFloat innerCorner = MAX(0.0, corner - pixel);

    _AxsHomeBackdropGlassTestTabBarBackdrop.frame = platter;
    _AxsHomeBackdropGlassTestTabBarBackdrop.layer.cornerRadius = corner;
    _AxsHomeBackdropGlassTestTabBarBackdrop.layer.masksToBounds = YES;
    _AxsHomeBackdropGlassTestTabBarChrome.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarChrome.layer.bounds = bounds;
    _AxsHomeBackdropGlassTestTabBarChrome.layer.position = CGPointMake(width * 0.5, height * 0.5);
    _AxsHomeBackdropGlassTestTabBarChrome.layer.shadowPath =
        [AxsHomeBackdropGlassTestTabBarPillPath(platter, corner) CGPath];

    _AxsHomeBackdropGlassTestTabBarShellGradient.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarShellMask.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarShellMask.path =
        [AxsHomeBackdropGlassTestTabBarPillPath(platter, corner) CGPath];
    _AxsHomeBackdropGlassTestTabBarRim.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarRim.path =
        [AxsHomeBackdropGlassTestTabBarPillPath(inner, innerCorner) CGPath];

    _AxsHomeBackdropGlassTestTabBarPocketFill.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarPocketMask.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarPocketRim.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarLensFill.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarLensMask.frame = bounds;
    _AxsHomeBackdropGlassTestTabBarLensRim.frame = bounds;
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:NO];
}

- (void)AxsHomeBackdropGlassTestTabBarSetController:(UITabBarController *)controller {
    if (![NSThread isMainThread]) {
        _AxsHomeBackdropGlassTestTabBarSetupError = [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorWrongThread
            userInfo:@{NSLocalizedDescriptionKey:@"Tab bar renderer mutation requires the main thread."}];
        return;
    }
    if (_AxsHomeBackdropGlassTestTabBarController != controller) {
        _AxsHomeBackdropGlassTestTabBarController = controller;
        _AxsHomeBackdropGlassTestTabBarHighlightedIndex = NSNotFound;
        _AxsHomeBackdropGlassTestTabBarHasTrackingLocation = NO;
        _AxsHomeBackdropGlassTestTabBarAnchor = 0.5;
    }
    [self AxsHomeBackdropGlassTestTabBarSetDefaultPlatterIfNeeded];
    [self setNeedsLayout];
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:NO];
}

- (id)AxsHomeBackdropGlassTestTabBarRenderError {
    if (![NSThread isMainThread])
        return [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorWrongThread
            userInfo:@{NSLocalizedDescriptionKey:@"Render readiness can only be inspected on the main thread."}];
    if (_AxsHomeBackdropGlassTestTabBarSetupError) return _AxsHomeBackdropGlassTestTabBarSetupError;
    if (!_AxsHomeBackdropGlassTestTabBarController)
        return [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorNoController
            userInfo:@{NSLocalizedDescriptionKey:@"No UITabBarController has been assigned to the renderer."}];
    CGSize size = self.bounds.size;
    if (!isfinite(size.width) || !isfinite(size.height) || size.width <= 1.0 || size.height <= 1.0)
        return [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorInvalidBounds
            userInfo:@{NSLocalizedDescriptionKey:@"The renderer needs finite, non-zero tab-bar bounds."}];
    CGRect platter = _AxsHomeBackdropGlassTestTabBarPlatterFrame;
    if (!AxsHomeBackdropGlassTestTabBarFiniteRect(platter) || CGRectIsEmpty(platter) ||
        CGRectGetWidth(platter) < 1.0 || CGRectGetHeight(platter) < 1.0)
        return [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorInvalidPlatter
            userInfo:@{NSLocalizedDescriptionKey:@"The glass platter has no valid finite geometry."}];
    BOOL built = _AxsHomeBackdropGlassTestTabBarCompositionReady &&
        _AxsHomeBackdropGlassTestTabBarBackdrop.superview == self &&
        _AxsHomeBackdropGlassTestTabBarChrome.superview == self &&
        _AxsHomeBackdropGlassTestTabBarBackdrop.effect != nil &&
        _AxsHomeBackdropGlassTestTabBarShellGradient.mask == _AxsHomeBackdropGlassTestTabBarShellMask &&
        _AxsHomeBackdropGlassTestTabBarLensFill.mask == _AxsHomeBackdropGlassTestTabBarLensMask &&
        _AxsHomeBackdropGlassTestTabBarChrome.layer.sublayers.count >= 7;
    if (!built)
        return [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorIncompleteComposition
            userInfo:@{NSLocalizedDescriptionKey:@"The UIKit material or glass-layer composition is incomplete."}];
    // This is a strict structural/configuration check. UIKit does not expose a
    // public first-frame/compositor-pixel readiness signal for UIBlurEffectView.
    return nil;
}

- (void)AxsHomeBackdropGlassTestTabBarSynchronize {
    if (![NSThread isMainThread]) {
        _AxsHomeBackdropGlassTestTabBarSetupError = [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorWrongThread
            userInfo:@{NSLocalizedDescriptionKey:@"Tab bar renderer synchronization requires the main thread."}];
        return;
    }
    [self AxsHomeBackdropGlassTestTabBarSetDefaultPlatterIfNeeded];
    [self setNeedsLayout];
    [self layoutIfNeeded];
    [self AxsHomeBackdropGlassTestTabBarUpdatePalette];
    if (_AxsHomeBackdropGlassTestTabBarHighlightedIndex == NSNotFound)
        [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:NO];
}

- (void)AxsHomeBackdropGlassTestTabBarSetContentControls:(NSArray<UIView *> *)controls {
    if (![NSThread isMainThread]) {
        _AxsHomeBackdropGlassTestTabBarSetupError = [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorWrongThread
            userInfo:@{NSLocalizedDescriptionKey:@"Content controls must be attached on the main thread."}];
        return;
    }
    NSMutableArray<UIView *> *valid = [NSMutableArray arrayWithCapacity:controls.count];
    for (id candidate in controls) if ([candidate isKindOfClass:UIView.class]) [valid addObject:candidate];
    NSSet<UIView *> *next = [NSSet setWithArray:valid];
    for (UIView *old in _AxsHomeBackdropGlassTestTabBarControls)
        if (![next containsObject:old]) [old removeFromSuperview];
    _AxsHomeBackdropGlassTestTabBarControls = [valid copy];
    for (UIView *control in _AxsHomeBackdropGlassTestTabBarControls) {
        if (control.superview != self) [self addSubview:control];
        [self bringSubviewToFront:control];
    }
    [self setNeedsLayout];
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:NO];
}

- (void)AxsHomeBackdropGlassTestTabBarSetPlatterFrame:(CGRect)frame {
    if (![NSThread isMainThread]) {
        _AxsHomeBackdropGlassTestTabBarSetupError = [NSError errorWithDomain:AxsHomeBackdropGlassTestTabBarRenderErrorDomain
            code:AxsHomeBackdropGlassTestTabBarRenderErrorWrongThread
            userInfo:@{NSLocalizedDescriptionKey:@"Platter geometry must be set on the main thread."}];
        return;
    }
    _AxsHomeBackdropGlassTestTabBarHasExplicitPlatter = YES;
    CGRect bounds = CGRectMake(0.0, 0.0, CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds));
    if (!AxsHomeBackdropGlassTestTabBarFiniteRect(frame) || CGRectIsEmpty(frame) ||
        !AxsHomeBackdropGlassTestTabBarFiniteRect(bounds) || CGRectIsEmpty(bounds)) {
        _AxsHomeBackdropGlassTestTabBarPlatterFrame = CGRectZero;
        [self setNeedsLayout];
        return;
    }
    CGRect clipped = CGRectIntersection(frame, bounds);
    if (CGRectIsNull(clipped) || CGRectIsEmpty(clipped)) {
        _AxsHomeBackdropGlassTestTabBarPlatterFrame = CGRectZero;
        [self setNeedsLayout];
        return;
    }
    // Keep one physical pixel of breathing room from the host bounds when it fits.
    CGFloat scale = self.window.screen.scale ?: UIScreen.mainScreen.scale;
    CGFloat inset = scale > 0.0 ? MIN(0.5 / scale, MIN(CGRectGetWidth(clipped), CGRectGetHeight(clipped)) * 0.1) : 0.0;
    _AxsHomeBackdropGlassTestTabBarPlatterFrame = CGRectInset(clipped, inset, inset);
    [self setNeedsLayout];
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:NO];
}

- (void)AxsHomeBackdropGlassTestTabBarSetHighlightedIndex:(NSInteger)index
                                                   anchor:(CGFloat)anchor
                                                  dragging:(BOOL)dragging
                                                  animated:(BOOL)animated {
    if (![NSThread isMainThread]) return;
    NSUInteger count = _AxsHomeBackdropGlassTestTabBarControls.count;
    if (index < 0 || (count && (NSUInteger)index >= count)) index = NSNotFound;
    _AxsHomeBackdropGlassTestTabBarHighlightedIndex = index;
    _AxsHomeBackdropGlassTestTabBarAnchor = AxsHomeBackdropGlassTestTabBarClamp(anchor, 0.0, 1.0);
    _AxsHomeBackdropGlassTestTabBarDragging = dragging;
    if (!dragging) _AxsHomeBackdropGlassTestTabBarHasTrackingLocation = NO;
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:animated && !dragging];
}

- (void)AxsHomeBackdropGlassTestTabBarSetTrackingLocation:(CGPoint)location initialLocation:(CGPoint)initialLocation {
    if (![NSThread isMainThread] || !isfinite(location.x) || !isfinite(location.y) ||
        !isfinite(initialLocation.x) || !isfinite(initialLocation.y)) return;
    _AxsHomeBackdropGlassTestTabBarTrackingLocation = location;
    _AxsHomeBackdropGlassTestTabBarInitialLocation = initialLocation;
    _AxsHomeBackdropGlassTestTabBarHasTrackingLocation = YES;
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:NO];
}

- (void)AxsHomeBackdropGlassTestTabBarResetHighlightAnimated:(BOOL)animated {
    if (![NSThread isMainThread]) return;
    _AxsHomeBackdropGlassTestTabBarHighlightedIndex = NSNotFound;
    _AxsHomeBackdropGlassTestTabBarAnchor = 0.5;
    _AxsHomeBackdropGlassTestTabBarDragging = NO;
    _AxsHomeBackdropGlassTestTabBarHasTrackingLocation = NO;
    [self AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:animated];
}

- (void)AxsHomeBackdropGlassTestTabBarUpdateIndicatorAnimated:(BOOL)animated {
    if (!_AxsHomeBackdropGlassTestTabBarCompositionReady) return;
    CGRect platter = _AxsHomeBackdropGlassTestTabBarPlatterFrame;
    NSInteger index = _AxsHomeBackdropGlassTestTabBarHighlightedIndex;
    BOOL transient = index != NSNotFound;
    if (!transient) {
        NSUInteger selected = _AxsHomeBackdropGlassTestTabBarController.selectedIndex;
        if (selected < _AxsHomeBackdropGlassTestTabBarControls.count) index = (NSInteger)selected;
    }
    CGRect item = CGRectZero;
    if (index >= 0 && (NSUInteger)index < _AxsHomeBackdropGlassTestTabBarControls.count)
        item = _AxsHomeBackdropGlassTestTabBarControls[(NSUInteger)index].frame;
    if (CGRectIsEmpty(platter) || CGRectIsEmpty(item) || !AxsHomeBackdropGlassTestTabBarFiniteRect(item)) {
        _AxsHomeBackdropGlassTestTabBarPocketFill.hidden = YES;
        _AxsHomeBackdropGlassTestTabBarPocketRim.hidden = YES;
        _AxsHomeBackdropGlassTestTabBarLensFill.hidden = YES;
        _AxsHomeBackdropGlassTestTabBarLensRim.hidden = YES;
        return;
    }

    CGFloat platterHeight = CGRectGetHeight(platter);
    CGFloat itemWidth = CGRectGetWidth(item);
    CGFloat lensHeight = MIN(platterHeight - 5.0, platterHeight < 52.0 ? 34.0 : 42.0);
    lensHeight = MAX(22.0, lensHeight);
    CGFloat lensWidth = MIN(MAX(44.0, itemWidth * 0.72), MAX(32.0, CGRectGetWidth(platter) - 12.0));
    CGFloat centerX;
    if (_AxsHomeBackdropGlassTestTabBarDragging && _AxsHomeBackdropGlassTestTabBarHasTrackingLocation) {
        CGFloat dx = _AxsHomeBackdropGlassTestTabBarTrackingLocation.x - _AxsHomeBackdropGlassTestTabBarInitialLocation.x;
        lensWidth = MIN(CGRectGetWidth(platter) - 8.0, lensWidth + MIN(16.0, fabs(dx) * 0.10));
        centerX = _AxsHomeBackdropGlassTestTabBarTrackingLocation.x;
    } else {
        CGFloat fraction = transient ? _AxsHomeBackdropGlassTestTabBarAnchor : 0.5;
        centerX = CGRectGetMinX(item) + itemWidth * AxsHomeBackdropGlassTestTabBarClamp(fraction, 0.0, 1.0);
    }
    lensWidth = MAX(24.0, MIN(lensWidth, CGRectGetWidth(platter) - 4.0));
    centerX = AxsHomeBackdropGlassTestTabBarClamp(centerX,
        CGRectGetMinX(platter) + lensWidth * 0.5 + 2.0,
        CGRectGetMaxX(platter) - lensWidth * 0.5 - 2.0);
    CGFloat centerY = CGRectGetMidY(platter);
    CGRect lens = CGRectMake(centerX - lensWidth * 0.5, centerY - lensHeight * 0.5, lensWidth, lensHeight);
    CGFloat pocketExpansion = 3.0;
    CGRect pocket = CGRectInset(lens, -pocketExpansion, -pocketExpansion);
    pocket = CGRectIntersection(pocket, platter);
    CGFloat radius = lensHeight * 0.5;
    CGFloat pocketRadius = CGRectGetHeight(pocket) * 0.5;
    CGFloat scale = self.window.screen.scale ?: UIScreen.mainScreen.scale;
    CGFloat pixel = scale > 0.0 ? 1.0 / scale : 1.0;
    CGRect lensRimRect = CGRectInset(lens, pixel * 0.5, pixel * 0.5);
    CGRect pocketRimRect = CGRectInset(pocket, pixel * 0.5, pixel * 0.5);

    [CATransaction begin];
    [CATransaction setDisableActions:!animated];
    if (animated) {
        [CATransaction setAnimationDuration:0.20];
        [CATransaction setAnimationTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];
    }
    _AxsHomeBackdropGlassTestTabBarPocketFill.hidden = NO;
    _AxsHomeBackdropGlassTestTabBarPocketRim.hidden = NO;
    _AxsHomeBackdropGlassTestTabBarLensFill.hidden = NO;
    _AxsHomeBackdropGlassTestTabBarLensRim.hidden = NO;
    _AxsHomeBackdropGlassTestTabBarPocketMask.path =
        [AxsHomeBackdropGlassTestTabBarPillPath(pocket, pocketRadius) CGPath];
    _AxsHomeBackdropGlassTestTabBarPocketRim.path =
        [AxsHomeBackdropGlassTestTabBarPillPath(pocketRimRect, MAX(0.0, pocketRadius - pixel * 0.5)) CGPath];
    _AxsHomeBackdropGlassTestTabBarLensMask.path =
        [AxsHomeBackdropGlassTestTabBarPillPath(lens, radius) CGPath];
    _AxsHomeBackdropGlassTestTabBarLensRim.path =
        [AxsHomeBackdropGlassTestTabBarPillPath(lensRimRect, MAX(0.0, radius - pixel * 0.5)) CGPath];
    _AxsHomeBackdropGlassTestTabBarLensRim.shadowColor = UIColor.whiteColor.CGColor;
    _AxsHomeBackdropGlassTestTabBarLensRim.shadowOpacity = 0.20;
    _AxsHomeBackdropGlassTestTabBarLensRim.shadowRadius = 2.0;
    _AxsHomeBackdropGlassTestTabBarLensRim.shadowOffset = CGSizeMake(0.0, 1.0);
    [CATransaction commit];
}

- (UIView *)AxsHomeBackdropGlassTestTabBarControlAtPoint:(CGPoint)point event:(UIEvent *)event {
    if (self.hidden || self.alpha < 0.01 || !self.userInteractionEnabled) return nil;
    for (UIView *control in _AxsHomeBackdropGlassTestTabBarControls.reverseObjectEnumerator) {
        if (control.hidden || control.alpha < 0.01 || !control.userInteractionEnabled ||
            !CGRectContainsPoint(control.frame, point)) continue;
        CGPoint local = [control convertPoint:point fromView:self];
        UIView *hit = [control hitTest:local withEvent:event];
        if (hit && hit != self) return hit;
    }
    return nil;
}

// Decorative glass is deliberately transparent to UIKit hit testing. Only an
// actual tab content control can be reported; the Host owns bar-level routing.
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return [self AxsHomeBackdropGlassTestTabBarControlAtPoint:point event:event] != nil;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    return [self AxsHomeBackdropGlassTestTabBarControlAtPoint:point event:event];
}

@end

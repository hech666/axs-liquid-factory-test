#import "AxsHomeBackdropGlassTestTabBarDependencies.h"
#import "AxsHomeBackdropGlassTestAdditionsConfig.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

void AxsHomeBackdropGlassTestTabBarActivateIndex(UITabBarController *controller,NSInteger index);

/* 0x3c5cc and constant selector array 0x6ddc8, in original order. */
static UIControl *AxsHomeBackdropGlassTestTabBarNativeControl(UITabBarItem *item) {
    for (NSString *name in @[@"_tabBarButton",@"view",@"_view"]) {
        SEL selector=NSSelectorFromString(name);
        if (![item respondsToSelector:selector]) continue;
        NSMethodSignature *signature=[item methodSignatureForSelector:selector];
        const char *type=signature.methodReturnType;
        if (!signature || signature.numberOfArguments!=2 || signature.methodReturnLength!=sizeof(id) || !type || type[0]!='@') continue;
        id value=((id(*)(id,SEL))objc_msgSend)(item,selector);
        if ([value isKindOfClass:UIControl.class]) return value;
    }
    return nil;
}
static UIView *AxsHomeBackdropGlassTestTabBarFirstDescendant(UIView *root,Class target,NSUInteger depth) {
    if (!root || !depth) return nil;
    for (UIView *child in root.subviews) {
        if ([child isKindOfClass:target]) return child;
        UIView *found=AxsHomeBackdropGlassTestTabBarFirstDescendant(child,target,depth-1);
        if (found) return found;
    }
    return nil;
}

@interface AxsHomeBackdropGlassTestTabBarItemControl : UIControl
@property(nonatomic,strong) UIImageView *AxsHomeBackdropGlassTestTabBarImage;
@property(nonatomic,strong) UILabel *AxsHomeBackdropGlassTestTabBarTitle;
@property(nonatomic,strong) UILabel *AxsHomeBackdropGlassTestTabBarBadge;
@property(nonatomic,weak) UITabBarController *AxsHomeBackdropGlassTestTabBarOwner;
@property(nonatomic,strong) UITabBarItem *AxsHomeBackdropGlassTestTabBarItem;
@property(nonatomic) NSInteger AxsHomeBackdropGlassTestTabBarIndex;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestTabBarCompact;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestTabBarWide;
@end
@implementation AxsHomeBackdropGlassTestTabBarItemControl
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor;
        self.isAccessibilityElement=YES;
        self.accessibilityTraits=UIAccessibilityTraitButton;
        _AxsHomeBackdropGlassTestTabBarImage=[UIImageView new];
        _AxsHomeBackdropGlassTestTabBarImage.contentMode=UIViewContentModeScaleAspectFit;
        _AxsHomeBackdropGlassTestTabBarImage.userInteractionEnabled=NO;
        [self addSubview:_AxsHomeBackdropGlassTestTabBarImage];
        _AxsHomeBackdropGlassTestTabBarTitle=[UILabel new];
        _AxsHomeBackdropGlassTestTabBarTitle.textAlignment=NSTextAlignmentCenter;
        _AxsHomeBackdropGlassTestTabBarTitle.numberOfLines=1;
        _AxsHomeBackdropGlassTestTabBarTitle.adjustsFontSizeToFitWidth=YES;
        _AxsHomeBackdropGlassTestTabBarTitle.minimumScaleFactor=0.72;
        _AxsHomeBackdropGlassTestTabBarTitle.userInteractionEnabled=NO;
        [self addSubview:_AxsHomeBackdropGlassTestTabBarTitle];
        _AxsHomeBackdropGlassTestTabBarBadge=[UILabel new];
        _AxsHomeBackdropGlassTestTabBarBadge.textAlignment=NSTextAlignmentCenter;
        _AxsHomeBackdropGlassTestTabBarBadge.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        _AxsHomeBackdropGlassTestTabBarBadge.textColor=UIColor.whiteColor;
        _AxsHomeBackdropGlassTestTabBarBadge.backgroundColor=UIColor.systemRedColor;
        _AxsHomeBackdropGlassTestTabBarBadge.layer.cornerRadius=9;
        _AxsHomeBackdropGlassTestTabBarBadge.layer.masksToBounds=YES;
        _AxsHomeBackdropGlassTestTabBarBadge.hidden=YES;
        _AxsHomeBackdropGlassTestTabBarBadge.userInteractionEnabled=NO;
        [self addSubview:_AxsHomeBackdropGlassTestTabBarBadge];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w=CGRectGetWidth(self.bounds),h=CGRectGetHeight(self.bounds);
    if (self.AxsHomeBackdropGlassTestTabBarWide && self.AxsHomeBackdropGlassTestTabBarItem.title.length) {
        CGFloat imageW=MIN(22,MAX(18,w*0.26));
        CGFloat imageX=MAX(3,(w-imageW-CGRectGetWidth(self.AxsHomeBackdropGlassTestTabBarTitle.frame))*0.5);
        self.AxsHomeBackdropGlassTestTabBarImage.frame=CGRectMake(imageX,(h-22)*0.5,imageW,22);
        self.AxsHomeBackdropGlassTestTabBarTitle.textAlignment=NSTextAlignmentLeft;
        self.AxsHomeBackdropGlassTestTabBarTitle.frame=CGRectMake(imageX+imageW+3,0,MAX(0,w-imageX-imageW-6),h);
    } else if (self.AxsHomeBackdropGlassTestTabBarCompact) {
        CGFloat imageW=MIN(24,MAX(18,w-8)),imageH=20;
        self.AxsHomeBackdropGlassTestTabBarImage.frame=CGRectMake((w-imageW)/2,2,imageW,imageH);
        self.AxsHomeBackdropGlassTestTabBarTitle.textAlignment=NSTextAlignmentCenter;
        self.AxsHomeBackdropGlassTestTabBarTitle.frame=CGRectMake(2,22,w-4,14);
    } else {
        CGFloat imageW=MIN(26,MAX(18,w-8)),imageH=24;
        CGFloat top=MAX(4,(h-42)/2);
        self.AxsHomeBackdropGlassTestTabBarImage.frame=CGRectMake((w-imageW)/2,top,imageW,imageH);
        self.AxsHomeBackdropGlassTestTabBarTitle.textAlignment=NSTextAlignmentCenter;
        self.AxsHomeBackdropGlassTestTabBarTitle.frame=CGRectMake(2,top+24,w-4,17);
    }
    UIOffset titleOffset=self.AxsHomeBackdropGlassTestTabBarItem.titlePositionAdjustment;
    CGRect titleFrame=self.AxsHomeBackdropGlassTestTabBarTitle.frame;
    titleFrame.origin.x+=titleOffset.horizontal;titleFrame.origin.y+=titleOffset.vertical;
    self.AxsHomeBackdropGlassTestTabBarTitle.frame=titleFrame;
    CGSize badge=[self.AxsHomeBackdropGlassTestTabBarBadge sizeThatFits:CGSizeMake(72,22)];
    badge.width=MAX(18,MIN(38,badge.width+8));badge.height=18;
    self.AxsHomeBackdropGlassTestTabBarBadge.frame=CGRectMake(CGRectGetMidX(self.AxsHomeBackdropGlassTestTabBarImage.frame)+5,
                                                              CGRectGetMinY(self.AxsHomeBackdropGlassTestTabBarImage.frame)-5,badge.width,badge.height);
}
- (CGSize)sizeThatFits:(CGSize)size {
    NSString *title=self.AxsHomeBackdropGlassTestTabBarItem.title?:@"";
    if (self.AxsHomeBackdropGlassTestTabBarWide && title.length) {
        CGSize text=[self.AxsHomeBackdropGlassTestTabBarTitle sizeThatFits:CGSizeMake(100,MAX(1,size.height))];
        return CGSizeMake(MIN(128,22+4+text.width+8),MAX(34,size.height));
    }
    if (self.AxsHomeBackdropGlassTestTabBarCompact) return CGSizeMake(54,38);
    CGSize text=[self.AxsHomeBackdropGlassTestTabBarTitle sizeThatFits:CGSizeMake(120,18)];
    return CGSizeMake(MAX(56,MIN(128,text.width+14)),54);
}
- (void)AxsHomeBackdropGlassTestTabBarConfigure:(UITabBarItem *)item owner:(UITabBarController *)owner index:(NSInteger)index {
    self.AxsHomeBackdropGlassTestTabBarItem=item;
    self.AxsHomeBackdropGlassTestTabBarOwner=owner;
    self.AxsHomeBackdropGlassTestTabBarIndex=index;
    UITabBar *bar=owner.tabBar;
    UITraitCollection *traits=bar.traitCollection;
    BOOL compact=traits.verticalSizeClass==UIUserInterfaceSizeClassCompact;
    BOOL selected=(owner.selectedIndex==index);
    self.AxsHomeBackdropGlassTestTabBarCompact=compact;
    self.AxsHomeBackdropGlassTestTabBarWide=compact;
    self.enabled=item.enabled;
    self.selected=selected;
    UIImage *image=selected?(item.selectedImage?:item.image):item.image;
    UIImageSymbolConfiguration *configuration=[UIImageSymbolConfiguration configurationWithPointSize:compact?17.0:18.0 weight:UIImageSymbolWeightMedium];
    self.AxsHomeBackdropGlassTestTabBarImage.image=image.renderingMode==UIImageRenderingModeAlwaysOriginal?image:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (@available(iOS 13.0,*)) self.AxsHomeBackdropGlassTestTabBarImage.preferredSymbolConfiguration=configuration;
    self.AxsHomeBackdropGlassTestTabBarImage.tintColor=selected?(bar.tintColor?:UIColor.systemBlueColor):(bar.unselectedItemTintColor?:UIColor.secondaryLabelColor);
    self.AxsHomeBackdropGlassTestTabBarImage.alpha=item.enabled?1.0:0.45;
    NSString *title=item.title?:@"";
    self.AxsHomeBackdropGlassTestTabBarTitle.text=title;
    NSDictionary *titleAttributes=nil;
    UIControlState controlState=!item.enabled?UIControlStateDisabled:(selected?UIControlStateSelected:UIControlStateNormal);
    if (@available(iOS 13.0,*)) {
        UITabBarAppearance *appearance=item.standardAppearance?:bar.standardAppearance;
        UITabBarItemAppearance *itemAppearance=compact?
            (traits.horizontalSizeClass==UIUserInterfaceSizeClassCompact?appearance.compactInlineLayoutAppearance:appearance.inlineLayoutAppearance):
            appearance.stackedLayoutAppearance;
        UITabBarItemStateAppearance *stateAppearance=!item.enabled?itemAppearance.disabled:(selected?itemAppearance.selected:itemAppearance.normal);
        titleAttributes=stateAppearance.titleTextAttributes;
        if (stateAppearance.iconColor) self.AxsHomeBackdropGlassTestTabBarImage.tintColor=stateAppearance.iconColor;
    }
    NSDictionary *directTitle=[item titleTextAttributesForState:controlState];
    if (directTitle.count) {
        NSMutableDictionary *merged=[titleAttributes mutableCopy]?:[NSMutableDictionary new];
        [merged addEntriesFromDictionary:directTitle];titleAttributes=merged;
    }
    UIColor *titleColor=titleAttributes[NSForegroundColorAttributeName];
    self.AxsHomeBackdropGlassTestTabBarTitle.textColor=titleColor?:self.AxsHomeBackdropGlassTestTabBarImage.tintColor;
    UIFont *font=titleAttributes[NSFontAttributeName];
    self.AxsHomeBackdropGlassTestTabBarTitle.font=font?:[UIFont systemFontOfSize:compact?12.0:10.0 weight:UIFontWeightSemibold];
    self.AxsHomeBackdropGlassTestTabBarTitle.alpha=item.enabled?1.0:0.45;
    NSString *accessibility=item.accessibilityLabel.length?item.accessibilityLabel:(title.length?title:item.title);
    self.accessibilityLabel=accessibility;
    self.accessibilityValue=selected?NSLocalizedString(@"Selected",nil):nil;
    self.accessibilityTraits=selected?(UIAccessibilityTraitButton|UIAccessibilityTraitSelected):UIAccessibilityTraitButton;
    NSString *badge=item.badgeValue;
    self.AxsHomeBackdropGlassTestTabBarBadge.text=badge;
    self.AxsHomeBackdropGlassTestTabBarBadge.hidden=badge.length==0;
    if (@available(iOS 10.0,*)) self.AxsHomeBackdropGlassTestTabBarBadge.backgroundColor=item.badgeColor?:UIColor.systemRedColor;
    NSDictionary *badgeAttributes=[item badgeTextAttributesForState:selected?UIControlStateSelected:UIControlStateNormal];
    UIColor *badgeTextColor=badgeAttributes[NSForegroundColorAttributeName];
    if (badgeTextColor) self.AxsHomeBackdropGlassTestTabBarBadge.textColor=badgeTextColor;
    UIFont *badgeFont=badgeAttributes[NSFontAttributeName];
    if (badgeFont) self.AxsHomeBackdropGlassTestTabBarBadge.font=badgeFont;
    [self setNeedsLayout];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.enabled) return NO;
    CGPoint p=[touch locationInView:self.AxsHomeBackdropGlassTestTabBarOwner.tabBar];
    AxsHomeBackdropGlassTestTabBarHandleTracking(self.AxsHomeBackdropGlassTestTabBarOwner.tabBar,1,p);
    return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p=[touch locationInView:self.AxsHomeBackdropGlassTestTabBarOwner.tabBar];
    AxsHomeBackdropGlassTestTabBarHandleTracking(self.AxsHomeBackdropGlassTestTabBarOwner.tabBar,2,p);
    return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p=[touch locationInView:self.AxsHomeBackdropGlassTestTabBarOwner.tabBar];
    AxsHomeBackdropGlassTestTabBarHandleTracking(self.AxsHomeBackdropGlassTestTabBarOwner.tabBar,3,p);
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    AxsHomeBackdropGlassTestTabBarHandleTracking(self.AxsHomeBackdropGlassTestTabBarOwner.tabBar,4,CGPointZero);
}
- (BOOL)accessibilityActivate {
    UITabBarController *owner=self.AxsHomeBackdropGlassTestTabBarOwner;
    if (!owner || !self.enabled) return NO;
    AxsHomeBackdropGlassTestTabBarActivateIndex(owner,self.AxsHomeBackdropGlassTestTabBarIndex);
    return YES;
}
@end
static BOOL AxsHomeBackdropGlassTestTabBarItemEnabled(UITabBarItem *item) { return item.enabled; }
void AxsHomeBackdropGlassTestTabBarActivateIndex(UITabBarController *controller,NSInteger index) {
    NSArray<UIViewController *> *controllers=controller.viewControllers;
    NSArray<UITabBarItem *> *items=controller.tabBar.items;
    if (index<0 || (NSUInteger)index>=items.count || (NSUInteger)index>=controllers.count) return;
    UITabBarItem *item=items[(NSUInteger)index];
    if (!AxsHomeBackdropGlassTestTabBarItemEnabled(item)) return;
    UIControl *native=AxsHomeBackdropGlassTestTabBarNativeControl(item);
    if (native && ![native isKindOfClass:AxsHomeBackdropGlassTestTabBarItemControl.class]) {
        /* 0x6dd98 exact 3-event priority: PrimaryAction, TouchDown, TouchUpInside.
         * Native action owns delegate/reselect side effects: do not duplicate them. */
        UIControlEvents events=native.allControlEvents;
        const UIControlEvents ordered[]={UIControlEventPrimaryActionTriggered,UIControlEventTouchDown,UIControlEventTouchUpInside};
        for (NSUInteger i=0;i<3;i++) if (events & ordered[i]) {
            [native sendActionsForControlEvents:ordered[i]];
            return;
        }
    }
    UIViewController *selected=controllers[(NSUInteger)index];
    id<UITabBarControllerDelegate> delegate=controller.delegate;
    if ([delegate respondsToSelector:@selector(tabBarController:shouldSelectViewController:)] &&
        ![delegate tabBarController:controller shouldSelectViewController:selected]) return;
    controller.selectedIndex=(NSUInteger)index;
    if ([delegate respondsToSelector:@selector(tabBarController:didSelectViewController:)])
        [delegate tabBarController:controller didSelectViewController:selected];
}

static unsigned char AxsHomeBackdropGlassTestTabBarContentControlsKey;
NSArray<UIView *> *AxsHomeBackdropGlassTestTabBarCreateContentControls(UITabBarController *controller) {
    UITabBar *bar=controller.tabBar;
    NSArray<UITabBarItem *> *items=bar.items?:@[];
    NSArray *cached=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestTabBarContentControlsKey);
    BOOL reusable=cached.count==items.count;
    if (reusable) for (NSUInteger i=0;i<items.count;i++) {
        id button=cached[i];
        if (![button isKindOfClass:AxsHomeBackdropGlassTestTabBarItemControl.class] ||
            ((AxsHomeBackdropGlassTestTabBarItemControl *)button).AxsHomeBackdropGlassTestTabBarItem!=items[i] ||
            ((AxsHomeBackdropGlassTestTabBarItemControl *)button).AxsHomeBackdropGlassTestTabBarOwner!=controller) { reusable=NO;break; }
    }
    if (reusable) return cached;
    NSMutableArray<UIView *> *result=[NSMutableArray arrayWithCapacity:items.count];
    for (NSUInteger i=0;i<items.count;i++) {
        AxsHomeBackdropGlassTestTabBarItemControl *button=[[AxsHomeBackdropGlassTestTabBarItemControl alloc] initWithFrame:CGRectZero];
        [button AxsHomeBackdropGlassTestTabBarConfigure:items[i] owner:controller index:(NSInteger)i];
        [result addObject:button];
    }
    NSArray *immutable=[result copy];
    objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestTabBarContentControlsKey,immutable,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return immutable;
}
void AxsHomeBackdropGlassTestTabBarUpdateContentControls(NSArray<UIView *> *controls,UITabBarController *controller) {
    NSArray<UITabBarItem *> *items=controller.tabBar.items?:@[];
    NSUInteger count=MIN(controls.count,items.count);
    if (!count) return;
    CGRect barBounds=controller.tabBar.bounds;
    CGRect bounds=CGRectMake(0,0,CGRectGetWidth(barBounds),CGRectGetHeight(barBounds));
    BOOL compact=controller.tabBar.traitCollection.verticalSizeClass==UIUserInterfaceSizeClassCompact;
    BOOL rtl=controller.view.effectiveUserInterfaceLayoutDirection==UIUserInterfaceLayoutDirectionRightToLeft;
    NSMutableArray<NSNumber *> *widths=[NSMutableArray arrayWithCapacity:count];
    for (NSUInteger i=0;i<count;i++) {
        AxsHomeBackdropGlassTestTabBarItemControl *button=(id)controls[i];
        [button AxsHomeBackdropGlassTestTabBarConfigure:items[i] owner:controller index:(NSInteger)i];
        CGFloat width=[button sizeThatFits:CGSizeMake(128,CGRectGetHeight(bounds))].width;
        [widths addObject:@(width)];
    }
    NSDictionary *geometry=AxsHomeBackdropGlassTestTabBarGeometry(bounds,widths,compact,rtl);
    AxsHomeBackdropGlassTestTabBarView *port=(id)AxsHomeBackdropGlassTestTabBarPortForBar(controller.tabBar);
    if (port) [port AxsHomeBackdropGlassTestTabBarSetPlatterFrame:[geometry[@"platter"] CGRectValue]];
    NSArray<NSValue *> *frames=geometry[@"buttons"];
    for (NSUInteger i=0;i<count;i++) {
        UIView *button=controls[i];
        if (i<frames.count) button.frame=frames[i].CGRectValue;
        button.hidden=NO;
    }
    /* The port lays out native content in its own coordinate space. */
}
@interface AxsHomeBackdropGlassTestTabBarTrackingState : NSObject
@property(nonatomic) BOOL AxsHomeBackdropGlassTestTabBarActive;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestTabBarShouldReselect;
@property(nonatomic) CGPoint AxsHomeBackdropGlassTestTabBarInitial;
@property(nonatomic) CGFloat AxsHomeBackdropGlassTestTabBarAnchor;
@property(nonatomic) NSInteger AxsHomeBackdropGlassTestTabBarHighlight;
@end
@implementation AxsHomeBackdropGlassTestTabBarTrackingState
@end
static unsigned char AxsHomeBackdropGlassTestTabBarTrackingKey;
void AxsHomeBackdropGlassTestTabBarHandleTracking(UITabBar *bar,NSInteger state,CGPoint location) {
    AxsHomeBackdropGlassTestTabBarView *port=(id)AxsHomeBackdropGlassTestTabBarPortForBar(bar);
    if (!port || !AxsHomeBackdropGlassTestAdditionsFeatureEnabled(@"LiquidifyTabBarEnabled")) return;
    UITabBarController *controller=AxsHomeBackdropGlassTestTabBarControllerForBar(bar);
    if (!controller) return;
    NSArray<UIView *> *controls=AxsHomeBackdropGlassTestTabBarCreateContentControls(controller);
    AxsHomeBackdropGlassTestTabBarUpdateContentControls(controls,controller);
    AxsHomeBackdropGlassTestTabBarTrackingState *tracking=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestTabBarTrackingKey);
    if (!tracking) {
        tracking=[AxsHomeBackdropGlassTestTabBarTrackingState new];
        tracking.AxsHomeBackdropGlassTestTabBarHighlight=NSNotFound;
        objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestTabBarTrackingKey,tracking,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    /* 0x3c164 tests the platter midpoint, not touch Y. The selected frame is
     * preferred before scanning overlapping expanded control hit frames. */
    NSInteger index=NSNotFound;
    NSUInteger selected=controller.selectedIndex;
    if (selected<controls.count) {
        CGRect f=controls[selected].frame;
        if (CGRectContainsPoint(f,CGPointMake(location.x,CGRectGetMidY(f)))) index=(NSInteger)selected;
    }
    if (index==NSNotFound) for (NSUInteger i=0;i<controls.count;i++) {
        CGRect f=controls[i].frame;
        if (CGRectContainsPoint(f,CGPointMake(location.x,CGRectGetMidY(f)))) { index=(NSInteger)i; break; }
    }
    if (state==1) {
        tracking.AxsHomeBackdropGlassTestTabBarActive=YES;
        tracking.AxsHomeBackdropGlassTestTabBarInitial=location;
        tracking.AxsHomeBackdropGlassTestTabBarShouldReselect=YES;
        tracking.AxsHomeBackdropGlassTestTabBarHighlight=index;
        if (index!=NSNotFound) {
            CGRect f=controls[(NSUInteger)index].frame;
            tracking.AxsHomeBackdropGlassTestTabBarAnchor=CGRectGetWidth(f)>0?(location.x-CGRectGetMinX(f))/CGRectGetWidth(f):0.5;
        } else tracking.AxsHomeBackdropGlassTestTabBarAnchor=0.5;
    } else if (!tracking.AxsHomeBackdropGlassTestTabBarActive) return;
    if (state==2) {
        if (index!=NSNotFound) tracking.AxsHomeBackdropGlassTestTabBarHighlight=index;
        if (fabs(location.x-tracking.AxsHomeBackdropGlassTestTabBarInitial.x)>=4.0)
            tracking.AxsHomeBackdropGlassTestTabBarShouldReselect=NO;
    }
    if (state==1 || state==2) {
        NSInteger highlighted=tracking.AxsHomeBackdropGlassTestTabBarHighlight;
        if (highlighted!=NSNotFound) {
            [port AxsHomeBackdropGlassTestTabBarSetHighlightedIndex:highlighted
                anchor:tracking.AxsHomeBackdropGlassTestTabBarAnchor dragging:state==2 animated:YES];
            [port AxsHomeBackdropGlassTestTabBarSetTrackingLocation:location
                initialLocation:tracking.AxsHomeBackdropGlassTestTabBarInitial];
        }
        return;
    }
    if (state==3) {
        if (index!=NSNotFound) tracking.AxsHomeBackdropGlassTestTabBarHighlight=index;
        NSInteger commit=tracking.AxsHomeBackdropGlassTestTabBarHighlight;
        if (commit!=NSNotFound && ((NSUInteger)commit!=selected || tracking.AxsHomeBackdropGlassTestTabBarShouldReselect))
            AxsHomeBackdropGlassTestTabBarActivateIndex(controller,commit);
    }
    tracking.AxsHomeBackdropGlassTestTabBarActive=NO;
    tracking.AxsHomeBackdropGlassTestTabBarHighlight=NSNotFound;
    tracking.AxsHomeBackdropGlassTestTabBarAnchor=0.5;
    [port AxsHomeBackdropGlassTestTabBarResetHighlightAnimated:YES];
    AxsHomeBackdropGlassTestTabBarUpdateContentControls(controls,controller);
}
NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestTabBarGeometry(CGRect bounds,NSArray<NSNumber *> *measuredWidths,BOOL compact,BOOL rightToLeft) {
    NSUInteger count=MIN((NSUInteger)5,measuredWidths.count);
    if (count<2 || CGRectIsEmpty(bounds)) return @{@"platter":[NSValue valueWithCGRect:CGRectZero],@"buttons":@[]};
    CGFloat w=CGRectGetWidth(bounds),h=CGRectGetHeight(bounds);
    CGFloat side=compact?10.0:16.0;
    CGFloat gap=compact?2.0:8.0;
    CGFloat available=MAX(0,w-2*side-gap*(count-1));
    CGFloat floorWidth=compact?54.0:56.0;
    NSMutableArray<NSNumber *> *widths=[NSMutableArray arrayWithCapacity:count];
    CGFloat wanted=0;
    for (NSUInteger i=0;i<count;i++) { CGFloat v=MAX(floorWidth,MIN(128.0,measuredWidths[i].doubleValue));[widths addObject:@(v)];wanted+=v; }
    CGFloat scale=wanted>available && wanted>0?available/wanted:1.0;
    CGFloat used=MIN(available,wanted*scale);
    CGFloat x=(w-used-gap*(count-1))*0.5;
    NSMutableArray<NSValue *> *frames=[NSMutableArray arrayWithCapacity:count];
    CGFloat contentHeight=compact?38.0:54.0;
    CGFloat y=(h-contentHeight)*0.5;
    for (NSUInteger i=0;i<count;i++) {
        CGFloat itemWidth=MAX(0,widths[i].doubleValue*scale);
        CGRect frame=CGRectMake(x,y,itemWidth,contentHeight);
        [frames addObject:[NSValue valueWithCGRect:frame]];
        x+=itemWidth+gap;
    }
    if (rightToLeft) {
        NSMutableArray *mirrored=[NSMutableArray arrayWithCapacity:frames.count];
        for (NSValue *value in frames) { CGRect f=value.CGRectValue;f.origin.x=w-CGRectGetMaxX(f);[mirrored addObject:[NSValue valueWithCGRect:f]]; }
        frames=mirrored;
    }
    CGFloat platterHeight=compact?44.0:62.0;
    CGFloat platterWidth=MIN(w,MAX(compact?176.0:208.0,used+2*(compact?12.0:20.0)));
    CGRect platter=CGRectMake((w-platterWidth)*0.5,(h-platterHeight)*0.5,platterWidth,platterHeight);
    return @{@"platter":[NSValue valueWithCGRect:platter],@"buttons":[frames copy]};
}

#import "AxsHomeBackdropGlassTestRh23TabBarContent.h"
#import "../../Headers/AxsHomeBackdropGlassTestUIKitPreferences.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

void AxsHomeBackdropGlassTestRh23TabBarActivateIndex(UITabBarController *controller,NSInteger index);

/* 0x3c5cc and constant selector array 0x6ddc8, in original order. */
static UIControl *AxsHomeBackdropGlassTestRh23TabBarNativeControl(UITabBarItem *item) {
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


@interface AxsHomeBackdropGlassTestRh23TabBarItemControl : UIControl
@property(nonatomic,strong) UIImageView *AxsHomeBackdropGlassTestRh23TabBarImage;
@property(nonatomic,strong) UILabel *AxsHomeBackdropGlassTestRh23TabBarTitle;
@property(nonatomic,strong) UILabel *AxsHomeBackdropGlassTestRh23TabBarBadge;
@property(nonatomic,weak) UITabBarController *AxsHomeBackdropGlassTestRh23TabBarOwner;
@property(nonatomic,strong) UITabBarItem *AxsHomeBackdropGlassTestRh23TabBarItem;
@property(nonatomic) NSInteger AxsHomeBackdropGlassTestRh23TabBarIndex;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestRh23TabBarCompact;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestRh23TabBarWide;
@end
@implementation AxsHomeBackdropGlassTestRh23TabBarItemControl
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=UIColor.clearColor;
        self.isAccessibilityElement=YES;
        self.accessibilityTraits=UIAccessibilityTraitButton;
        _AxsHomeBackdropGlassTestRh23TabBarImage=[UIImageView new];
        _AxsHomeBackdropGlassTestRh23TabBarImage.contentMode=UIViewContentModeScaleAspectFit;
        _AxsHomeBackdropGlassTestRh23TabBarImage.userInteractionEnabled=NO;
        [self addSubview:_AxsHomeBackdropGlassTestRh23TabBarImage];
        _AxsHomeBackdropGlassTestRh23TabBarTitle=[UILabel new];
        _AxsHomeBackdropGlassTestRh23TabBarTitle.textAlignment=NSTextAlignmentCenter;
        _AxsHomeBackdropGlassTestRh23TabBarTitle.numberOfLines=1;
        _AxsHomeBackdropGlassTestRh23TabBarTitle.adjustsFontSizeToFitWidth=YES;
        _AxsHomeBackdropGlassTestRh23TabBarTitle.minimumScaleFactor=0.72;
        _AxsHomeBackdropGlassTestRh23TabBarTitle.userInteractionEnabled=NO;
        [self addSubview:_AxsHomeBackdropGlassTestRh23TabBarTitle];
        _AxsHomeBackdropGlassTestRh23TabBarBadge=[UILabel new];
        _AxsHomeBackdropGlassTestRh23TabBarBadge.textAlignment=NSTextAlignmentCenter;
        _AxsHomeBackdropGlassTestRh23TabBarBadge.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        _AxsHomeBackdropGlassTestRh23TabBarBadge.textColor=UIColor.whiteColor;
        _AxsHomeBackdropGlassTestRh23TabBarBadge.backgroundColor=UIColor.systemRedColor;
        _AxsHomeBackdropGlassTestRh23TabBarBadge.layer.cornerRadius=9;
        _AxsHomeBackdropGlassTestRh23TabBarBadge.layer.masksToBounds=YES;
        _AxsHomeBackdropGlassTestRh23TabBarBadge.hidden=YES;
        _AxsHomeBackdropGlassTestRh23TabBarBadge.userInteractionEnabled=NO;
        [self addSubview:_AxsHomeBackdropGlassTestRh23TabBarBadge];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w=CGRectGetWidth(self.bounds),h=CGRectGetHeight(self.bounds);
    if (self.AxsHomeBackdropGlassTestRh23TabBarWide && self.AxsHomeBackdropGlassTestRh23TabBarItem.title.length) {
        CGFloat imageW=MIN(22,MAX(18,w*0.26));
        CGFloat imageX=MAX(3,(w-imageW-CGRectGetWidth(self.AxsHomeBackdropGlassTestRh23TabBarTitle.frame))*0.5);
        self.AxsHomeBackdropGlassTestRh23TabBarImage.frame=CGRectMake(imageX,(h-22)*0.5,imageW,22);
        self.AxsHomeBackdropGlassTestRh23TabBarTitle.textAlignment=NSTextAlignmentLeft;
        self.AxsHomeBackdropGlassTestRh23TabBarTitle.frame=CGRectMake(imageX+imageW+3,0,MAX(0,w-imageX-imageW-6),h);
    } else if (self.AxsHomeBackdropGlassTestRh23TabBarCompact) {
        CGFloat imageW=MIN(24,MAX(18,w-8)),imageH=20;
        self.AxsHomeBackdropGlassTestRh23TabBarImage.frame=CGRectMake((w-imageW)/2,2,imageW,imageH);
        self.AxsHomeBackdropGlassTestRh23TabBarTitle.textAlignment=NSTextAlignmentCenter;
        self.AxsHomeBackdropGlassTestRh23TabBarTitle.frame=CGRectMake(2,22,w-4,14);
    } else {
        CGFloat imageW=MIN(26,MAX(18,w-8)),imageH=24;
        CGFloat top=MAX(4,(h-42)/2);
        self.AxsHomeBackdropGlassTestRh23TabBarImage.frame=CGRectMake((w-imageW)/2,top,imageW,imageH);
        self.AxsHomeBackdropGlassTestRh23TabBarTitle.textAlignment=NSTextAlignmentCenter;
        self.AxsHomeBackdropGlassTestRh23TabBarTitle.frame=CGRectMake(2,top+24,w-4,17);
    }
    UIEdgeInsets imageInsets=self.AxsHomeBackdropGlassTestRh23TabBarItem.imageInsets;
    if (!UIEdgeInsetsEqualToEdgeInsets(imageInsets,UIEdgeInsetsZero))
        self.AxsHomeBackdropGlassTestRh23TabBarImage.frame=UIEdgeInsetsInsetRect(self.AxsHomeBackdropGlassTestRh23TabBarImage.frame,imageInsets);
    UIOffset titleOffset=self.AxsHomeBackdropGlassTestRh23TabBarItem.titlePositionAdjustment;
    CGRect titleFrame=self.AxsHomeBackdropGlassTestRh23TabBarTitle.frame;
    titleFrame.origin.x+=titleOffset.horizontal;titleFrame.origin.y+=titleOffset.vertical;
    self.AxsHomeBackdropGlassTestRh23TabBarTitle.frame=titleFrame;
    CGSize badge=[self.AxsHomeBackdropGlassTestRh23TabBarBadge sizeThatFits:CGSizeMake(72,22)];
    badge.width=MAX(18,MIN(38,badge.width+8));badge.height=18;
    self.AxsHomeBackdropGlassTestRh23TabBarBadge.frame=CGRectMake(CGRectGetMidX(self.AxsHomeBackdropGlassTestRh23TabBarImage.frame)+5,
                                                              CGRectGetMinY(self.AxsHomeBackdropGlassTestRh23TabBarImage.frame)-5,badge.width,badge.height);
}
- (CGSize)sizeThatFits:(CGSize)size {
    NSString *title=self.AxsHomeBackdropGlassTestRh23TabBarItem.title?:@"";
    if (self.AxsHomeBackdropGlassTestRh23TabBarWide && title.length) {
        CGSize text=[self.AxsHomeBackdropGlassTestRh23TabBarTitle sizeThatFits:CGSizeMake(100,MAX(1,size.height))];
        return CGSizeMake(MIN(128,22+4+text.width+8),MAX(34,size.height));
    }
    if (self.AxsHomeBackdropGlassTestRh23TabBarCompact) return CGSizeMake(54,38);
    CGSize text=[self.AxsHomeBackdropGlassTestRh23TabBarTitle sizeThatFits:CGSizeMake(120,18)];
    return CGSizeMake(MAX(56,MIN(128,text.width+14)),54);
}
- (void)AxsHomeBackdropGlassTestRh23TabBarConfigure:(UITabBarItem *)item owner:(UITabBarController *)owner index:(NSInteger)index {
    self.AxsHomeBackdropGlassTestRh23TabBarItem=item;
    self.AxsHomeBackdropGlassTestRh23TabBarOwner=owner;
    self.AxsHomeBackdropGlassTestRh23TabBarIndex=index;
    UITabBar *bar=owner.tabBar;
    UITraitCollection *traits=bar.traitCollection;
    BOOL compact=traits.verticalSizeClass==UIUserInterfaceSizeClassCompact;
    BOOL selected=((NSInteger)owner.selectedIndex==index);
    self.AxsHomeBackdropGlassTestRh23TabBarCompact=compact;
    self.AxsHomeBackdropGlassTestRh23TabBarWide=compact;
    self.enabled=item.enabled;
    self.selected=selected;
    UIImage *image=selected?(item.selectedImage?:item.image):item.image;
    UIImageSymbolConfiguration *configuration=[UIImageSymbolConfiguration configurationWithPointSize:compact?17.0:18.0 weight:UIImageSymbolWeightMedium];
    self.AxsHomeBackdropGlassTestRh23TabBarImage.image=image.renderingMode==UIImageRenderingModeAlwaysOriginal?image:[image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (@available(iOS 13.0,*)) self.AxsHomeBackdropGlassTestRh23TabBarImage.preferredSymbolConfiguration=configuration;
    self.AxsHomeBackdropGlassTestRh23TabBarImage.tintColor=selected?(bar.tintColor?:UIColor.systemBlueColor):(bar.unselectedItemTintColor?:UIColor.secondaryLabelColor);
    self.AxsHomeBackdropGlassTestRh23TabBarImage.alpha=item.enabled?1.0:0.45;
    NSString *title=item.title?:@"";
    self.AxsHomeBackdropGlassTestRh23TabBarTitle.text=title;
    NSDictionary *titleAttributes=nil;
    UIControlState controlState=!item.enabled?UIControlStateDisabled:(selected?UIControlStateSelected:UIControlStateNormal);
    if (@available(iOS 13.0,*)) {
        UITabBarAppearance *appearance=item.standardAppearance?:bar.standardAppearance;
        UITabBarItemAppearance *itemAppearance=compact?
            (traits.horizontalSizeClass==UIUserInterfaceSizeClassCompact?appearance.compactInlineLayoutAppearance:appearance.inlineLayoutAppearance):
            appearance.stackedLayoutAppearance;
        UITabBarItemStateAppearance *stateAppearance=!item.enabled?itemAppearance.disabled:(selected?itemAppearance.selected:itemAppearance.normal);
        titleAttributes=stateAppearance.titleTextAttributes;
        if (stateAppearance.iconColor) self.AxsHomeBackdropGlassTestRh23TabBarImage.tintColor=stateAppearance.iconColor;
    }
    NSDictionary *directTitle=[item titleTextAttributesForState:controlState];
    if (directTitle.count) {
        NSMutableDictionary *merged=[titleAttributes mutableCopy]?:[NSMutableDictionary new];
        [merged addEntriesFromDictionary:directTitle];titleAttributes=merged;
    }
    UIColor *titleColor=titleAttributes[NSForegroundColorAttributeName];
    self.AxsHomeBackdropGlassTestRh23TabBarTitle.textColor=titleColor?:self.AxsHomeBackdropGlassTestRh23TabBarImage.tintColor;
    UIFont *font=titleAttributes[NSFontAttributeName];
    self.AxsHomeBackdropGlassTestRh23TabBarTitle.font=font?:[UIFont systemFontOfSize:compact?12.0:10.0 weight:UIFontWeightSemibold];
    self.AxsHomeBackdropGlassTestRh23TabBarTitle.alpha=item.enabled?1.0:0.45;
    NSString *badge=item.badgeValue;
    NSString *accessibility=item.accessibilityLabel.length?item.accessibilityLabel:(title.length?title:item.title);
    self.accessibilityLabel=accessibility;
    NSMutableArray<NSString *> *accessibilityParts=[NSMutableArray array];
    if (selected) [accessibilityParts addObject:NSLocalizedString(@"Selected",nil)];
    if (badge.length) [accessibilityParts addObject:[NSString stringWithFormat:NSLocalizedString(@"Badge %@",nil),badge]];
    self.accessibilityValue=accessibilityParts.count?[accessibilityParts componentsJoinedByString:@", "]:nil;
    self.accessibilityTraits=selected?(UIAccessibilityTraitButton|UIAccessibilityTraitSelected):UIAccessibilityTraitButton;
    if (!item.enabled) self.accessibilityTraits|=UIAccessibilityTraitNotEnabled;
    self.AxsHomeBackdropGlassTestRh23TabBarBadge.text=badge;
    self.AxsHomeBackdropGlassTestRh23TabBarBadge.hidden=badge.length==0;
    if (@available(iOS 10.0,*)) self.AxsHomeBackdropGlassTestRh23TabBarBadge.backgroundColor=item.badgeColor?:UIColor.systemRedColor;
    NSDictionary *badgeAttributes=[item badgeTextAttributesForState:selected?UIControlStateSelected:UIControlStateNormal];
    UIColor *badgeTextColor=badgeAttributes[NSForegroundColorAttributeName];
    if (badgeTextColor) self.AxsHomeBackdropGlassTestRh23TabBarBadge.textColor=badgeTextColor;
    UIFont *badgeFont=badgeAttributes[NSFontAttributeName];
    if (badgeFont) self.AxsHomeBackdropGlassTestRh23TabBarBadge.font=badgeFont;
    [self setNeedsLayout];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (!self.enabled) return NO;
    CGPoint p=[touch locationInView:self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar];
    AxsHomeBackdropGlassTestRh23TabBarHandleTracking(self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar,1,p);
    return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p=[touch locationInView:self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar];
    AxsHomeBackdropGlassTestRh23TabBarHandleTracking(self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar,2,p);
    return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p=[touch locationInView:self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar];
    AxsHomeBackdropGlassTestRh23TabBarHandleTracking(self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar,3,p);
}
- (void)cancelTrackingWithEvent:(UIEvent *)event {
    AxsHomeBackdropGlassTestRh23TabBarHandleTracking(self.AxsHomeBackdropGlassTestRh23TabBarOwner.tabBar,4,CGPointZero);
}
- (BOOL)accessibilityActivate {
    UITabBarController *owner=self.AxsHomeBackdropGlassTestRh23TabBarOwner;
    if (!owner || !self.enabled) return NO;
    AxsHomeBackdropGlassTestRh23TabBarActivateIndex(owner,self.AxsHomeBackdropGlassTestRh23TabBarIndex);
    return YES;
}
@end
static BOOL AxsHomeBackdropGlassTestRh23TabBarItemEnabled(UITabBarItem *item) { return item.enabled; }
void AxsHomeBackdropGlassTestRh23TabBarActivateIndex(UITabBarController *controller,NSInteger index) {
    NSArray<UIViewController *> *controllers=controller.viewControllers;
    NSArray<UITabBarItem *> *items=controller.tabBar.items;
    if (index<0 || (NSUInteger)index>=items.count || (NSUInteger)index>=controllers.count) return;
    UITabBarItem *item=items[(NSUInteger)index];
    if (!AxsHomeBackdropGlassTestRh23TabBarItemEnabled(item)) return;
    UIControl *native=AxsHomeBackdropGlassTestRh23TabBarNativeControl(item);
    if (native && ![native isKindOfClass:AxsHomeBackdropGlassTestRh23TabBarItemControl.class]) {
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

static unsigned char AxsHomeBackdropGlassTestRh23TabBarContentControlsKey;
NSArray<UIView *> *AxsHomeBackdropGlassTestRh23TabBarCreateContentControls(UITabBarController *controller) {
    UITabBar *bar=controller.tabBar;
    NSArray<UITabBarItem *> *items=bar.items?:@[];
    NSArray *cached=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarContentControlsKey);
    BOOL reusable=cached.count==items.count;
    if (reusable) for (NSUInteger i=0;i<items.count;i++) {
        id button=cached[i];
        if (![button isKindOfClass:AxsHomeBackdropGlassTestRh23TabBarItemControl.class] ||
            ((AxsHomeBackdropGlassTestRh23TabBarItemControl *)button).AxsHomeBackdropGlassTestRh23TabBarItem!=items[i] ||
            ((AxsHomeBackdropGlassTestRh23TabBarItemControl *)button).AxsHomeBackdropGlassTestRh23TabBarOwner!=controller) { reusable=NO;break; }
    }
    if (reusable) return cached;
    NSMutableArray<UIView *> *result=[NSMutableArray arrayWithCapacity:items.count];
    for (NSUInteger i=0;i<items.count;i++) {
        AxsHomeBackdropGlassTestRh23TabBarItemControl *button=[[AxsHomeBackdropGlassTestRh23TabBarItemControl alloc] initWithFrame:CGRectZero];
        [button AxsHomeBackdropGlassTestRh23TabBarConfigure:items[i] owner:controller index:(NSInteger)i];
        [result addObject:button];
    }
    NSArray *immutable=[result copy];
    objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarContentControlsKey,immutable,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return immutable;
}
void AxsHomeBackdropGlassTestRh23TabBarUpdateContentControls(NSArray<UIView *> *controls,UITabBarController *controller) {
    NSArray<UITabBarItem *> *items=controller.tabBar.items?:@[];
    NSUInteger count=MIN(controls.count,items.count);
    if (!count) return;
    CGRect barBounds=controller.tabBar.bounds;
    CGRect bounds=CGRectMake(0,0,CGRectGetWidth(barBounds),CGRectGetHeight(barBounds));
    BOOL compact=controller.tabBar.traitCollection.verticalSizeClass==UIUserInterfaceSizeClassCompact;
    BOOL rtl=controller.view.effectiveUserInterfaceLayoutDirection==UIUserInterfaceLayoutDirectionRightToLeft;
    NSMutableArray<NSNumber *> *widths=[NSMutableArray arrayWithCapacity:count];
    for (NSUInteger i=0;i<count;i++) {
        AxsHomeBackdropGlassTestRh23TabBarItemControl *button=(id)controls[i];
        [button AxsHomeBackdropGlassTestRh23TabBarConfigure:items[i] owner:controller index:(NSInteger)i];
        CGFloat width=[button sizeThatFits:CGSizeMake(128,CGRectGetHeight(bounds))].width;
        [widths addObject:@(width)];
    }
    NSDictionary *geometry=AxsHomeBackdropGlassTestRh23TabBarGeometry(bounds,widths,compact,rtl);
    AxsHomeBackdropGlassTestRh23TabBarView *port=(id)AxsHomeBackdropGlassTestRh23TabBarPortForBar(controller.tabBar);
    if (port) [port AxsHomeBackdropGlassTestRh23TabBarSetPlatterFrame:[geometry[@"platter"] CGRectValue]];
    NSArray<NSValue *> *frames=geometry[@"buttons"];
    for (NSUInteger i=0;i<count;i++) {
        UIView *button=controls[i];
        if (i<frames.count) button.frame=frames[i].CGRectValue;
        button.hidden=NO;
    }
    /* The port lays out native content in its own coordinate space. */
}
@interface AxsHomeBackdropGlassTestRh23TabBarTrackingState : NSObject
@property(nonatomic) BOOL AxsHomeBackdropGlassTestRh23TabBarActive;
@property(nonatomic) BOOL AxsHomeBackdropGlassTestRh23TabBarShouldReselect;
@property(nonatomic) CGPoint AxsHomeBackdropGlassTestRh23TabBarInitial;
@property(nonatomic) CGFloat AxsHomeBackdropGlassTestRh23TabBarAnchor;
@property(nonatomic) NSInteger AxsHomeBackdropGlassTestRh23TabBarHighlight;
@end
@implementation AxsHomeBackdropGlassTestRh23TabBarTrackingState
@end
static unsigned char AxsHomeBackdropGlassTestRh23TabBarTrackingKey;
void AxsHomeBackdropGlassTestRh23TabBarHandleTracking(UITabBar *bar,NSInteger state,CGPoint location) {
    AxsHomeBackdropGlassTestRh23TabBarView *port=(id)AxsHomeBackdropGlassTestRh23TabBarPortForBar(bar);
    if (!port || !AxsHomeBackdropGlassTestUIKitFeatureEnabled(@"tabBarEnabled")) return;
    UITabBarController *controller=AxsHomeBackdropGlassTestRh23TabBarControllerForBar(bar);
    if (!controller) return;
    NSArray<UIView *> *controls=AxsHomeBackdropGlassTestRh23TabBarCreateContentControls(controller);
    AxsHomeBackdropGlassTestRh23TabBarUpdateContentControls(controls,controller);
    AxsHomeBackdropGlassTestRh23TabBarTrackingState *tracking=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarTrackingKey);
    if (!tracking) {
        tracking=[AxsHomeBackdropGlassTestRh23TabBarTrackingState new];
        tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight=NSNotFound;
        objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarTrackingKey,tracking,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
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
        tracking.AxsHomeBackdropGlassTestRh23TabBarActive=YES;
        tracking.AxsHomeBackdropGlassTestRh23TabBarInitial=location;
        tracking.AxsHomeBackdropGlassTestRh23TabBarShouldReselect=YES;
        tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight=index;
        if (index!=NSNotFound) {
            CGRect f=controls[(NSUInteger)index].frame;
            tracking.AxsHomeBackdropGlassTestRh23TabBarAnchor=CGRectGetWidth(f)>0?(location.x-CGRectGetMinX(f))/CGRectGetWidth(f):0.5;
        } else tracking.AxsHomeBackdropGlassTestRh23TabBarAnchor=0.5;
    } else if (!tracking.AxsHomeBackdropGlassTestRh23TabBarActive) return;
    if (state==2) {
        if (index!=NSNotFound) tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight=index;
        if (fabs(location.x-tracking.AxsHomeBackdropGlassTestRh23TabBarInitial.x)>=4.0)
            tracking.AxsHomeBackdropGlassTestRh23TabBarShouldReselect=NO;
    }
    if (state==1 || state==2) {
        NSInteger highlighted=tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight;
        if (highlighted!=NSNotFound) {
            [port AxsHomeBackdropGlassTestRh23TabBarSetHighlightedIndex:highlighted
                anchor:tracking.AxsHomeBackdropGlassTestRh23TabBarAnchor dragging:state==2 animated:YES];
            [port AxsHomeBackdropGlassTestRh23TabBarSetTrackingLocation:location
                initialLocation:tracking.AxsHomeBackdropGlassTestRh23TabBarInitial];
        }
        return;
    }
    if (state==3) {
        if (index!=NSNotFound) tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight=index;
        NSInteger commit=tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight;
        if (commit!=NSNotFound && ((NSUInteger)commit!=selected || tracking.AxsHomeBackdropGlassTestRh23TabBarShouldReselect))
            AxsHomeBackdropGlassTestRh23TabBarActivateIndex(controller,commit);
    }
    tracking.AxsHomeBackdropGlassTestRh23TabBarActive=NO;
    tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight=NSNotFound;
    tracking.AxsHomeBackdropGlassTestRh23TabBarAnchor=0.5;
    [port AxsHomeBackdropGlassTestRh23TabBarResetHighlightAnimated:state==3];
    AxsHomeBackdropGlassTestRh23TabBarUpdateContentControls(controls,controller);
}
void AxsHomeBackdropGlassTestRh23TabBarResetTracking(UITabBar *bar) {
    if (!bar) return;
    AxsHomeBackdropGlassTestRh23TabBarTrackingState *tracking=objc_getAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarTrackingKey);
    tracking.AxsHomeBackdropGlassTestRh23TabBarActive=NO;
    tracking.AxsHomeBackdropGlassTestRh23TabBarHighlight=NSNotFound;
    tracking.AxsHomeBackdropGlassTestRh23TabBarShouldReselect=NO;
    tracking.AxsHomeBackdropGlassTestRh23TabBarAnchor=0.5;
    objc_setAssociatedObject(bar,&AxsHomeBackdropGlassTestRh23TabBarTrackingKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    AxsHomeBackdropGlassTestRh23TabBarView *port=(id)AxsHomeBackdropGlassTestRh23TabBarPortForBar(bar);
    [port AxsHomeBackdropGlassTestRh23TabBarResetHighlightAnimated:NO];
}
NSDictionary<NSString *,id> *AxsHomeBackdropGlassTestRh23TabBarGeometry(CGRect bounds,NSArray<NSNumber *> *measuredWidths,BOOL compact,BOOL rightToLeft) {
    NSUInteger count=MIN((NSUInteger)5,measuredWidths.count);
    if (count<2 || CGRectIsEmpty(bounds)) return @{ @"platter":[NSValue valueWithCGRect:CGRectZero], @"buttons":@[] };
    CGFloat w=CGRectGetWidth(bounds),h=CGRectGetHeight(bounds);
    if (!isfinite(w) || !isfinite(h) || w<=1 || h<=1) return @{ @"platter":[NSValue valueWithCGRect:CGRectZero], @"buttons":@[] };

    // NativeTabRecipe-27 declares a 274x62 base platter.  Keep that
    // reference width on normal phone bars and only clamp for a genuinely
    // narrower host; do not stretch the capsule to the whole screen.
    CGFloat platterHeight=compact?44.0:62.0;
    CGFloat platterWidth=MIN(274.0,MAX(2.0,w-24.0));
    CGRect platter=CGRectMake((w-platterWidth)*0.5,(h-platterHeight)*0.5,platterWidth,platterHeight);

    CGFloat contentHeight=compact?38.0:54.0;
    CGFloat gap=count>=5?1.0:(count==4?6.0:12.0);
    CGFloat padding=count>=5?0.0:(count==4?8.0:12.0);
    NSMutableArray<NSNumber *> *widths=[NSMutableArray arrayWithCapacity:count];
    CGFloat wanted=0;
    for (NSUInteger i=0;i<count;i++) {
        CGFloat value=MAX(54.0,MIN(128.0,measuredWidths[i].doubleValue));
        [widths addObject:@(value)]; wanted+=value;
    }
    CGFloat available=MAX(0.0,platterWidth-2.0*padding-gap*(count-1));
    CGFloat scale=wanted>available && wanted>0 ? available/wanted : 1.0;
    CGFloat used=wanted*scale+gap*(count-1);
    CGFloat x=CGRectGetMinX(platter)+(platterWidth-used)*0.5;
    CGFloat y=CGRectGetMinY(platter)+(platterHeight-contentHeight)*0.5;
    NSMutableArray<NSValue *> *frames=[NSMutableArray arrayWithCapacity:count];
    for (NSUInteger i=0;i<count;i++) {
        CGFloat itemWidth=MAX(1.0,widths[i].doubleValue*scale);
        [frames addObject:[NSValue valueWithCGRect:CGRectMake(x,y,itemWidth,contentHeight)]];
        x+=itemWidth+gap;
    }
    if (rightToLeft) {
        NSMutableArray<NSValue *> *mirrored=[NSMutableArray arrayWithCapacity:frames.count];
        for (NSValue *value in frames) {
            CGRect f=value.CGRectValue; f.origin.x=w-CGRectGetMaxX(f);
            [mirrored addObject:[NSValue valueWithCGRect:f]];
        }
        frames=mirrored;
    }
    return @{ @"platter":[NSValue valueWithCGRect:platter], @"buttons":[frames copy] };
}

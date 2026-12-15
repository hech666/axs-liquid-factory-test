#import "AxsHomeBackdropGlassTestRootListController.h"
#import "AxsHomeBackdropGlassTestSliderCell.h"
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#include <math.h>

static NSString * const AxsHomeBackdropGlassTestPrefsDomain = @"com.axs.home-backdrop-glass-test";
static NSString * const AxsHomeBackdropGlassTestPrefsChanged = @"com.axs.home-backdrop-glass-test.preferences-changed";

@implementation AxsHomeBackdropGlassTestRootListController
- (NSArray *)specifiers {
    if (!_specifiers)
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
}
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0) return nil;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsHomeBackdropGlassTestPrefsDomain];
    NSDictionary *domain = [defaults persistentDomainForName:AxsHomeBackdropGlassTestPrefsDomain] ?: @{};
    return domain[key] ?: [specifier propertyForKey:@"default"];
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0 || !value) return;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsHomeBackdropGlassTestPrefsDomain];
    NSMutableDictionary *snapshot = [[defaults persistentDomainForName:AxsHomeBackdropGlassTestPrefsDomain] mutableCopy];
    if (!snapshot) snapshot = [NSMutableDictionary dictionary];
    if ([key isEqualToString:@"refractionThickness"] || [key isEqualToString:@"dispersion"] || [key isEqualToString:@"blur"]) {
        double n = [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 0.5;
        if (!isfinite(n)) n = 0.5;
        value = @(fmax(0.0, fmin(1.0, n)));
    }
    NSDictionary<NSString *,NSArray<NSNumber *> *> *ranges = @{
        @"keyboardCornerRadius": @[@0.0,@100.0],
        @"additionsRefractionStrength": @[@10.0,@100.0],
        @"additionsBlurRadius": @[@0.0,@10.0],
        @"additionsEdgeDistance": @[@1.0,@48.0],
        @"additionsOuterEdgeDistance": @[@0.0,@8.0],
        @"additionsMeshCornerResolution": @[@4.0,@14.0]
    };
    NSArray<NSNumber *> *range=ranges[key];
    if (range && [value respondsToSelector:@selector(doubleValue)]) {
        double n=[value doubleValue];
        if (!isfinite(n)) n=([key isEqualToString:@"keyboardCornerRadius"] ? 30.0 : [range[0] doubleValue]);
        n=fmax([range[0] doubleValue],fmin([range[1] doubleValue],n));
        value=@(round(n*100.0)/100.0);
    }
    snapshot[key] = value;
    [defaults setPersistentDomain:snapshot forName:AxsHomeBackdropGlassTestPrefsDomain];
    if (![defaults synchronize]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"设置未保存"
            message:@"偏好设置写入失败，请稍后重试。" preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)AxsHomeBackdropGlassTestPrefsChanged, NULL, NULL, true);
}
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell
    forRowAtIndexPath:(NSIndexPath *)indexPath {
    // This table delegate callback is optional. iOS 16 PSListController may
    // not implement it; an unconditional super send raises an ObjC exception.
    if ([PSListController instancesRespondToSelector:_cmd]) {
        [super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
    }
    if ([cell isKindOfClass:AxsHomeBackdropGlassTestSliderCell.class]) {
        AxsHomeBackdropGlassTestSliderCell *slider=(AxsHomeBackdropGlassTestSliderCell *)cell;
        slider.handler=self;
        [slider axs_homeBackdropGlassTestReloadState];
    }
}
- (double)axs_homeBackdropGlassTestSliderValueForSpecifier:(PSSpecifier *)specifier {
    id value=[self readPreferenceValue:specifier];
    return [value respondsToSelector:@selector(doubleValue)]?[value doubleValue]:0.5;
}
- (void)axs_homeBackdropGlassTestSetSliderValue:(double)value specifier:(PSSpecifier *)specifier {
    if (!isfinite(value)) value=0.5;
    [self setPreferenceValue:@(fmax(0.0,fmin(1.0,value))) specifier:specifier];
}
@end

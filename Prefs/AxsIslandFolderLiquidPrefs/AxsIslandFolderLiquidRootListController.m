#import "AxsIslandFolderLiquidRootListController.h"
#import "AxsIslandFolderLiquidSliderCell.h"
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#include <math.h>

static NSString * const AxsIslandFolderLiquidPrefsDomain = @"com.axs.island-folder-liquid";
static NSString * const AxsIslandFolderLiquidPrefsChanged = @"com.axs.island-folder-liquid.preferences-changed";

@implementation AxsIslandFolderLiquidRootListController
- (NSArray *)specifiers {
    if (!_specifiers)
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    return _specifiers;
}
- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0) return nil;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsIslandFolderLiquidPrefsDomain];
    NSDictionary *domain = [defaults persistentDomainForName:AxsIslandFolderLiquidPrefsDomain] ?: @{};
    return domain[key] ?: [specifier propertyForKey:@"default"];
}
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (key.length == 0 || !value) return;
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:AxsIslandFolderLiquidPrefsDomain];
    NSMutableDictionary *snapshot = [[defaults persistentDomainForName:AxsIslandFolderLiquidPrefsDomain] mutableCopy];
    if (!snapshot) snapshot = [NSMutableDictionary dictionary];
    if ([key isEqualToString:@"refractionThickness"] || [key isEqualToString:@"dispersion"] || [key isEqualToString:@"blur"]) {
        double n = [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : 0.5;
        if (!isfinite(n)) n = 0.5;
        value = @(fmax(0.0, fmin(1.0, n)));
    }
    snapshot[key] = value;
    [defaults setPersistentDomain:snapshot forName:AxsIslandFolderLiquidPrefsDomain];
    if (![defaults synchronize]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"设置未保存"
            message:@"偏好设置写入失败，请稍后重试。" preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge CFStringRef)AxsIslandFolderLiquidPrefsChanged, NULL, NULL, true);
}
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell
    forRowAtIndexPath:(NSIndexPath *)indexPath {
    // This table delegate callback is optional. iOS 16 PSListController may
    // not implement it; an unconditional super send raises an ObjC exception.
    if ([PSListController instancesRespondToSelector:_cmd]) {
        [super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
    }
    if ([cell isKindOfClass:AxsIslandFolderLiquidSliderCell.class]) {
        AxsIslandFolderLiquidSliderCell *slider=(AxsIslandFolderLiquidSliderCell *)cell;
        slider.handler=self;
        [slider axs_islandFolderLiquidReloadState];
    }
}
- (double)axs_islandFolderLiquidSliderValueForSpecifier:(PSSpecifier *)specifier {
    id value=[self readPreferenceValue:specifier];
    return [value respondsToSelector:@selector(doubleValue)]?[value doubleValue]:0.5;
}
- (void)axs_islandFolderLiquidSetSliderValue:(double)value specifier:(PSSpecifier *)specifier {
    if(!isfinite(value))value=0.5;
    [self setPreferenceValue:@(fmax(0.0,fmin(1.0,value))) specifier:specifier];
}
@end

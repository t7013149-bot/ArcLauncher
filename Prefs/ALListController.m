#import "ALListController.h"
#import "ALPrefs.h"

@implementation ALListController

- (NSString *)plistName { return @"Root"; }

- (NSArray *)specifiers {
    if (!_specifiers) _specifiers = [self loadSpecifiersFromPlistName:[self plistName] target:self];
    return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)spec {
    NSString *key = [spec propertyForKey:@"key"];
    id v = key ? ALPrefsLoad()[key] : nil;
    return v ?: [spec propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)spec {
    NSString *key = [spec propertyForKey:@"key"];
    if (!key) return;
    NSMutableDictionary *d = [ALPrefsLoad() mutableCopy];
    if (value) d[key] = value; else [d removeObjectForKey:key];
    NSError *err = nil;
    if (!ALPrefsSave(d, &err)) {
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"保存失败" message:err.localizedDescription ?: @"无法写入配置文件" preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:a animated:YES completion:nil];
    }
}
@end

#import "ALListController.h"
#import "ALPrefs.h"
#import "ALPaths.h"
#import <spawn.h>

@interface ALRootListController : ALListController
@end
@interface ALTriggerListController : ALListController
@end
@interface ALAppearanceListController : ALListController
@end

@implementation ALTriggerListController
- (NSString *)plistName { return @"Trigger"; }
@end

@implementation ALAppearanceListController
- (NSString *)plistName { return @"Appearance"; }
@end

@implementation ALRootListController
- (NSString *)plistName { return @"Root"; }

- (void)alert:(NSString *)title message:(NSString *)msg {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)confirm:(NSString *)title action:(void (^)(void))block {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) { block(); }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)backupConfiguration:(PSSpecifier *)s {
    NSError *e = nil;
    if (ALPrefsBackup(&e)) [self alert:@"已备份" message:nil]; else [self alert:@"备份失败" message:e.localizedDescription];
}

- (void)restoreConfiguration:(PSSpecifier *)s {
    [self confirm:@"用备份覆盖当前配置？" action:^{
        NSError *e = nil;
        if (ALPrefsRestore(&e)) { [self reloadSpecifiers]; [self alert:@"已恢复" message:nil]; }
        else [self alert:@"恢复失败" message:e.localizedDescription ?: @"没有找到备份"];
    }];
}

- (void)resetConfiguration:(PSSpecifier *)s {
    [self confirm:@"恢复默认设置？（保留已添加的 App）" action:^{
        NSError *e = nil;
        if (ALPrefsReset(&e)) { [self reloadSpecifiers]; [self alert:@"已还原" message:nil]; }
        else [self alert:@"还原失败" message:e.localizedDescription];
    }];
}

- (void)respring:(PSSpecifier *)s {
    [self confirm:@"注销 SpringBoard？" action:^{
        NSString *killall = AL_JB(@"/usr/bin/killall");
        pid_t pid;
        const char *argv[] = {killall.fileSystemRepresentation, "-9", "SpringBoard", NULL};
        int rc = posix_spawn(&pid, argv[0], NULL, NULL, (char *const *)argv, NULL);
        if (rc != 0) [self alert:@"注销失败" message:[NSString stringWithFormat:@"posix_spawn: %d", rc]];
    }];
}
@end

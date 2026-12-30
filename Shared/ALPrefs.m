#import "ALPrefs.h"
#import "ALPaths.h"
#import <notify.h>

static NSLock *gLock;

NSString *ALPrefsPath(void) {
    return AL_JB(@"/var/mobile/Library/Preferences/com.ttbo773.arclauncher.plist");
}

static NSString *ALBackupPath(void) {
    return [ALPrefsPath() stringByAppendingString:@".bak"];
}

NSDictionary *ALPrefsLoad(void) {
    NSData *data = [NSData dataWithContentsOfFile:ALPrefsPath()];
    if (!data) return @{};
    id obj = [NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:NULL];
    return [obj isKindOfClass:[NSDictionary class]] ? obj : @{};
}

static BOOL ALWrite(NSDictionary *dict, NSString *path, NSError **error) {
    static dispatch_once_t once; dispatch_once(&once, ^{ gLock = [NSLock new]; });
    [gLock lock];
    NSString *dir = [path stringByDeletingLastPathComponent];
    BOOL ok = [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:error];
    NSData *data = ok ? [NSPropertyListSerialization dataWithPropertyList:dict format:NSPropertyListBinaryFormat_v1_0 options:0 error:error] : nil;
    ok = data && [data writeToFile:path options:NSDataWritingAtomic error:error];
    if (ok) [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions: @0644} ofItemAtPath:path error:NULL];
    [gLock unlock];
    if (!ok) NSLog(@"[ArcLauncher] prefs write failed %@: %@", path, error ? *error : nil);
    return ok;
}

BOOL ALPrefsSave(NSDictionary *dict, NSError **error) {
    BOOL ok = ALWrite(dict ?: @{}, ALPrefsPath(), error);
    if (ok) notify_post(AL_NOTIFY);
    return ok;
}

BOOL ALPrefsBackup(NSError **error) { return ALWrite(ALPrefsLoad(), ALBackupPath(), error); }

BOOL ALPrefsRestore(NSError **error) {
    NSData *data = [NSData dataWithContentsOfFile:ALBackupPath() options:0 error:error];
    if (!data) return NO;
    id obj = [NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:error];
    if (![obj isKindOfClass:[NSDictionary class]]) return NO;
    return ALPrefsSave(obj, error);
}

BOOL ALPrefsReset(NSError **error) {
    NSDictionary *cur = ALPrefsLoad();
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if (cur[@"apps"]) d[@"apps"] = cur[@"apps"]; // keep the app list, reset everything else
    return ALPrefsSave(d, error);
}

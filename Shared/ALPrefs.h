#pragma once
#import <Foundation/Foundation.h>

#define AL_DOMAIN @"com.ttbo773.arclauncher"
#define AL_NOTIFY "com.ttbo773.arclauncher/prefs"

#ifdef __cplusplus
extern "C" {
#endif
/// Real on-disk path of the plist (never the native /var/mobile/Library/Preferences).
NSString *ALPrefsPath(void);
NSDictionary *ALPrefsLoad(void);
/// Atomic write + Darwin notification. Returns NO and fills error on failure (no fallback path).
BOOL ALPrefsSave(NSDictionary *dict, NSError **error);
BOOL ALPrefsBackup(NSError **error);
BOOL ALPrefsRestore(NSError **error);
BOOL ALPrefsReset(NSError **error);
#ifdef __cplusplus
}
#endif

static inline BOOL ALBool(NSDictionary *d, NSString *k, BOOL def) { id v = d[k]; return v ? [v boolValue] : def; }
static inline double ALDouble(NSDictionary *d, NSString *k, double def) { id v = d[k]; return v ? [v doubleValue] : def; }
static inline NSInteger ALInt(NSDictionary *d, NSString *k, NSInteger def) { id v = d[k]; return v ? [v integerValue] : def; }
static inline NSString *ALString(NSDictionary *d, NSString *k, NSString *def) { id v = d[k]; return [v isKindOfClass:[NSString class]] && [v length] ? v : def; }

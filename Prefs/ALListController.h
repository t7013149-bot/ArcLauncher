#pragma once
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>

/// Base controller: values live in the jbroot plist via ALPrefs, never in native cfprefs.
@interface ALListController : PSListController
- (NSString *)plistName;
@end

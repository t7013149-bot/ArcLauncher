#pragma once
#import <UIKit/UIKit.h>

@interface ALFanWindow : UIWindow
+ (instancetype)sharedWindow;   // creates on first call (SpringBoard main thread)
+ (instancetype)existingWindow; // nil until created
- (void)reloadPrefs;
@end

#import <UIKit/UIKit.h>
#import "ALFanWindow.h"
#import "ALPrefs.h"

@interface SpringBoard : UIApplication
@end

%hook SpringBoard
- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [ALFanWindow sharedWindow];
    });
}
%end

static void ALPrefsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{ [[ALFanWindow existingWindow] reloadPrefs]; });
}

%ctor {
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, ALPrefsChanged,
                                    CFSTR(AL_NOTIFY), NULL, CFNotificationSuspensionBehaviorCoalesce);
}

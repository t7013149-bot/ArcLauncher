#pragma once
#import <UIKit/UIKit.h>

/// Full-screen, non-interactive view that draws the fan. Touch tracking is driven by ALFanWindow.
@interface ALFanView : UIView
@property (nonatomic, readonly) BOOL presented;
- (void)presentWithApps:(NSArray<NSString *> *)bundleIDs prefs:(NSDictionary *)prefs corner:(CGPoint)corner leftSide:(BOOL)leftSide;
/// Updates hover state for a point in this view's coordinates. Returns selected index or NSNotFound.
- (NSUInteger)trackPoint:(CGPoint)point;
- (NSString *)selectedBundleID;
- (void)dismissAnimated:(BOOL)animated;
@end

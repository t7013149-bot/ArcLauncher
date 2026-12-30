#import "ALFanWindow.h"
#import "ALFanView.h"
#import "ALPrefs.h"
#import "ALPrivate.h"

@interface ALRootViewController : UIViewController
@end
@implementation ALRootViewController
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskPortrait; }
- (BOOL)shouldAutorotate { return NO; }
@end

static ALFanWindow *gWindow;

@implementation ALFanWindow {
    NSDictionary *_prefs;
    ALFanView *_fan;
    UIPanGestureRecognizer *_pan;
    NSMutableArray<CAShapeLayer *> *_debugLayers;
    BOOL _tracking;
}

+ (instancetype)existingWindow { return gWindow; }

+ (instancetype)sharedWindow {
    if (gWindow) return gWindow;
    UIWindowScene *scene = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) { scene = (UIWindowScene *)s; if (s.activationState == UISceneActivationStateForegroundActive) break; }
    }
    gWindow = scene ? [[ALFanWindow alloc] initWithWindowScene:scene] : [[ALFanWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    return gWindow;
}

- (void)commonSetup {
    self.windowLevel = UIWindowLevelStatusBar + 50;
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    ALRootViewController *vc = [ALRootViewController new];
    vc.view.backgroundColor = UIColor.clearColor;
    self.rootViewController = vc;
    _fan = [[ALFanView alloc] initWithFrame:vc.view.bounds];
    _fan.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [vc.view addSubview:_fan];
    _pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    _pan.maximumNumberOfTouches = 1;
    [vc.view addGestureRecognizer:_pan];
    _debugLayers = [NSMutableArray array];
    [self reloadPrefs];
    self.hidden = NO;
}

- (instancetype)initWithWindowScene:(UIWindowScene *)scene {
    if ((self = [super initWithWindowScene:scene])) [self commonSetup];
    return self;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) [self commonSetup];
    return self;
}

- (BOOL)_canBecomeKeyWindow { return NO; } // never steal key status from apps/keyboard
- (BOOL)canBecomeKeyWindow { return NO; }

- (void)reloadPrefs {
    _prefs = ALPrefsLoad();
    if (ALBool(_prefs, @"debugMode", NO)) NSLog(@"[ArcLauncher] prefs reloaded: %@", _prefs);
    [self updateDebugOverlay];
}

#pragma mark - Trigger regions

- (BOOL)enabled { return ALBool(_prefs, @"enabled", YES); }

/// arcSide: 1 = bottom-left, 0 = bottom-right, 2 = both (same values as the familiar setting).
- (NSArray<NSNumber *> *)activeSides {
    NSInteger side = ALInt(_prefs, @"arcSide", 0);
    if (side == 2) return @[@NO, @YES];
    return @[@(side == 1)];
}

- (CGPoint)cornerForLeft:(BOOL)left {
    CGRect b = self.bounds;
    CGFloat ox = ALDouble(_prefs, @"arcOffsetX", 0), oy = ALDouble(_prefs, @"arcOffsetY", 0);
    return CGPointMake(left ? ox : b.size.width - ox, b.size.height - oy);
}

- (BOOL)point:(CGPoint)p inRegionLeft:(BOOL)left {
    CGPoint c = [self cornerForLeft:left];
    CGFloat r = ALDouble(_prefs, @"arcRadius", 50);
    CGFloat dx = left ? p.x - c.x : c.x - p.x, dy = c.y - p.y;
    if (dx < -r * 0.2 || dy < -r * 0.2) return NO; // small tolerance past the corner
    if (ALInt(_prefs, @"arcShape", 0) == 1) return dx <= r && dy <= r;
    return hypot(MAX(dx, 0), MAX(dy, 0)) <= r;
}

- (NSNumber *)sideForPoint:(CGPoint)p {
    for (NSNumber *left in [self activeSides]) if ([self point:p inRegionLeft:left.boolValue]) return left;
    return nil;
}

- (BOOL)isLocked {
    Class cls = NSClassFromString(@"SBLockScreenManager");
    return cls && [[cls sharedInstance] respondsToSelector:@selector(isUILocked)] && [[cls sharedInstance] isUILocked];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (_tracking || _fan.presented) return self.rootViewController.view;
    if (![self enabled] || [self isLocked]) return nil;
    return [self sideForPoint:point] ? self.rootViewController.view : nil;
}

- (void)updateDebugOverlay {
    for (CAShapeLayer *l in _debugLayers) [l removeFromSuperlayer];
    [_debugLayers removeAllObjects];
    if (!ALBool(_prefs, @"debugMode", NO) || ![self enabled]) return;
    CGFloat r = ALDouble(_prefs, @"arcRadius", 50);
    for (NSNumber *left in [self activeSides]) {
        CGPoint c = [self cornerForLeft:left.boolValue];
        UIBezierPath *path;
        if (ALInt(_prefs, @"arcShape", 0) == 1) {
            path = [UIBezierPath bezierPathWithRect:CGRectMake(left.boolValue ? c.x : c.x - r, c.y - r, r, r)];
        } else {
            path = [UIBezierPath bezierPath];
            [path moveToPoint:c];
            [path addArcWithCenter:c radius:r startAngle:left.boolValue ? -M_PI_2 : M_PI endAngle:left.boolValue ? 0 : M_PI * 1.5 clockwise:YES];
            [path closePath];
        }
        CAShapeLayer *l = [CAShapeLayer layer];
        l.path = path.CGPath;
        l.fillColor = [UIColor colorWithRed:1 green:0.2 blue:0.2 alpha:0.28].CGColor;
        [self.rootViewController.view.layer addSublayer:l];
        [_debugLayers addObject:l];
    }
}

#pragma mark - Gesture

- (void)handlePan:(UIPanGestureRecognizer *)g {
    CGPoint p = [g locationInView:self.rootViewController.view];
    switch (g.state) {
        case UIGestureRecognizerStateBegan: {
            CGPoint startPt = CGPointMake(p.x - [g translationInView:g.view].x, p.y - [g translationInView:g.view].y);
            NSNumber *left = [self sideForPoint:startPt] ?: [self activeSides].firstObject;
            NSArray *apps = [_prefs[@"apps"] isKindOfClass:[NSArray class]] ? _prefs[@"apps"] : @[];
            if (ALBool(_prefs, @"debugMode", NO)) NSLog(@"[ArcLauncher] open side=%@ apps=%lu", left.boolValue ? @"L" : @"R", (unsigned long)apps.count);
            _tracking = YES;
            [_fan presentWithApps:apps prefs:_prefs corner:[self cornerForLeft:left.boolValue] leftSide:left.boolValue];
            [_fan trackPoint:p];
            break;
        }
        case UIGestureRecognizerStateChanged:
            [_fan trackPoint:p];
            break;
        case UIGestureRecognizerStateEnded: {
            [_fan trackPoint:p];
            NSString *bid = [_fan selectedBundleID];
            _tracking = NO;
            [_fan dismissAnimated:YES];
            if (bid) {
                if (ALBool(_prefs, @"debugMode", NO)) NSLog(@"[ArcLauncher] launch %@", bid);
                [UIApplication.sharedApplication launchApplicationWithIdentifier:bid suspended:NO];
            }
            break;
        }
        default:
            _tracking = NO;
            [_fan dismissAnimated:YES];
            break;
    }
}
@end

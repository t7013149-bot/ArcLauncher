#import "ALFanView.h"
#import "ALPrefs.h"
#import "ALPrivate.h"

UIColor *ALColorFromHex(NSString *hex, UIColor *fallback) {
    NSString *s = [[hex ?: @"" stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] uppercaseString];
    if ([s hasPrefix:@"#"]) s = [s substringFromIndex:1];
    if (s.length != 6 && s.length != 8) return fallback;
    unsigned long long v = 0;
    if (![[NSScanner scannerWithString:s] scanHexLongLong:&v]) return fallback;
    CGFloat a = 1.0;
    if (s.length == 8) { a = (v & 0xFF) / 255.0; v >>= 8; }
    return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0 green:((v >> 8) & 0xFF) / 255.0 blue:(v & 0xFF) / 255.0 alpha:a];
}

@interface ALFanItem : NSObject
@property (nonatomic, copy) NSString *bundleID;
@property (nonatomic, strong) UIView *container;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic) CGPoint center;
@end
@implementation ALFanItem
@end

@implementation ALFanView {
    NSMutableArray<ALFanItem *> *_items;
    CAGradientLayer *_dim;
    UIImageView *_preview;
    NSUInteger _selected;
    CGPoint _corner;
    CGFloat _iconSize;
    UIColor *_selColor;
    BOOL _haptic;
    UIImpactFeedbackGenerator *_feedback;
    NSCache *_iconCache;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.hidden = YES;
        _items = [NSMutableArray array];
        _iconCache = [NSCache new];
        _selected = NSNotFound;
        _dim = [CAGradientLayer layer];
        [self.layer addSublayer:_dim];
        _preview = [[UIImageView alloc] initWithFrame:CGRectZero];
        _preview.contentMode = UIViewContentModeScaleAspectFit;
        _preview.alpha = 0;
        _preview.layer.shadowColor = UIColor.blackColor.CGColor;
        _preview.layer.shadowOpacity = 0.35;
        _preview.layer.shadowRadius = 12;
        [self addSubview:_preview];
    }
    return self;
}

- (UIImage *)iconFor:(NSString *)bid {
    UIImage *img = [_iconCache objectForKey:bid];
    if (!img) {
        img = [UIImage _applicationIconImageForBundleIdentifier:bid format:2 scale:UIScreen.mainScreen.scale];
        if (img) [_iconCache setObject:img forKey:bid];
    }
    return img;
}

- (void)presentWithApps:(NSArray<NSString *> *)ids prefs:(NSDictionary *)p corner:(CGPoint)corner leftSide:(BOOL)left {
    [self.layer removeAllAnimations];
    for (ALFanItem *it in _items) [it.container removeFromSuperview];
    [_items removeAllObjects];
    _selected = NSNotFound;
    _corner = corner;
    self.frame = self.superview.bounds;

    // Settings (names and defaults follow the ARC options the user is used to).
    double start = ALDouble(p, @"arcMenuStartAngle", 180.0);
    double sweep = MAX(30.0, MIN(180.0, ALDouble(p, @"arcMenuSweepAngle", 90.0)));
    double r0 = ALDouble(p, @"fanMenuFirstLayerRadius", 140.0);
    double spacing = ALDouble(p, @"fanMenuLayerSpacing", 48.0);
    _iconSize = ALDouble(p, @"fanMenuIconSize", 30.0);
    double itemGap = ALDouble(p, @"fanMenuItemSpacing", 8.0);
    BOOL plate = ALBool(p, @"fanMenuCircularBackground", YES);
    BOOL clip = ALBool(p, @"fanMenuClipIconsToCircle", YES);
    double plateAlpha = ALDouble(p, @"fanMenuCircularBackgroundAlpha", 0.4);
    double crop = MAX(0.0, MIN(0.3, ALDouble(p, @"fanMenuCircleCropInsetRatio", 0.0)));
    UIColor *plateColor = ALColorFromHex(ALString(p, @"fanMenuCircularBackgroundColor", @"#FFFFFF"), UIColor.whiteColor);
    _selColor = ALColorFromHex(ALString(p, @"selectedItemColor", @"#3DBDFF"), [UIColor colorWithRed:0.24 green:0.74 blue:1 alpha:1]);
    _haptic = ALBool(p, @"fanMenuHapticEnabled", NO);
    NSInteger style = ALInt(p, @"fanMenuHapticStyle", 1);
    UIImpactFeedbackStyle fs = style == 0 ? UIImpactFeedbackStyleHeavy : (style == 2 ? UIImpactFeedbackStyleLight : UIImpactFeedbackStyleMedium);
    _feedback = _haptic ? [[UIImpactFeedbackGenerator alloc] initWithStyle:fs] : nil;
    [_feedback prepare];

    // Dim / gradient backdrop.
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    _dim.frame = self.bounds;
    if (ALBool(p, @"fanMenuGradientBackground", NO)) {
        UIColor *a = ALColorFromHex(ALString(p, @"fanMenuGradientStartColor", @"#000000"), UIColor.blackColor);
        UIColor *b = ALColorFromHex(ALString(p, @"fanMenuGradientEndColor", @"#000000"), UIColor.blackColor);
        _dim.colors = @[(id)[a colorWithAlphaComponent:0.15].CGColor, (id)[b colorWithAlphaComponent:0.7].CGColor];
    } else {
        _dim.colors = @[(id)[UIColor colorWithWhite:0 alpha:0.45].CGColor, (id)[UIColor colorWithWhite:0 alpha:0.45].CGColor];
    }
    _dim.opacity = 0;
    [CATransaction commit];

    // Layout: fill layer by layer along the arc.
    CGFloat plateSize = plate ? _iconSize * 1.32 : _iconSize;
    NSUInteger idx = 0, layer = 0;
    while (idx < ids.count && layer < 12) {
        double r = r0 + layer * spacing;
        double arcLen = r * sweep * M_PI / 180.0;
        NSUInteger cap = MAX(1, (NSUInteger)floor(arcLen / (plateSize + itemGap)));
        NSUInteger n = MIN(cap, ids.count - idx);
        for (NSUInteger i = 0; i < n; i++, idx++) {
            double deg = start - sweep * ((double)i + 0.5) / (double)n; // clockwise from start, right-hand reference
            if (left) deg = 180.0 - deg;                              // mirror for the left corner
            double rad = deg * M_PI / 180.0;
            CGPoint c = CGPointMake(corner.x + r * cos(rad), corner.y - r * sin(rad));

            ALFanItem *it = [ALFanItem new];
            it.bundleID = ids[idx];
            it.center = c;
            UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, plateSize, plateSize)];
            box.layer.cornerRadius = plateSize / 2;
            if (plate) box.backgroundColor = [plateColor colorWithAlphaComponent:plateAlpha];
            UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake((plateSize - _iconSize) / 2, (plateSize - _iconSize) / 2, _iconSize, _iconSize)];
            iv.image = [self iconFor:it.bundleID];
            iv.contentMode = UIViewContentModeScaleAspectFill;
            iv.layer.cornerRadius = clip ? _iconSize / 2 : _iconSize * 0.225;
            iv.layer.masksToBounds = YES;
            if (crop > 0) iv.layer.contentsRect = CGRectMake(crop, crop, 1 - 2 * crop, 1 - 2 * crop);
            [box addSubview:iv];
            it.iconView = iv;
            it.container = box;
            box.center = corner;
            box.transform = CGAffineTransformMakeScale(0.2, 0.2);
            box.alpha = 0;
            [self insertSubview:box belowSubview:_preview];
            [_items addObject:it];
        }
        layer++;
    }

    self.hidden = NO;
    _presented = YES;
    _dim.opacity = 1;
    [UIView animateWithDuration:0.18 animations:^{ self->_dim.opacity = 1; }];
    [_items enumerateObjectsUsingBlock:^(ALFanItem *it, NSUInteger i, BOOL *stop) {
        [UIView animateWithDuration:0.32 delay:MIN(0.12, i * 0.006) usingSpringWithDamping:0.78 initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState
                         animations:^{ it.container.center = it.center; it.container.transform = CGAffineTransformIdentity; it.container.alpha = 1; }
                         completion:nil];
    }];
}

- (void)setItem:(ALFanItem *)it selected:(BOOL)sel {
    CALayer *l = it.container.layer;
    l.borderWidth = sel ? 2.5 : 0;
    l.borderColor = _selColor.CGColor;
    l.shadowColor = _selColor.CGColor;
    l.shadowOpacity = sel ? 0.9 : 0;
    l.shadowRadius = sel ? 8 : 0;
    l.shadowOffset = CGSizeZero;
    [UIView animateWithDuration:0.15 animations:^{
        it.container.transform = sel ? CGAffineTransformMakeScale(1.3, 1.3) : CGAffineTransformIdentity;
    }];
}

- (NSUInteger)trackPoint:(CGPoint)pt {
    if (!_presented) return NSNotFound;
    NSUInteger best = NSNotFound; CGFloat bestD = _iconSize * 0.85;
    for (NSUInteger i = 0; i < _items.count; i++) {
        CGFloat d = hypot(pt.x - _items[i].center.x, pt.y - _items[i].center.y);
        if (d < bestD) { bestD = d; best = i; }
    }
    if (best == _selected) return best;
    if (_selected != NSNotFound) [self setItem:_items[_selected] selected:NO];
    _selected = best;
    if (best != NSNotFound) {
        [self setItem:_items[best] selected:YES];
        [_feedback impactOccurred];
        [_feedback prepare];
        CGFloat ps = MAX(72.0, _iconSize * 2.2);
        _preview.image = _items[best].iconView.image;
        _preview.layer.cornerRadius = ps / 2;
        _preview.layer.masksToBounds = NO;
        _preview.frame = CGRectMake((self.bounds.size.width - ps) / 2, self.bounds.size.height * 0.37 - ps / 2, ps, ps);
        _preview.transform = CGAffineTransformMakeScale(0.85, 0.85);
        [UIView animateWithDuration:0.18 animations:^{ self->_preview.alpha = 1; self->_preview.transform = CGAffineTransformIdentity; }];
    } else {
        [UIView animateWithDuration:0.12 animations:^{ self->_preview.alpha = 0; }];
    }
    return best;
}

- (NSString *)selectedBundleID {
    return _selected == NSNotFound ? nil : _items[_selected].bundleID;
}

- (void)dismissAnimated:(BOOL)animated {
    if (!_presented) return;
    _presented = NO;
    NSArray *items = [_items copy];
    CGPoint corner = _corner;
    void (^hide)(void) = ^{
        self->_dim.opacity = 0;
        self->_preview.alpha = 0;
        for (ALFanItem *it in items) { it.container.alpha = 0; it.container.center = corner; it.container.transform = CGAffineTransformMakeScale(0.2, 0.2); }
    };
    void (^done)(BOOL) = ^(BOOL f) {
        if (self->_presented) return; // re-opened meanwhile
        for (ALFanItem *it in items) [it.container removeFromSuperview];
        self.hidden = YES;
    };
    if (animated) [UIView animateWithDuration:0.2 animations:hide completion:done];
    else { hide(); done(YES); }
    _selected = NSNotFound;
}
@end

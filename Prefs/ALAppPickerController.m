#import <Preferences/PSViewController.h>
#import <UIKit/UIKit.h>
#import "ALPrefs.h"

@interface LSApplicationProxy : NSObject
@property (nonatomic, readonly) NSString *applicationIdentifier;
@property (nonatomic, readonly) NSString *localizedName;
@property (nonatomic, readonly) NSArray *appTags;
@property (nonatomic, readonly) NSString *applicationType;
@end
@interface LSApplicationWorkspace : NSObject
+ (instancetype)defaultWorkspace;
- (NSArray<LSApplicationProxy *> *)allInstalledApplications;
@end
@interface UIImage (ALPrivate)
+ (UIImage *)_applicationIconImageForBundleIdentifier:(NSString *)bundleIdentifier format:(int)format scale:(CGFloat)scale;
@end

/// One screen to choose and order the apps in the fan (section 0 = in the fan, drag to sort).
@interface ALAppPickerController : PSViewController <UITableViewDataSource, UITableViewDelegate, UISearchResultsUpdating>
@end

@implementation ALAppPickerController {
    UITableView *_table;
    NSMutableArray<NSString *> *_selected;
    NSArray<LSApplicationProxy *> *_all;
    NSDictionary<NSString *, NSString *> *_names;
    NSString *_filter;
    NSCache *_icons;
}

- (void)loadView {
    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    _table.dataSource = self;
    _table.delegate = self;
    _table.editing = YES;
    _table.allowsSelectionDuringEditing = YES;
    self.view = _table;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"扇形 App";
    _icons = [NSCache new];
    NSArray *saved = [ALPrefsLoad()[@"apps"] isKindOfClass:[NSArray class]] ? ALPrefsLoad()[@"apps"] : @[];
    _selected = [saved mutableCopy];
    NSMutableArray *apps = [NSMutableArray array];
    NSMutableDictionary *names = [NSMutableDictionary dictionary];
    for (LSApplicationProxy *p in [[NSClassFromString(@"LSApplicationWorkspace") defaultWorkspace] allInstalledApplications]) {
        if (!p.applicationIdentifier || [p.appTags containsObject:@"hidden"]) continue;
        [apps addObject:p];
        names[p.applicationIdentifier] = p.localizedName ?: p.applicationIdentifier;
    }
    _all = [apps sortedArrayUsingComparator:^NSComparisonResult(LSApplicationProxy *a, LSApplicationProxy *b) {
        return [names[a.applicationIdentifier] localizedStandardCompare:names[b.applicationIdentifier]];
    }];
    _names = names;
    UISearchController *sc = [[UISearchController alloc] initWithSearchResultsController:nil];
    sc.searchResultsUpdater = self;
    sc.obscuresBackgroundDuringPresentation = NO;
    sc.searchBar.placeholder = @"搜索 App";
    self.navigationItem.searchController = sc;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
}

- (void)updateSearchResultsForSearchController:(UISearchController *)sc {
    _filter = sc.searchBar.text.length ? sc.searchBar.text : nil;
    [_table reloadData];
}

- (NSArray<LSApplicationProxy *> *)available {
    NSMutableArray *r = [NSMutableArray array];
    for (LSApplicationProxy *p in _all) {
        if ([_selected containsObject:p.applicationIdentifier]) continue;
        if (_filter && [_names[p.applicationIdentifier] rangeOfString:_filter options:NSCaseInsensitiveSearch].location == NSNotFound
            && [p.applicationIdentifier rangeOfString:_filter options:NSCaseInsensitiveSearch].location == NSNotFound) continue;
        [r addObject:p];
    }
    return r;
}

- (void)save {
    NSMutableDictionary *d = [ALPrefsLoad() mutableCopy];
    d[@"apps"] = [_selected copy];
    ALPrefsSave(d, NULL);
}

- (UIImage *)iconFor:(NSString *)bid {
    UIImage *img = [_icons objectForKey:bid];
    if (!img) {
        img = [UIImage _applicationIconImageForBundleIdentifier:bid format:0 scale:UIScreen.mainScreen.scale];
        if (img) [_icons setObject:img forKey:bid];
    }
    return img;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s { return s == 0 ? @"已添加（拖动排序）" : @"可添加"; }
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s { return s == 0 ? @"排在前面的 App 在最内层，从起始角度开始排列。" : nil; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return s == 0 ? _selected.count : [self available].count; }

- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"app"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"app"];
    NSString *bid = ip.section == 0 ? _selected[ip.row] : [self available][ip.row].applicationIdentifier;
    c.textLabel.text = _names[bid] ?: bid;
    c.detailTextLabel.text = bid;
    c.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    c.imageView.image = [self iconFor:bid];
    return c;
}

- (UITableViewCellEditingStyle)tableView:(UITableView *)t editingStyleForRowAtIndexPath:(NSIndexPath *)ip {
    return ip.section == 0 ? UITableViewCellEditingStyleDelete : UITableViewCellEditingStyleInsert;
}

- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (ip.section == 0) [_selected removeObjectAtIndex:ip.row];
    else [_selected addObject:[self available][ip.row].applicationIdentifier];
    [self save];
    [t reloadData];
}

- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 1) [self tableView:t commitEditingStyle:UITableViewCellEditingStyleInsert forRowAtIndexPath:ip];
}

- (BOOL)tableView:(UITableView *)t canMoveRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 0; }

- (NSIndexPath *)tableView:(UITableView *)t targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)from toProposedIndexPath:(NSIndexPath *)to {
    if (to.section != 0) return [NSIndexPath indexPathForRow:MAX((NSInteger)_selected.count - 1, 0) inSection:0];
    return to;
}

- (void)tableView:(UITableView *)t moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    NSString *bid = _selected[from.row];
    [_selected removeObjectAtIndex:from.row];
    [_selected insertObject:bid atIndex:to.row];
    [self save];
}
@end

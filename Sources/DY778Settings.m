// 项目许可见 LICENSE，第三方声明见 NOTICE。
#import "DY778LiveTaskTiming.h"
#import "DY778FansCheckin.h"
#import "DY778FansCheckinPolicy.h"
#import "DY778LiveEntryAppearance.h"
#import "DY778LiveEntryAsset.h"
#import "DY778AccountScope.h"
#import "DY778LivePoints.h"
#import "DY778LivePointsPolicy.h"
#import "DY778Storage.h"
#import "DY778DrawReminderPolicy.h"
#import "DY778SettingsSearch.h"
#import "DY778Enhancements.h"
#import "DY778RadarUI.h"
#import "DY778Core.h"
#import "DY778QuickSettings.h"
#import "DY778ToastPreferences.h"
#import "DY778AccountSwitch.h"
#import "DY778CommentColor.h"
#import "DY778CommentVisibility.h"
#import "DY778AudioBoost.h"
#import "DY778TabBarLabels.h"
#import "DY778CommentStyleEditor.h"
#import "DY778AIComment.h"
#import "DY778AICommentToolbar.h"
#import "DY778ButtonAsset.h"
#import "DY778LiveIdentity.h"
#import "DY778LiveAnalysis.h"
#import "DY778LiveAnalysisDisplay.h"
#import "DY778LiveAnalysisSession.h"
#import "DY778Backup.h"
#import "DY778Recall.h"
#import "DY778EditHistory.h"
#import "DY778LuckyBag.h"
#import "DY778MessageUI.h"
#import "DY778Avatar.h"
#import "DY778FansRowCell.h"
#import "DY778Help.h"
#import "DY778RecallNotifications.h"
#import "DY778CacheCleaner.h"
#import "DY778LiveLikePolicy.h"
#import "DY778LiveGuest.h"
#import "DY778LiveTools.h"
#import "DY778LiveGuestBrowser.h"
#import "DY778LiveAppearance.h"
#import "DY778LiveAnalysisAppearance.h"
#import "DY778LiveClockStyle.h"
#import "DY778FansLevelBadge.h"
#import "DY778FansLibraryUI.h"
#import "DY778LiveEntries.h"
#import "DY778ShareParser.h"
#import "DY778SettingsPolicy.h"
#import "DY778DisplayStats.h"
#import "DY778Spark.h"
#import "DY778ListClear.h"
#import "DY778RedEnvelope.h"
#import "DY778SuperLucky.h"
#import "DY778UsageNotice.h"
#import "DY778Purify.h"
#import <QuartzCore/QuartzCore.h>
#import <math.h>

static UIImage *DY778EntryIcon(void);
static NSString *DY778BuildTimeLabel(void) {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:8 * 60 * 60];
    BOOL seconds=DY778BuildTime.length==19;
    formatter.dateFormat = seconds ? @"yyyy-MM-dd HH:mm:ss" : @"yyyy-MM-dd HH:mm";
    NSDate *date = [formatter dateFromString:DY778BuildTime];
    if (!date) return DY778BuildTime;
    formatter.dateFormat = seconds ? @"yyyy年M月d日 HH:mm:ss" : @"yyyy年M月d日 HH:mm";
    return [[formatter stringFromDate:date] stringByAppendingString:@"（UTC+8）"];
}

static NSDictionary *DY778Row(NSString *title, NSString *subtitle, NSString *kind, NSString *key, NSString *icon) {
    return @{@"title": title ?: @"", @"subtitle": subtitle ?: @"", @"kind": kind, @"key": key, @"icon": icon ?: @"circle"};
}
static NSDictionary *DY778Options(NSString *title, NSString *key, NSArray *labels, NSArray *values) {
    NSMutableDictionary *row = [DY778Row(title, @"", @"choice", key, @"slider.horizontal.3") mutableCopy];
    row[@"labels"] = labels; row[@"values"] = values; return row;
}
static NSDictionary *DY778Range(NSString *title, NSString *key, double low, double high, NSString *unit) {
    NSMutableDictionary *row = [DY778Row(title, @"", @"slider", key, @"slider.horizontal.3") mutableCopy];
    row[@"min"] = @(low); row[@"max"] = @(high); row[@"unit"] = unit; return row;
}
static NSDictionary *DY778Section(NSString *title, NSString *footer, NSArray *rows) {
    return @{@"title": title, @"footer": footer ?: @"", @"rows": rows};
}
static BOOL DY778TimingNumberKey(NSString *key) {
    return [key hasSuffix:@".entrySeconds"] || [key hasSuffix:@".remainingSeconds"];
}
static NSDictionary *DY778TimingSection(NSString *prefix) {
    BOOL points=[prefix isEqual:@"livePoints"];
    NSString *key=[prefix stringByAppendingString:@".timing"], *mode=DY778String(key);
    NSArray *labels=points ? @[@"立即领取",@"当日结束前领取",@"入场延时领取"] : @[@"立即参与",@"倒计时参与",@"入场延时参与"];
    NSMutableArray *rows=[NSMutableArray arrayWithObject:DY778Options(@"开始方式",key,labels,@[@"immediate",@"remaining",@"entry"])];
    NSString *note=points ? @"默认入场后立即检查，只领取官方标为可领的档位。" : @"默认立即开始自动处理，仍遵循操作等待时间与官方参与条件。";
    if ([mode isEqual:@"remaining"]) {
        note=points ? @"以北京时间每天 00:00 为界。当日剩余时间不超过设定秒数时开始检查，请在此期间保持直播间可见。" : @"每场独立计时，倒计时不超过设定秒数时开始。没有可靠倒计时会继续等待，请为操作和资格核对预留时间。";
        [rows addObject:DY778Row(points ? @"当日剩余秒数" : @"活动剩余秒数",@"1–86400 秒，默认 30 秒",@"number",[prefix stringByAppendingString:@".remainingSeconds"],@"timer")];
    } else if ([mode isEqual:@"entry"]) {
        note=@"入场达到设定时长后开始，同一直播间后续任务无需再等。换房或换账号重新计时。";
        [rows addObject:DY778Row(@"入场等待秒数",@"1–86400 秒，默认 10 秒",@"number",[prefix stringByAppendingString:@".entrySeconds"],@"clock")];
    }
    return DY778Section(points ? @"自动领取时机" : @"自动参与时机",note,rows);
}
static BOOL DY778StyleRowEnabled(NSDictionary *row) {
    NSString *key=row[@"key"];
    if ([row[@"kind"] isEqual:@"commentSymbol"] || [key isEqual:@"resetCommentSymbols"] || [key isEqual:@"addCommentSymbol"])
        return [DY778String(@"comments.publishColor") isEqual:@"symbols"];
    if ([key isEqual:@"comments.presetType"] || [key isEqual:@"comments.presetPattern"])
        return [DY778String(@"comments.publishColor") isEqual:@"preset"];
    return YES;
}

static NSAttributedString *DY778CommentRenderedSample(NSString *sample) {
    NSString *mode=DY778String(@"comments.publishColor");
    if ([mode isEqual:@"preset"]) return DY778CommentPresetStylePreview(sample,
        (NSInteger)DY778Number(@"comments.presetType"),DY778String(@"comments.presetPattern"));
    return DY778CommentStylePreview(sample,[DY778Preferences() objectForKey:@"comments.colorSymbols"],
        [mode isEqualToString:@"symbols"]);
}

static NSString *DY778CommentPreviewIssue(NSString *sample) {
    if (![DY778String(@"comments.publishColor") isEqual:@"preset"]) return nil;
    NSDictionary *plan=DY778CommentPresetPreview(sample,(NSInteger)DY778Number(@"comments.presetType"),
        DY778String(@"comments.presetPattern"));
    return [plan[@"error"] isKindOfClass:NSString.class] ? plan[@"error"] : nil;
}

@interface DY778SliderCell : UITableViewCell
@property(nonatomic, strong) UILabel *name;
@property(nonatomic, strong) UILabel *valueLabel;
@property(nonatomic, strong) UISlider *slider;
@property(nonatomic, copy) NSString *preferenceKey;
@property(nonatomic, copy) NSString *unit;
@end
@implementation DY778SliderCell
- (instancetype)init {
    if ((self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil])) {
        self.backgroundColor = DY778CardBackground(); self.selectionStyle = UITableViewCellSelectionStyleNone;
        _name = [UILabel new]; _name.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
        _name.adjustsFontForContentSizeCategory = YES; _name.numberOfLines = 0; _name.textColor = UIColor.labelColor;
        _valueLabel = [UILabel new]; _valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightMedium];
        _valueLabel.textColor = DY778Accent();
        [_valueLabel setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        UIStackView *top = [[UIStackView alloc] initWithArrangedSubviews:@[_name, _valueLabel]]; top.spacing = 12;
        _slider = [UISlider new]; _slider.minimumTrackTintColor = DY778Accent();
        [_slider addTarget:self action:@selector(changed:) forControlEvents:UIControlEventValueChanged];
        [_slider addTarget:self action:@selector(trackingEnded:) forControlEvents:UIControlEventTouchUpInside|UIControlEventTouchUpOutside|UIControlEventTouchCancel];
        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[top, _slider]];
        stack.axis = UILayoutConstraintAxisVertical; stack.spacing = 7; stack.translatesAutoresizingMaskIntoConstraints = NO;
        [self.contentView addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[
            [stack.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:20],
            [stack.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-20],
            [stack.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:15],
            [stack.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-12],
            [_slider.heightAnchor constraintGreaterThanOrEqualToConstant:44]
        ]];
    }
    return self;
}
- (void)updateValue {
    if ([self.unit isEqualToString:@"%"])
        self.valueLabel.text = [NSString stringWithFormat:@"%.0f%%", self.slider.value * 100];
    else if ([self.unit isEqualToString:@"pt"])
        self.valueLabel.text = [NSString stringWithFormat:@"%.0f pt", self.slider.value];
    else if ([@[@"liveInfo.refresh",@"seatAudience.refresh"] containsObject:self.preferenceKey])
        self.valueLabel.text = [NSString stringWithFormat:@"%.0f 秒", roundf(self.slider.value)];
    else self.valueLabel.text = [NSString stringWithFormat:@"%.1f 秒", self.slider.value];
    self.slider.accessibilityValue = self.valueLabel.text;
}
- (void)changed:(UISlider *)slider {
    float value = [self.unit isEqualToString:@"pt"] ? roundf(slider.value) : roundf(slider.value * 100) / 100;
    if ([self.preferenceKey isEqualToString:@"liveLike.interval"]) value = DY778LiveLikeInterval(slider.value);
    if ([self.preferenceKey isEqualToString:@"liveLike.pause"]) value = DY778LiveLikePause(slider.value);
    if ([self.preferenceKey isEqual:@"liveInfo.refresh"] || [self.preferenceKey isEqual:@"seatAudience.refresh"]) value = roundf(slider.value);
    if (!slider.tracking) slider.value = value;
    [self updateValue];
    if (fabs(DY778Number(self.preferenceKey)-value)>.00001) DY778Set(self.preferenceKey, @(value));
}
- (void)trackingEnded:(UISlider *)slider {
    [self changed:slider];
    slider.value=DY778Number(self.preferenceKey); [self updateValue];
}
@end

@interface DY778CommentSampleEditor : UIViewController
@property(nonatomic,copy) NSString *initialSample;
@property(nonatomic,strong) UITextField *input;
@property(nonatomic,strong) UILabel *result;
@property(nonatomic,strong) UILabel *issue;
@end

@implementation DY778CommentSampleEditor
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=@"编辑示例";
    self.view.backgroundColor=DY778Background();
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"保存" style:UIBarButtonItemStyleDone target:self action:@selector(saveSample)];
    self.input=[UITextField new];
    self.input.text=self.initialSample;
    self.input.accessibilityLabel=@"示例文字";
    self.input.placeholder=@"留空恢复默认示例";
    self.input.borderStyle=UITextBorderStyleRoundedRect;
    self.input.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.input.adjustsFontForContentSizeCategory=YES;
    self.input.smartQuotesType=UITextSmartQuotesTypeNo;
    self.input.smartDashesType=UITextSmartDashesTypeNo;
    self.input.autocorrectionType=UITextAutocorrectionTypeNo;
    [self.input addTarget:self action:@selector(updateSample) forControlEvents:UIControlEventEditingChanged];
    UILabel *heading=[UILabel new];
    heading.text=@"发送预览"; heading.textColor=UIColor.secondaryLabelColor;
    heading.font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    self.result=[UILabel new]; self.result.numberOfLines=0;
    self.result.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    self.result.adjustsFontForContentSizeCategory=YES;
    self.issue=[UILabel new]; self.issue.numberOfLines=0;
    self.issue.font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    self.issue.adjustsFontForContentSizeCategory=YES; self.issue.textColor=UIColor.secondaryLabelColor;
    UIStackView *card=[[UIStackView alloc] initWithArrangedSubviews:@[self.input,heading,self.result,self.issue]];
    card.axis=UILayoutConstraintAxisVertical; card.spacing=12; card.layoutMarginsRelativeArrangement=YES;
    card.directionalLayoutMargins=NSDirectionalEdgeInsetsMake(16,16,16,16);
    card.backgroundColor=DY778CardBackground(); card.layer.cornerRadius=16;
    card.translatesAutoresizingMaskIntoConstraints=NO;
    [self.view addSubview:card];
    UILayoutGuide *area=self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[[card.leadingAnchor constraintEqualToAnchor:area.leadingAnchor constant:16],
        [card.trailingAnchor constraintEqualToAnchor:area.trailingAnchor constant:-16],
        [card.topAnchor constraintEqualToAnchor:area.topAnchor constant:16],
        [self.input.heightAnchor constraintGreaterThanOrEqualToConstant:44]]];
    [self updateSample];
}
- (void)updateSample {
    self.result.attributedText=DY778CommentRenderedSample(self.input.text ?: @"");
    self.issue.text=DY778CommentPreviewIssue(self.input.text ?: @"");
    self.issue.hidden=!self.issue.text.length;
}
- (void)saveSample {
    DY778Set(@"comments.colorSample",self.input.text ?: @"");
    if (self.navigationController.viewControllers.count>1) [self.navigationController popViewControllerAnimated:YES];
    else [self dismissViewControllerAnimated:YES completion:nil];
}
@end

@interface DY778SettingsViewController : UITableViewController <UIColorPickerViewControllerDelegate, UISearchBarDelegate>
@property(nonatomic, copy) NSString *page;
@property(nonatomic,strong) UISearchBar *featureSearch;
@property(nonatomic) BOOL giftRefreshQueued;
@property(nonatomic,copy) NSString *featureQuery;
@property(nonatomic,strong) NSArray *featureIndex;
@property(nonatomic,strong) NSMutableDictionary *searchControllers;
@property(nonatomic) BOOL indexing;
@property(nonatomic, strong) NSArray *sections;
@property(nonatomic, copy) NSString *colorKey;
@property(nonatomic, strong) UIStackView *headerStack;
@property(nonatomic, strong) UIView *preview;
@property(nonatomic, strong) UIImageView *aboutAvatar;
@property(nonatomic, weak) UIAlertController *formatAlert;
@property(nonatomic, weak) UIAlertController *numberAlert;
@property(nonatomic, copy) NSString *numberKey;
@property(nonatomic, weak) UIAlertController *rateAlert;
@property(nonatomic, copy) NSString *rateKey;
@property(nonatomic) BOOL cacheStatisticsPending;
@property(nonatomic, strong) NSDictionary *cacheStatistics;
@property(nonatomic) BOOL needsRefresh;
@property(nonatomic) BOOL resizingHeader;
@property(nonatomic) CGFloat quickContentHeight, measuredHeaderWidth;
@property(nonatomic,copy) UIContentSizeCategory measuredHeaderCategory;
@property(nonatomic) BOOL usageNoticeVisible;
@property(nonatomic) BOOL leavingForNotice;
@property(nonatomic, copy) NSString *fansCheckinAccount;
@property(nonatomic) NSUInteger fansCheckinGeneration;
@property(nonatomic, strong) NSDictionary *fansCheckinSnapshot;
@property(nonatomic) BOOL fansRosterLoading, fansRosterAutoRequested, fansRosterTransition;
@property(nonatomic) NSUInteger fansRosterRequest;
@property(nonatomic, copy) NSString *fansRosterMessage;
@property(nonatomic) NSUInteger entryIconSelection;
@property(nonatomic) BOOL entryIconLoading;
@property(nonatomic,copy) NSArray<NSString *> *relayModels;
@property(nonatomic,copy) NSString *relayStatus;
@property(nonatomic,strong) NSURL *relayEndpoint;
@property(nonatomic) BOOL relayLoading;
@property(nonatomic) NSUInteger relayRequest;
@end
@implementation DY778SettingsViewController
- (instancetype)initWithPage:(NSString *)page {
    if ((self = [super initWithStyle:UITableViewStyleInsetGrouped])) self.page = page;
    return self;
}
- (NSDictionary *)liveEntryAppearanceItem {
    NSString *prefix=@"liveEntries.appearance.";
    if (![self.page hasPrefix:prefix]) return nil;
    NSString *identifier=[self.page substringFromIndex:prefix.length];
    for (NSDictionary *item in DY778LiveEntryAppearanceItems())
        if ([item[@"key"] isEqual:identifier]) return item;
    return nil;
}
- (void)pickLiveEntryIcon:(NSString *)identifier {
    [self pickLiveEntryIcon:identifier fromFiles:NO];
}
- (void)pickLiveEntryIcon:(NSString *)identifier fromFiles:(BOOL)fromFiles {
    if (self.entryIconLoading) return;
    NSUInteger selection=++self.entryIconSelection;
    __weak typeof(self) weakSelf=self;
    self.entryIconLoading=DY778PickLiveEntryIcon(self,fromFiles,^(NSString *icon,NSString *message) {
        DY778SettingsViewController *page=weakSelf;
        if (!page || page.entryIconSelection!=selection) { DY778DiscardLiveEntryAsset(icon); return; }
        page.entryIconLoading=NO;
        if (icon) {
            NSString *key=DY778LiveEntryIconKey(identifier), *old=DY778String(key);
            DY778Set(DY778LiveEntryTransparentKey(identifier),@YES);
            DY778Set(DY778LiveEntryHideTextKey(identifier),@YES);
            DY778Set(key,icon);
            DY778DiscardLiveEntryAsset(old);
        }
        else if (message) DY778Toast(message);
        if (![page isCurrentPage]) { page.needsRefresh=YES; return; }
        [page refresh];
    });
    if (self.entryIconLoading) self.needsRefresh=YES;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.cacheStatistics = DY778CachedCacheStatistics();
    self.tableView.rowHeight = UITableViewAutomaticDimension; self.tableView.estimatedRowHeight = 72;
    self.tableView.sectionHeaderHeight = UITableViewAutomaticDimension;
    self.tableView.sectionFooterHeight = UITableViewAutomaticDimension;
    self.tableView.showsVerticalScrollIndicator = NO;
    self.tableView.opaque = YES; self.tableView.clipsToBounds = YES;
    self.tableView.separatorInset = UIEdgeInsetsMake(0, 20, 0, 20);
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.tableView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAutomatic;
    if (@available(iOS 15.0, *)) self.tableView.sectionHeaderTopPadding = 6;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(preferencesChanged:) name:DY778PreferencesChangedNotification object:nil];
    if ([self.page isEqual:@"aiComment"] || [self.page isEqual:@"aiComment.models"])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(relayConfigurationChanged:) name:DY778PreferencesChangedNotification object:nil];
    if ([self.page isEqual:@"fansCheckin"]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(fansCheckinChanged:) name:DY778FansCheckinChanged object:nil];
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(fansCheckinChanged:) name:DY778AccountScopeChangedNotification object:nil];
    }
    if ([self.page isEqual:@"livePoints"])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(environmentChanged:) name:@"DY778LivePointsChanged" object:nil];
    if ([self.page isEqual:@"commentVisibility"])
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(commentVisibilityStatusChanged:) name:DY778CommentVisibilityStatusChangedNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(environmentChanged:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(environmentChanged:) name:UIContentSizeCategoryDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(archiveChanged:) name:DY778RecallChangedNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(cacheStatisticsChanged:) name:DY778CacheStatisticsChangedNotification object:nil];
    if ([self.page isEqualToString:@"home"]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(environmentChanged:) name:DY778RadarStoreChanged object:nil];
    }
    if ([self.page isEqualToString:@"cache"]) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRefresh target:self action:@selector(refreshCacheUsage)];
        self.navigationItem.rightBarButtonItem.accessibilityLabel = @"重新统计缓存";
        self.refreshControl = [UIRefreshControl new]; self.refreshControl.tintColor = DY778Accent();
        [self.refreshControl addTarget:self action:@selector(refreshCacheUsage) forControlEvents:UIControlEventValueChanged];
    }
    [self refresh];
}
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (DY778QuickOwnsController(self.navigationController)) [self.navigationController.parentViewController.view setNeedsLayout];
    [self loadRelayDataIfNeeded];
    if ([self.page isEqual:@"fansCheckin"] && !self.fansRosterAutoRequested) {
        if ([self fansCheckinScopeCurrent]) [self refreshFansCheckinRosterQuietly:YES];
    }
    [self presentRequiredUsageNotice];
    if (self.aboutAvatar) DY778LoadCurrentAccountAvatar(self.aboutAvatar);
    if ([self.page isEqualToString:@"cache"] || [self.page isEqualToString:@"home"]) [self loadCacheUsage:NO];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if (self.needsRefresh) [self refresh];
    if ([self.page isEqualToString:@"home"]) self.tableView.userInteractionEnabled = DY778UsageNoticeAccepted();
}
- (void)presentRequiredUsageNotice {
    if (![self.page isEqualToString:@"home"] || DY778UsageNoticeAccepted() || self.usageNoticeVisible || self.leavingForNotice || ![self isCurrentPage]) return;
    self.tableView.userInteractionEnabled = NO;
    self.usageNoticeVisible = YES;
    __weak typeof(self) weakSelf = self;
    BOOL presented = DY778PresentUsageNotice(self, ^(BOOL accepted) {
        DY778SettingsViewController *self = weakSelf;
        if (!self) return;
        self.usageNoticeVisible = NO;
        self.tableView.userInteractionEnabled = accepted;
        if (!accepted) {
            self.leavingForNotice = YES;
            UINavigationController *navigation = self.navigationController;
            if (navigation.viewControllers.firstObject == self && DY778CloseQuickCard(navigation)) return;
            if (navigation.viewControllers.firstObject == self && navigation.presentingViewController)
                [navigation dismissViewControllerAnimated:YES completion:nil];
            else if (navigation.topViewController == self && navigation.viewControllers.count > 1)
                [navigation popViewControllerAnimated:YES];
            else [self dismissViewControllerAnimated:YES completion:nil];
        }
    });
    if (!presented) self.usageNoticeVisible = NO;
}

- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (UIStatusBarStyle)preferredStatusBarStyle { return DY778InterfaceStyle() == UIUserInterfaceStyleDark ? UIStatusBarStyleLightContent : UIStatusBarStyleDarkContent; }
- (BOOL)isCurrentPage { return self.isViewLoaded && self.view.window && self.navigationController.topViewController == self; }
- (void)environmentChanged:(NSNotification *)notification {
    [self presentRequiredUsageNotice];
    self.needsRefresh = YES;
    if ([self isCurrentPage]) { [self refresh]; if ([self.page isEqualToString:@"cache"] || [self.page isEqualToString:@"home"]) [self loadCacheUsage:NO]; }
}
- (void)archiveChanged:(NSNotification *)notification {
    if (![self.page isEqualToString:@"recall"]) return;
    if (![self isCurrentPage]) { self.needsRefresh = YES; return; }
    for (NSIndexPath *path in self.tableView.indexPathsForVisibleRows) {
        if (![[self rowAt:path][@"key"] isEqualToString:@"archive"]) continue;
        [self.tableView cellForRowAtIndexPath:path].detailTextLabel.text = [NSString stringWithFormat:@"%lu 条已撤回记录 · 点击查看", (unsigned long)DY778RecallCount()];
    }
}
- (void)commentVisibilityStatusChanged:(__unused NSNotification *)notification {
    if (![self.page isEqual:@"commentVisibility"]) return;
    if (![self isCurrentPage]) { self.needsRefresh=YES;return; }
    [self refresh];
}
- (BOOL)updateSliderForPreference:(NSString *)key {

    for (NSDictionary *section in self.sections) for (NSDictionary *row in section[@"rows"]) {
        if (![row[@"kind"] isEqual:@"slider"] || ![row[@"key"] isEqual:key]) continue;
        for (UITableViewCell *visible in self.tableView.visibleCells) {
            if (![visible isKindOfClass:DY778SliderCell.class]) continue;
            DY778SliderCell *cell=(DY778SliderCell *)visible;
            if (![cell.preferenceKey isEqual:key] || cell.slider.tracking) continue;
            cell.slider.value=DY778Number(key); [cell updateValue];
        }
        return YES;
    }
    return NO;
}
- (BOOL)updateSimpleSwitchForPreference:(NSString *)key {
    if (!([key hasPrefix:@"toast."] || [key hasPrefix:@"quickSettings."] || [key hasPrefix:@"liveAnalysis.display."])) return NO;
    for (NSIndexPath *path in self.tableView.indexPathsForVisibleRows) {
        if (path.section < 0 || (NSUInteger)path.section >= self.sections.count) continue;
        NSArray *rows = self.sections[path.section][@"rows"];
        if (path.row < 0 || (NSUInteger)path.row >= rows.count || ![rows[path.row][@"key"] isEqual:key]) continue;
        UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:path];
        if (![cell.accessoryView isKindOfClass:UISwitch.class]) continue;
        id value = [DY778Preferences() objectForKey:key];
        [(UISwitch *)cell.accessoryView setOn:![value isKindOfClass:NSNumber.class] || [value boolValue] animated:NO];
    }
    return YES;
}
- (void)preferencesChanged:(NSNotification *)notification {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(), ^{ [self preferencesChanged:notification]; }); return; }
    NSString *key = notification.userInfo[@"key"];
    BOOL theme = !key.length || [key isEqualToString:@"appearance"] || [key isEqualToString:@"accent"];
    BOOL preview = [key hasPrefix:@"time."] || [key hasPrefix:@"edit."] || [@[@"recall.enabled", @"recall.badge", @"recall.badgeText", @"recall.position", @"recall.tintBubble", @"recall.plainBubbleOnSkin", @"recall.bubbleColor"] containsObject:key];
    BOOL relevant = theme || [self.page isEqualToString:@"home"] || [self.page isEqualToString:@"about"] ||
        ([self.page isEqual:@"aiComment.models"] && [key hasPrefix:@"aiComment."]) ||
        ([self.page isEqual:@"aiComment.toolbar"] && [key hasPrefix:@"aiComment.toolbar"]) ||
        ([self.page isEqualToString:@"livePoints"] && [key isEqual:@"livePoints.enabled"]) ||
        ([self.page isEqualToString:@"liveIdentity"] && [key hasPrefix:@"liveTools."]) ||
        ([self.page hasPrefix:@"liveEntries.appearance"] &&
            ([key hasPrefix:@"liveEntries.icon."] || [key hasPrefix:@"liveEntries.transparent."] || [key hasPrefix:@"liveEntries.hideText."])) ||
        ([@[@"autoPlay",@"playback"] containsObject:self.page] && [@[@"autoPlay.enabled",@"playback.stopAtEnd"] containsObject:key]) ||
        ([key isEqualToString:@"liveEntries.snapToEdge"] && [@[@"liveIdentity", @"liveTools", @"liveAnalysis" , @"redEnvelope", @"lucky", @"superLucky"] containsObject:self.page]) ||
        ([self.page isEqualToString:@"profilePrivacy"] && ([key hasPrefix:@"profile."] || [key hasPrefix:@"privacy."])) ||
        ([self.page isEqualToString:@"accountSwitch"] && [key hasPrefix:@"account."]) ||
        ([self.page isEqualToString:@"quickSettings.preferences"] && [key hasPrefix:@"quickSettings."]) ||
        ([self.page isEqualToString:@"toast.preferences"] && [key hasPrefix:@"toast."]) ||
        ([self.page isEqualToString:@"liveAnalysisDisplay"] && [key hasPrefix:@"liveAnalysis.display."]) ||
        ([self.page isEqualToString:@"commentVisibility"] && [key isEqualToString:@"comments.visibilityEnabled"]) ||
        ([self.page isEqualToString:@"playback"] && ([key hasPrefix:@"caption."] || [key hasPrefix:@"tabLabels."] || [key hasPrefix:@"feed.lowLikes."])) ||
        ([self.page isEqualToString:@"newGroupMute"] && [key hasPrefix:@"messages."]) ||
        ([self.page isEqualToString:@"shareParser"] && [key hasPrefix:@"share."]) ||
        [key hasPrefix:[self.page stringByAppendingString:@"."]];
    if (!relevant) return;
    if (![self isCurrentPage]) { self.needsRefresh = YES; return; }
    if ([self updateSliderForPreference:key]) {
        if (preview) [UIView performWithoutAnimation:^{ [self updatePreview]; }];
        return;
    }
    if ([self updateSimpleSwitchForPreference:key]) return;
    if ([key isEqualToString:@"time.fontSize"] || [key isEqualToString:@"time.opacity"] ||
        [key isEqualToString:@"time.color"] || [key isEqualToString:@"recall.bubbleColor"] || [key isEqualToString:@"edit.bubbleColor"]) {
        [UIView performWithoutAnimation:^{ [self updatePreview]; }]; return;
    }
    if ([key isEqualToString:@"lucky.delay"] || [key isEqualToString:@"redEnvelope.delay"] || [key isEqualToString:@"superLucky.delay"] || [key isEqualToString:@"liveLike.interval"] || [key isEqualToString:@"liveLike.pause"] ||
        [@[@"seatAudience.refresh", @"liveInfo.refresh", @"liveInfo.fontSize", @"liveInfo.opacity", @"liveEntries.opacity", @"liveTools.identityOpacity", @"liveTools.schedulerOpacity", @"liveAnalysis.entryOpacity", @"redEnvelope.entryOpacity", @"lucky.entryOpacity", @"superLucky.entryOpacity"] containsObject:key]) return;
    [self refresh];
    if (preview && !theme) [UIView performWithoutAnimation:^{ [self updatePreview]; }];
}
- (void)refresh {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(), ^{ [self refresh]; }); return; }
    if (self.fansRosterTransition) { self.needsRefresh=YES; return; }
    CGPoint offset = self.tableView.contentOffset;
    BOOL first = self.sections == nil;
    self.needsRefresh = NO;
    [UIView performWithoutAnimation:^{
        DY778StyleController(self); self.tableView.backgroundColor = DY778Background(); self.tableView.separatorColor = UIColor.separatorColor;
        [self buildSections];
        if (!self.tableView.tableHeaderView) [self buildHeader];
        [self updatePreview];
        [self.tableView reloadData];
        if (!first) [self.tableView setContentOffset:offset animated:NO];
    }];
}
- (BOOL)fansCheckinScopeCurrent {
    return self.fansCheckinAccount.length && DY778AccountScopeMatches(self.fansCheckinAccount, self.fansCheckinGeneration);
}
- (void)fansCheckinChanged:(__unused NSNotification *)notification {
    if (!NSThread.isMainThread) { dispatch_async(dispatch_get_main_queue(), ^{ [self fansCheckinChanged:nil]; }); return; }
    if (!self.isViewLoaded || self.indexing) return;
    if (![self fansCheckinScopeCurrent]) { self.fansRosterRequest++; self.fansRosterLoading = NO; }
    [self refresh];
    if (self.viewIfLoaded.window && !self.fansRosterAutoRequested && [self fansCheckinScopeCurrent]) [self refreshFansCheckinRosterQuietly:YES];
}
- (void)refreshFansCheckinRosterQuietly:(BOOL)quiet {
    if (self.fansRosterLoading) return;
    if (![self fansCheckinScopeCurrent]) { [self saveFansCheckinSelected:nil minutes:nil enabled:nil]; return; }
    self.fansRosterAutoRequested = YES; self.fansRosterLoading = YES;
    self.fansRosterMessage = @"正在读取当前账号已有粉丝团名单…";
    NSUInteger request = ++self.fansRosterRequest, generation = self.fansCheckinGeneration;
    NSString *account = self.fansCheckinAccount;
    [self refresh];
    __weak typeof(self) weakSelf = self;
    DY778FansCheckinRefreshRoster(account, generation, ^(BOOL complete, NSString *message) {
        DY778SettingsViewController *page = weakSelf;
        if (!page || page.fansRosterRequest != request) return;
        page.fansRosterLoading = NO;
        if (![page.fansCheckinAccount isEqual:account] || page.fansCheckinGeneration != generation || !DY778AccountScopeMatches(account, generation)) {
            page.fansRosterMessage = @"账号已变化，请重新进入设置。"; [page refresh]; return;
        }
        page.fansRosterMessage = message.length ? message : (complete ? @"已有名单已更新" : @"本次名单未完整取得，已保留已有名单与选择，可稍后重试。");
        [page refresh];
        if (!quiet) DY778ShowToast(@"fansCheckin", page.fansRosterMessage, NO, NO);
    });
}
- (BOOL)saveFansCheckinSelected:(NSArray *)selected minutes:(NSNumber *)minutes enabled:(NSNumber *)enabled {
    if (![self fansCheckinScopeCurrent]) {
        DY778ShowToast(@"fansCheckin", @"账号已变化，请重新进入签到设置", NO, NO);
        [self refresh]; return NO;
    }

    NSDictionary *latest = DY778FansCheckinSnapshot();
    BOOL saved = DY778FansCheckinSave(self.fansCheckinAccount, self.fansCheckinGeneration,
        selected ?: latest[@"selected"] ?: @[],
        minutes ? minutes.integerValue : [latest[@"minutes"] integerValue],
        enabled ? enabled.boolValue : [latest[@"enabled"] boolValue]);
    if (!saved) DY778ShowToast(@"fansCheckin", @"计划未保存，请检查当前账号后重试", NO, NO);
    [self refresh]; return saved;
}
- (void)editFansCheckinTime {
    if (![self fansCheckinScopeCurrent]) { [self saveFansCheckinSelected:nil minutes:nil enabled:nil]; return; }
    NSInteger minutes = [DY778FansCheckinSnapshot()[@"minutes"] integerValue];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"每日签到时间" message:@"请输入手机本地时间，24小时制，例如 08:30。" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = [NSString stringWithFormat:@"%02ld:%02ld", (long)(minutes / 60), (long)(minutes % 60)];
        field.placeholder = @"HH:mm"; field.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        field.accessibilityLabel = @"每日签到时间，24小时制";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSString *text = [weakAlert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSPredicate *valid = [NSPredicate predicateWithFormat:@"SELF MATCHES %@", @"([01][0-9]|2[0-3]):[0-5][0-9]"];
        if (!text || ![valid evaluateWithObject:text]) {
            DY778ShowToast(@"fansCheckin", @"请输入 00:00–23:59，原计划已保留", NO, YES); return;
        }
        NSArray *parts = [text componentsSeparatedByString:@":"];
        if ([weakSelf saveFansCheckinSelected:nil minutes:@([parts[0] integerValue] * 60 + [parts[1] integerValue]) enabled:nil])
            DY778ShowToast(@"fansCheckin", @"每日签到时间已保存", NO, YES);
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)loadRelayDataIfNeeded {
    BOOL models=[self.page isEqual:@"aiComment.models"];
    if ((!models && ![self.page isEqual:@"aiComment"]) || self.relayLoading || self.relayStatus || self.indexing) return;
    NSURL *endpoint=DY778AIEndpoint(DY778String(@"aiComment.base"));
    if (endpoint && (models || DY778AIKey(endpoint).length)) [self requestRelayData];
}
- (void)relayConfigurationChanged:(NSNotification *)notification {
    if (!NSThread.isMainThread) {
        [self performSelectorOnMainThread:@selector(relayConfigurationChanged:) withObject:notification waitUntilDone:NO];
        return;
    }
    NSString *setting=notification.userInfo[@"key"];
    if (setting.length && ![setting isEqual:@"aiComment.base"] && ![setting isEqual:@"aiComment.key"]) return;
    self.relayRequest++;
    self.relayLoading=NO;
    self.relayModels=nil;
    self.relayStatus=nil;
    self.relayEndpoint=nil;
    if ([self isCurrentPage]) {
        [self loadRelayDataIfNeeded];
        if (!self.relayLoading) [self refresh];
    } else self.needsRefresh=YES;
}
- (void)requestRelayData {
    BOOL models=[self.page isEqual:@"aiComment.models"];
    if ((!models && ![self.page isEqual:@"aiComment"]) || self.relayLoading) return;
    NSURL *endpoint=DY778AIEndpoint(DY778String(@"aiComment.base"));
    if (!endpoint) {
        self.relayStatus=@"请先填写有效的 HTTPS 服务地址";
        [self refresh];
        return;
    }
    NSString *credential=DY778AIKey(endpoint) ?: @"";
    NSUInteger request=++self.relayRequest;
    self.relayEndpoint=endpoint;
    self.relayLoading=YES;
    [self refresh];
    __weak typeof(self) weakSelf=self;
    void (^finish)(NSArray<NSString *> *,NSString *)=^(NSArray<NSString *> *items,NSString *status) {
        typeof(self) page=weakSelf;
        if (!page || page.relayRequest!=request) return;
        page.relayLoading=NO;
        if (![endpoint isEqual:DY778AIEndpoint(DY778String(@"aiComment.base"))] ||
            ![credential isEqual:(DY778AIKey(endpoint) ?: @"")]) return;
        if (items) page.relayModels=items;
        page.relayStatus=status;
        if ([page isCurrentPage]) [page refresh]; else page.needsRefresh=YES;
    };
    if (models) {
        DY778AIFetchModels(endpoint,credential,^(NSArray<NSString *> *items,NSString *error){
            NSString *status=error ?: [NSString stringWithFormat:@"服务返回 %lu 个模型",(unsigned long)items.count];
            finish(items ?: @[],status);
        });
    } else {
        DY778AIFetchBalance(endpoint,credential,^(NSString *balance,NSString *error){
            finish(nil,balance ?: error ?: @"服务未返回余额");
        });
    }
}
- (NSArray *)modelPickerSections {
    NSString *current=DY778String(@"aiComment.model");
    NSMutableArray *matches=[NSMutableArray new];
    for (NSString *model in self.relayModels) {
        if (self.featureQuery.length && [model rangeOfString:self.featureQuery options:NSCaseInsensitiveSearch].location==NSNotFound) continue;
        [matches addObject:DY778Row(model,@"",@"relayModel",@"relayModelChoice",@"cpu")];
    }
    NSString *status=self.relayLoading ? @"正在获取模型列表…" : (self.relayStatus ?: @"从当前服务读取可用模型");
    NSString *footer=@"";
    if (self.relayModels.count && !matches.count && self.featureQuery.length) footer=@"没有匹配的模型，可修改搜索词或手动填写模型 ID。";
    return @[
        DY778Section(@"当前服务",@"",@[
            DY778Row(@"刷新模型列表",status,@"action",@"aiComment.refreshModels",@"arrow.clockwise"),
            DY778Row(@"手动填写模型 ID",current.length ? current : @"点此输入",@"action",@"aiComment.model",@"pencil")]),
        DY778Section(@"可用模型",footer,matches)];
}
- (NSArray *)commentToolbarSections {
    NSArray *hidden=DY778CommentToolbarHidden();
    NSMutableArray *visibleRows=[NSMutableArray new], *hiddenRows=[NSMutableArray new];
    NSDictionary *icons=@{@"ai":@"text.bubble", @"image":@"photo", @"mention":@"at", @"emoji":@"face.smiling",
        @"voice":@"mic", @"nativeAI":@"wand.and.stars", @"send":@"paperplane", @"hashtag":@"number", @"poi":@"mappin.and.ellipse",
        @"more":@"ellipsis.circle", @"group":@"person.2", @"videoReply":@"video", @"preview":@"eye", @"interact":@"bubble.left.and.bubble.right"};
    for (NSString *item in DY778CommentToolbarOrder()) {
        NSMutableArray *rows=[hidden containsObject:item] ? hiddenRows : visibleRows;
        [rows addObject:DY778Row(DY778CommentToolbarTitle(item),@"",@"toolbarItem",item,icons[item] ?: @"circle")];
    }
    return @[
        DY778Section(@"显示的按钮",@"拖动右侧手柄调整顺序，点减号移除。各按钮在对应的输入状态下显示。",visibleRows),
        DY778Section(@"已移除",@"点加号可将按钮放回工具栏。",hiddenRows),
        DY778Section(@"",@"",@[DY778Row(@"恢复默认排列",@"",@"action",@"aiComment.toolbarReset",@"arrow.uturn.backward")])];
}
- (void)buildSections {
    if ([self.page isEqualToString:@"home"]) {
        self.title = @"DY778";
        self.sections = @[
            DY778Section(@"消息", @"", @[
                DY778Row(@"消息留存", @"防撤回、会话记录与作品预览", @"nav", @"recall", @"tray.full.fill"),
                DY778Row(@"编辑历史", @"消息原文、编辑版本与提醒", @"nav", @"edit", @"pencil.circle"),
                DY778Row(@"特别关注", @"联系人变化与动态档案", @"nav", @"radar", @"person.crop.circle.badge.checkmark"),
                DY778Row(@"聊天火花", @"本机火花状态与天数", @"nav", @"spark", @"flame"),
                DY778Row(@"时间标签", @"仅聊天消息，格式、位置与颜色", @"nav", @"time", @"clock.fill"),
                DY778Row(@"群消息提醒", @"新群免打扰、折叠群特殊通知", @"nav", @"newGroupMute", @"bell.slash")]),
            DY778Section(@"直播", @"", @[
                DY778Row(@"直播信息", @"在线人数、开播时长与样式", @"nav", @"liveInfo", @"person.2.wave.2"),
                DY778Row(@"直播数据", @"人气榜、观众送礼值与个人贡献", @"nav", @"liveAnalysis", @"chart.bar.xaxis"),
                DY778Row(@"直播身份", @"游客身份与 ttwid 设置", @"nav", @"liveIdentity", @"person.crop.circle.badge.moon"),
                DY778Row(@"悬浮入口", @"统一收纳、贴边与透明度", @"nav", @"liveEntries", @"square.grid.2x2.fill"),
                DY778Row(@"自动点赞", @"直播间双击启动与次数设置", @"nav", @"liveLike", @"hand.thumbsup.fill"),
                DY778Row(@"灯牌助手", @"已点亮灯牌 · 1 钻续灯", @"nav", @"lamp", @"star.circle.fill"),
                DY778Row(@"红包助手", @"自动抢红包、提醒与参与记录", @"nav", @"redEnvelope", @"dy778.redEnvelope"),
                DY778Row(@"福袋助手", @"参与条件、提醒与福袋记录", @"nav", @"lucky", @"gift.fill"),
                DY778Row(@"PK进度条", @"两端精确分与交界差值", @"nav", @"livePK", @"chart.bar.fill"),
                DY778Row(@"连线主播人数", @"PK 与多人连线中每位主播的房间在线人数", @"nav", @"seatAudience", @"person.2.fill"),
                DY778Row(@"超级福袋助手", @"自动参与、提醒与参与记录", @"nav", @"superLucky", @"gift.circle.fill"),
                DY778Row(@"直播定时弹幕", @"预选内容、发送间隔与定时任务", @"nav", @"liveTools", @"clock.badge.checkmark"),
                DY778Row(@"粉丝团自动签到", @"主播多选 · 每日时间 · 免费签到", @"nav", @"fansCheckin", @"calendar.badge.checkmark"),
                DY778Row(@"直播自动领积分", @"前台静默领取 · 跨日重置 · 完成提示", @"nav", @"livePoints", @"star.circle")]),
            DY778Section(@"净化与下载", @"推荐流过滤与作品保存，默认关闭", @[
                DY778Row(@"净化与过滤", @"按类型、作者与关键词过滤首页推荐", @"nav", @"purify", @"line.3.horizontal.decrease.circle.fill"),
                DY778Row(@"工具与下载", @"两指长按保存视频、图片、封面与音乐", @"nav", @"mediaSave", @"arrow.down.circle.fill")]),
            DY778Section(@"视频与互动", @"", @[
                DY778Row(@"作品解析", @"分享按钮排序、作品下载与弹窗外观", @"nav", @"shareParser", @"sparkles"),
                DY778Row(@"视频播放", @"倍速、全屏与广告章节跳过", @"nav", @"playback", @"play.rectangle.fill"),
                DY778Row(@"拍摄增强", @"普通视频拍摄上限 99999 秒", @"nav", @"recording", @"video.badge.plus"),
                DY778Row(@"自动播放", @"独立设置作品连播与直播卡片停留时间", @"nav", @"autoPlay", @"forward.end"),
                DY778Row(@"评论设置", @"评论排序、正文展开与蓝字", @"nav", @"comments", @"text.bubble"),
                DY778Row(@"操作确认", @"作品与评论互动防误触", @"nav", @"confirm", @"hand.tap"),
                DY778Row(@"星牌查询", @"消费等级与粉丝灯牌", @"nav", @"fans", @"star.circle"),
                DY778Row(@"测试功能", @"疑似广告过滤", @"nav", @"experimental", @"flask"),
                DY778Row(@"主页与隐私", @"默认作品页与记录上传设置", @"nav", @"profilePrivacy", @"person.crop.circle"),
                DY778Row(@"播放界面比例", @"右侧栏、昵称与文案大小", @"nav", @"playbackScale", @"arrow.up.left.and.arrow.down.right")]),
            DY778Section(@"工具与外观", @"设置即时生效", @[
                DY778Row(@"账号切换", @"长按底栏“我”切换或登录账号", @"nav", @"accountSwitch", @"person.crop.circle"),
                DY778Row(@"列表清理", @"作品与关注清理，支持分类筛选", @"nav", @"listClear", @"rectangle.stack.badge.minus"),
                DY778Row(@"缓存管理", @"空间占用、清理与自动整理", @"nav", @"cache", @"internaldrive.fill"),
                DY778Row(@"外观设置", @"主题与点缀色", @"nav", @"appearance", @"paintpalette.fill"),
                DY778Row(@"关于插件", @"版本、使用说明与偏好管理", @"nav", @"about", @"info.circle"),
                DY778Row(@"数字自定义", @"主页与作品数字，仅本机显示", @"nav", @"displayStats", @"number.circle"),
                DY778Row(@"快捷设置小窗", @"长按底栏我 · 三指双击 · 实时修改设置", @"nav", @"quickSettings.preferences", @"rectangle.inset.filled"),
                DY778Row(@"Toast 提示中心", @"总开关与各功能提示，默认全部开启", @"nav", @"toast.preferences", @"text.bubble")]),
            DY778Section(@"备份与还原", DY778BackupStatus(), @[
                DY778Row(@"一键备份", @"完整配置、特别关心及本地记录 · 导出 ZIP", @"action", @"backup.export", @"square.and.arrow.up"),
                DY778Row(@"一键还原", @"选择 DY778 备份 · 校验后下次启动应用", @"action", @"backup.import", @"square.and.arrow.down"),
                DY778Row(@"一键清空", @"二次确认 · 不重置非互关次数限制", @"danger", @"backup.clear", @"trash")])
        ];
    } else if ([self.page isEqualToString:@"fansCheckin"]) {
        self.title = @"粉丝团自动签到";
        self.fansCheckinSnapshot = DY778FansCheckinSnapshot();
        if (!self.fansCheckinAccount.length) {
            self.fansCheckinAccount = self.fansCheckinSnapshot[@"account"] ?: @"";
            self.fansCheckinGeneration = [self.fansCheckinSnapshot[@"generation"] unsignedIntegerValue];
        }
        BOOL current = [self fansCheckinScopeCurrent];
        NSInteger minutes = [self.fansCheckinSnapshot[@"minutes"] integerValue];
        NSArray *selected = self.fansCheckinSnapshot[@"selected"] ?: @[];
        NSMutableArray *anchors = [NSMutableArray new];
        NSString *today = DY778FCDay(NSDate.date);
        if (current) for (NSDictionary *entry in DY778FCVisibleMembers(self.fansCheckinSnapshot[@"entries"], selected, self.featureQuery)) {
            if (![entry isKindOfClass:NSDictionary.class]) continue;
            NSString *uid = entry[@"uid"];
            if (![uid isKindOfClass:NSString.class] || !uid.length) continue;
            NSDictionary *result = self.fansCheckinSnapshot[@"results"][uid];
            NSString *detail = [selected containsObject:uid] ? @"已选择 · 点击取消" : @"未选择 · 点击加入每日计划";
            if ([result[@"message"] isKindOfClass:NSString.class] && [result[@"message"] length])
                detail = [detail stringByAppendingFormat:@"\n最近结果 %@ · %@", result[@"day"] ?: @"", [result[@"state"] isEqual:@"success"] ? @"粉丝团已签到" : result[@"message"]];
            if ([result[@"state"] isEqual:@"success"] && [result[@"day"] isEqual:today]) detail = [@"✓ 今日已签到 · " stringByAppendingString:detail];
            NSString *memberDetail = DY778FCMemberDisplayDetail(entry);
            if (memberDetail.length) detail = [detail stringByAppendingFormat:@"\n%@", memberDetail];
            NSMutableDictionary *card = [DY778Row(entry[@"name"] ?: uid, detail, @"fansCheckinAnchor", uid, @"person.crop.circle") mutableCopy];
            card[@"avatarURLs"] = [entry[@"avatarURLs"] isKindOfClass:NSArray.class] ? entry[@"avatarURLs"] : @[];
            [anchors addObject:card];
        }
        NSDictionary *roster = [self.fansCheckinSnapshot[@"roster_refresh"] isKindOfClass:NSDictionary.class] ? self.fansCheckinSnapshot[@"roster_refresh"] : @{};
        NSString *rosterMessage = [roster[@"message"] isKindOfClass:NSString.class] ? roster[@"message"] : nil;
        NSString *refreshDetail = !current ? @"账号已变化，请返回后重新进入。" : self.fansRosterLoading ? (rosterMessage.length ? rosterMessage : self.fansRosterMessage) : (self.fansRosterMessage.length ? self.fansRosterMessage : rosterMessage);
        [anchors insertObject:DY778Row(self.fansRosterLoading ? @"正在刷新已有名单…" : @"刷新已有名单", refreshDetail.length ? refreshDetail : @"读取当前账号已有粉丝团；未完整取得时保留已有名单与选择。", @"action", @"fansCheckin.refreshRoster", @"arrow.clockwise") atIndex:0];
        if (anchors.count == 1) [anchors addObject:DY778Row(current ? (self.featureQuery.length ? @"没有匹配的主播" : @"暂无已有主播") : @"账号已变化", current ? (self.featureQuery.length ? @"试试其他昵称或 UID。" : @"取得当前账号已有粉丝团名单后，将在这里显示；可先设置每日时间。") : @"请返回后重新进入，当前页面不会修改其他账号的计划。", @"info", @"fansCheckin.empty", @"person.crop.circle.badge.exclamationmark")];
        NSString *status = [self.fansCheckinSnapshot[@"status"] isKindOfClass:NSString.class] ? self.fansCheckinSnapshot[@"status"] : @"执行状态以实际签到结果为准；未取得名单时等待名单就绪。";
        BOOL catchingUp = [self.fansCheckinSnapshot[@"catching_up"] boolValue];
        [anchors insertObject:DY778Row(catchingUp ? @"正在补签" : @"一键补签已选主播",
            catchingUp ? @"逐个核对当日状态并处理可免费补签的主播" : @"先刷新名单，再跳过已签到与不符合免费签到条件的主播",
            @"action", @"fansCheckin.catchUp", @"calendar.badge.clock") atIndex:0];
        self.sections = @[
            DY778Section(@"每日计划", @"修改即时保存，计划与主播选择按当前账号独立保存。", @[
                DY778Row(@"启用自动签到", @"每天按所选时间为已选主播执行免费签到", @"switch", @"fansCheckin.enabled", @"calendar.badge.checkmark"),
                DY778Row(@"签到时间", [NSString stringWithFormat:@"%02ld:%02ld · 24小时制 · 手机本地时间", (long)(minutes / 60), (long)(minutes % 60)], @"action", @"fansCheckin.time", @"clock"),
                DY778Row(@"当前状态", current ? status : @"账号已变化，请重新进入设置。", @"info", @"fansCheckin.status", @"info.circle")]),
            DY778Section([NSString stringWithFormat:@"主播名单 · 已选 %lu 位", (unsigned long)(current ? selected.count : 0)], @"按昵称或 UID 搜索，已选置顶，同组按灯牌等级排序。左滑删除仅从本机名单和签到计划移除。", anchors),
            DY778Section(@"使用说明", @"仅进行免费签到，不购买或续灯；结果以实际回执为准。", @[
                DY778Row(@"签到结果提示", @"成功后提示“主播名粉丝团已签到”并震动。可在 Toast 提示中心关闭。", @"nav", @"toast.preferences", @"text.bubble")])];
    } else if ([self.page isEqualToString:@"livePoints"]) {
        self.title = @"直播自动领积分";
        self.sections = @[
            DY778Section(@"自动领取", @"进入可见直播间后按下方时机检查并领取可领积分。每轮结束后按设定间隔再查，全部领完即停止。", @[
                DY778Row(@"启用自动领积分", @"观看直播时静默检查并领取已完成任务的积分", @"switch", @"livePoints.enabled", @"star.circle"),
                DY778Row(@"后续检查间隔", @"1–1440 分钟，默认 1 分钟", @"number", @"livePoints.checkMinutes", @"timer"),
                DY778Row(@"当前状态", DY778LivePointsStatus(), @"info", @"livePoints.status", @"info.circle")]),
            DY778TimingSection(@"livePoints"),
            DY778Section(@"使用说明", @"按北京时间记录自然日。当前账号八档全部确认已领后，切房或重开也不再领取；次日恢复。倒计时和未解锁档位会按间隔继续检查，提示只统计已核对回执。", @[
                DY778Row(@"运行状态", @"抖音切至后台或离开直播间时暂停。", @"info", @"livePoints.guide.foreground", @"iphone"),
                DY778Row(@"领取结果提示", @"可在 Toast 提示中心单独关闭。", @"nav", @"toast.preferences", @"text.bubble")])];
    } else if ([self.page isEqualToString:@"newGroupMute"]) {
        self.title=@"群消息提醒";
        self.sections=@[DY778Section(@"自动设置", @"默认关闭。开启后，针对主动加入成功、收到明确入群通知或确认成员状态变为已加入的新群，自动调用抖音的群消息免打扰设置。只处理启用后发生的入群，不批量修改已有群，也不把打开旧群聊天当作入群。", @[
            DY778Row(@"新群自动免打扰", @"新入群成功后设置一次，手动修改优先", @"switch", @"messages.autoMuteNewGroups", @"bell.slash")]),
            DY778Section(@"折叠群聊", @"开启后，在抖音群设置里折叠某个群时，同时开启「群主发言」「有人@我」，保留该群「已关注的群成员」名单。名单可在群设置的「以下消息仍通知」里调整。", @[
                DY778Row(@"折叠时保留特殊通知", @"手动折叠时应用，已折叠的群维持当前设置", @"switch", @"messages.foldKeepNotifications", @"bell.badge")]),
            DY778Section(@"使用说明", @"设置成功并核对状态后，按账号与本次入群记录。之后可在抖音群设置中手动解除；退群后重新加入会再按开关设置。关闭本功能不撤销已经设好的免打扰。群资料尚未同步时短暂等待，切号或关闭时取消待处理任务。网络受限或无法确认入群时不会强行修改，可在群设置中手动开启。抖音被系统挂起时无法独立处理入群通知。", @[])];
    } else if ([self.page isEqualToString:@"accountSwitch"]) {
        self.title = @"账号切换";
        self.sections = @[
            DY778Section(@"快捷入口", @"开启后长按底栏“我”打开抖音账号列表，可切换已登录账号或选择添加账号。普通点按“我”保持原操作。", @[
                DY778Row(@"长按我切换账号", @"默认关闭，登录与账号保存使用抖音原有流程", @"switch", @"account.quickSwitch", @"person.crop.circle"),
                DY778Row(@"打开账号列表", @"切换已登录账号或登录新账号", @"action", @"account.openSwitcher", @"person.crop.circle.badge.plus")]),
            DY778Section(@"配置与记录", @"外观、功能开关等通用设置继续保留。特别关注、联系人档案和本地消息记录按账号隔离，切回原账号后使用该账号原有数据。切换中暂停使用旧账号数据；登录验证和可保存账号数量遵循抖音原有规则。", @[])
        ];
    } else if ([self.page isEqualToString:@"profilePrivacy"]) {
        self.title = @"主页与隐私";
        self.sections = @[
            DY778Section(@"主页默认页面", @"开启后，下次进入用户主页默认显示作品页；仍可手动切换其他标签。", @[
                DY778Row(@"进入主页默认进入作品页", @"进入主页时优先打开作品标签", @"switch", @"profile.defaultWorks", @"square.grid.2x2")]),
            DY778Section(@"访客记录", @"开启后阻止新发起的主页访客记录上传，不会删除已有访客记录。", @[
                DY778Row(@"禁止上传访客记录", @"停止本机提交新的主页访问记录", @"switch", @"privacy.disableVisitUpload", @"eye.slash"),
                DY778Row(@"阻止上传浏览记录", @"阻止上传作品浏览记录，包含视频、图文与日常", @"switch", @"privacy.disableViewUpload", @"eye.slash.fill")])
        ];
    } else if ([self.page isEqualToString:@"fans"]) {
        self.title = @"星牌查询";
        self.sections = @[
            DY778Section(@"主页查询", @"开启后，用户主页会显示查询按钮；只展示当前可查询且归属匹配的资料。", @[
                DY778Row(@"启用星牌查询", @"在用户主页查询消费等级、粉丝灯牌与专属会员", @"switch", @"fans.enabled", @"star.circle")]),
            DY778Section(@"主播库", @"默认查询已启用主播的灯牌等级、点亮状态与专属会员；结果按灯牌等级降序排列，只显示已确认的主播。", @[
                DY778Row(@"主播库", @"全屏预览 · 头像昵称 · 批量添加、搜索与删除", @"action", @"fans.library", @"person.crop.rectangle.stack")]),
            DY778Section(@"主页粉丝数据", @"进入用户主页后自动查询，并显示在“粉丝”标题右侧。", @[
                DY778Row(@"显示消费等级", @"随星牌查询启用", @"switch", @"fans.profileLevel", @"diamond"),
                DY778Row(@"等级胶囊样式", @"全屏预览 · 自定义胶囊大小、字号与配色", @"action", @"fans.levelStyle", @"paintpalette")])
        ];
    } else if ([self.page isEqualToString:@"shareParser"]) {
        self.title=@"作品解析";
        self.sections=@[
            DY778Section(@"分享栏按钮",@"关闭开关可隐藏对应按钮，长按任意一行拖动排序，修改立即生效。开启解析按钮后，“解析作品”也可参与排序。",@[
                DY778Row(@"配置分享栏按钮",@"长按拖动排序 · 开关控制显示 · 可添加自定义名称",@"action",@"shareParser.hiddenTitles",@"text.alignleft"),
                DY778Row(@"显示解析按钮",@"与原生分享按钮并列显示",@"switch",@"shareParser.showParserButton",@"sparkles.rectangle.stack.fill")]),
            DY778Section(@"分享防误建群", @"默认关闭。开启后，在分享栏多选联系人私信时移除“建群并发送”，保留原生“分别发送”并使用完整按钮宽度。多人私信、已有群聊以及个人与群混选仍按所选对象正常发送；不修改收件人、附言或其他建群入口。修改后重新打开分享栏生效。", @[
                DY778Row(@"分享防误建群", @"移除建群按钮，原“分别发送”铺满整行", @"switch", @"share.hideCreateGroup", @"person.2.slash")]),
            DY778Section(@"解析接口",@"普通作品需先设置自定义接口，清空后停止请求。请填写以 url= 结尾的接口地址，作品链接会自动编码附加。",@[
                DY778Row(@"自定义解析接口",DY778String(@"shareParser.endpoint").length?@"已设置自定义接口 · 点击修改或清空":@"未设置 · 点击填写",@"action",@"shareParser.endpoint",@"link")]),
            DY778Section(@"弹窗外观",@"三种样式均适配深浅色；宽度、最大高度调整时，文字、胶囊、头像和间距同步适配。内容较少自动收紧，内容较多可滚动；不透明度仅调整背景，保持文字清晰。",@[
                DY778Options(@"弹窗样式",@"shareParser.style",@[@"彩色胶囊",@"简洁描边",@"柔和浮层"],@[@0,@1,@2]),
                DY778Range(@"弹窗宽度",@"shareParser.width",.72,.94,@"%"),DY778Range(@"弹窗最大高度",@"shareParser.height",.65,.95,@"%"),DY778Range(@"弹窗不透明度",@"shareParser.opacity",.65,1,@"%")]),
            DY778Section(@"自定义显示内容",@"日常作品仅使用客户端已有资料。无有效返回值时自动隐藏对应信息。开始下载后自动收起弹窗，下载继续进行，可继续浏览视频。",@[
                DY778Row(@"显示作者",@"头像与抖音名称居中，点按名称复制",@"switch",@"shareParser.showAuthor",@"person"),DY778Row(@"显示作者头像",@"补取作者大图，点击直接保存，Toast显示实际尺寸并轻震动",@"switch",@"shareParser.showAvatar",@"person.crop.circle"),
                DY778Row(@"显示作品媒体",@"点按胶囊复制 URL，使用按钮保存原画；视频显示可用的大小与帧率，实况不显示大小",@"switch",@"shareParser.showVideo",@"photo.on.rectangle"),
                DY778Row(@"显示作品文案",@"点按文案复制",@"switch",@"shareParser.showCaption",@"text.alignleft"),DY778Row(@"显示作品播放量",@"默认简写播放量，点按切换精确数值",@"switch",@"shareParser.showViews",@"eye"),
                DY778Row(@"显示点赞数",@"点按复制点赞数",@"switch",@"shareParser.showLikes",@"heart"),
                DY778Row(@"显示评论数",@"点按复制评论数",@"switch",@"shareParser.showComments",@"bubble.right"),
                DY778Row(@"显示收藏数",@"点按复制收藏数",@"switch",@"shareParser.showFavorites",@"bookmark"),
                DY778Row(@"显示分享数",@"点按复制分享数",@"switch",@"shareParser.showShares",@"square.and.arrow.up"),
                DY778Row(@"显示下载数",@"点按复制下载数",@"switch",@"shareParser.showDownloads",@"arrow.down.circle"),
                DY778Row(@"显示推荐数",@"点按复制推荐数",@"switch",@"shareParser.showRecommendations",@"hand.thumbsup"),
                DY778Row(@"显示发布时间",@"有时间戳时默认显示到秒，点按复制",@"switch",@"shareParser.showDate",@"calendar"),DY778Row(@"显示发布 IP 属地",@"优先显示省与市，点按复制",@"switch",@"shareParser.showIP",@"mappin.and.ellipse"),DY778Row(@"显示背景音乐",@"点按胶囊复制 URL，下载后使用系统保存界面",@"switch",@"shareParser.showMusic",@"music.note")])];
    } else if ([self.page isEqualToString:@"experimental"]) {
        self.title = @"测试功能";
        self.sections = @[
            DY778Section(@"推荐内容", @"默认关闭，仅处理首页推荐的视频和图文。结合广告标记、商品关联和推广文案判断，不因品牌名直接跳过。可能误判或漏判，请按实际效果选择是否启用。", @[
                DY778Row(@"跳过疑似广告", @"自动跳过疑似推广内容 · 支持下滑回看", @"switch", @"experimental.skipAds", @"line.3.horizontal.decrease.circle")]),
            DY778Section(@"浏览与回看", @"已关注、点赞、收藏及自己的作品优先保留。跳过后可下滑回看；近期跳过的作品不会反复跳过，连续跳过次数也有限制。", @[])
        ];
    } else if ([self.page isEqualToString:@"seatAudience"]) {
        self.title = @"连线主播人数";
        self.sections = @[
            DY778Section(@"在线人数", @"进入 PK 或多人跨房连线后，各位主播的在线人数显示在对应画面内。", @[
                DY778Row(@"显示各房在线人数", @"在每位远端主播画面中显示其房间人数，支持双人及多人 PK", @"switch", @"seatAudience.enabled", @"person.2.fill"),
                DY778Range(@"人数刷新间隔", @"seatAudience.refresh", 2, 10, @"秒"),
                DY778Options(@"人数格式", @"seatAudience.countFormat", @[@"精准（11,111）", @"模糊（1万+）"], @[@"exact", @"compact"]),
                DY778Row(@"纯数字显示", @"隐藏人数前的“在线”", @"switch", @"seatAudience.digitsOnly", @"number"),
                DY778Row(@"人数口径", @"当前主播、普通观众连麦和空席不显示。沿用各房间在线数或官方约数，无数据或直播已结束时隐藏。", @"warning", @"seatAudience.scope", @"info.circle")]),
            DY778Section(@"胶囊外观", @"首选位置放不下时，自动尝试席位内的其他位置。", @[
                DY778Options(@"画面内位置", @"seatAudience.position", @[@"左上角", @"左下角", @"右上角", @"右下角"], @[@"topLeft", @"bottomLeft", @"topRight", @"bottomRight"]),
                DY778Range(@"胶囊大小", @"seatAudience.scale", .75, 1.5, @"%"),
                DY778Range(@"文字大小", @"seatAudience.fontSize", 8, 16, @"pt"),
                DY778Row(@"胶囊底色", @"调整在线人数的背景颜色", @"color", @"seatAudience.backgroundColor", @"paintpalette"),
                DY778Row(@"文字颜色", @"调整数字和文字颜色", @"color", @"seatAudience.textColor", @"textformat"),
                DY778Range(@"背景不透明度", @"seatAudience.opacity", 0, 1, @"%")])];
    } else if ([self.page isEqualToString:@"liveInfo"]) {
        self.title = @"直播信息";
        self.sections = @[
            DY778Section(@"各页面直播卡片", @"人数与时长为一组，与游客／账号身份入口独立拖动、长按固定或解除。两组各自记住位置和固定状态，横竖屏分别保存。成功后打钩并轻震动，固定时上下滑动交给原列表。卡片停稳且数据齐全后显示；卡片不可见或进入后台暂停刷新。", @[
                DY778Row(@"显示在线人数", @"无需进入直播间，查看当前可读取的人数", @"switch", @"liveInfo.viewers", @"person.2.fill"),
                DY778Options(@"人数格式", @"liveInfo.countFormat", @[@"简洁 · 1.2万", @"完整 · 12345"], @[@"compact", @"exact"]),
                DY778Range(@"人数刷新间隔", @"liveInfo.refresh", 2, 10, @"秒"),
                DY778Row(@"显示开播时长", @"独立于在线人数开关", @"switch", @"liveInfo.cardDuration", @"clock"),
                DY778Row(@"卡片胶囊样式", @"对齐、上下顺序、大小 · 预览后保存", @"action", @"liveCardAppearance", @"slider.horizontal.3"),
                DY778Row(@"恢复直播卡片位置", @"重置卡片与小头像在横竖屏的位置及固定状态", @"action", @"resetLivePreviewPosition", @"arrow.uturn.backward")]),
            DY778Section(@"直播间浮层", @"默认显示独立胶囊，可拖动、长按固定，横竖屏分别记忆位置。收纳后在“直播工具”中按秒更新，按钮样式在“悬浮入口 → 入口外观”设置。", @[
                DY778Row(@"显示开播时长", @"显示本场时长，不影响直播卡片", @"switch", @"liveInfo.duration", @"clock.fill"),
                DY778Row(@"收纳开播时长", @"默认关闭，需同时开启“合并悬浮入口”", @"switch", @"liveEntries.collectDuration", @"square.grid.2x2"),
                DY778Row(@"时长胶囊样式", @"图标、文字、大小与颜色 · 独立预览", @"action", @"liveClockAppearance", @"slider.horizontal.3"),
                DY778Row(@"恢复默认位置", @"同时重置横屏和竖屏位置及固定状态", @"action", @"resetLiveClockPosition", @"arrow.uturn.backward")]),
            DY778Section(@"显示说明", @"在线人数以本次可读取的数据为准，可能随直播间刷新节奏变化；开播时长依据房间返回的开播时间计算。小头像自动使用更小、更淡的纯文字胶囊，人数按万/亿简写，时长自适应缩字，拖动位置单独记忆。卡片配色独立于直播间浮层。", @[])];
    } else if ([self.page isEqualToString:@"livePK"]) {
        self.title = @"PK进度条";
        self.sections = @[
            DY778Section(@"比分与差值", @"需要同时开启直播数据分析。复用本场 PK 榜单的精确分值，未确认双方归属时保留官方显示。", @[
                DY778Row(@"启用 PK 进度条", @"己方在左，对方在右，差值跟随红蓝交界移动", @"switch", @"livePK.enabled", @"chart.bar.fill"),
                DY778Row(@"启用直播数据分析", @"与“直播数据”共用开关和数据来源", @"switch", @"liveAnalysis.enabled", @"chart.bar.xaxis")]),
            DY778Section(@"差值胶囊", @"交界靠近两端时，优先保留完整比分。空间不足会暂时隐藏差值。", @[
                DY778Range(@"胶囊大小", @"livePK.scale", .75, 1.5, @"%"),
                DY778Row(@"胶囊底色", @"交界位置的胶囊背景", @"color", @"livePK.backgroundColor", @"paintpalette"),
                DY778Range(@"背景不透明度", @"livePK.opacity", 0, 1, @"%"),
                DY778Range(@"差值字号", @"livePK.fontSize", 8, 15, @"pt"),
                DY778Row(@"差值颜色", @"胶囊内的数字", @"color", @"livePK.textColor", @"textformat")]),
            DY778Section(@"两端比分", @"默认样式下，官方已经完整显示的精确分会保留原样。", @[
                DY778Range(@"比分字号", @"livePK.scoreSize", 8, 15, @"pt"),
                DY778Row(@"比分颜色", @"己方和对方的数字", @"color", @"livePK.scoreColor", @"textformat")])];
    } else if ([self.page isEqualToString:@"liveEntries"]) {
        self.title=@"悬浮入口";
        self.sections=@[
            DY778Section(@"入口管理", @"点“工具”展开已开启的入口。开播时长默认保留独立胶囊。请先在“直播信息 → 直播间浮层”开启显示，再选择是否收纳。收纳后即使隐藏文字，仍可点按查看时长。", @[
                DY778Row(@"自动贴边", @"停稳后滑入最近的左右边缘，隐藏一半", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
                DY778Row(@"合并悬浮入口", @"开启后显示一个工具入口，关闭后恢复各入口", @"switch", @"liveEntries.collect", @"square.grid.2x2.fill"),
                DY778Row(@"收纳开播时长", @"默认关闭，开启后将时长移入“直播工具”", @"switch", @"liveEntries.collectDuration", @"clock.fill"),
                DY778Range(@"收纳入口闲置不透明度", @"liveEntries.opacity", .25, 1, @"%"),
                DY778Row(@"入口外观", @"独立设置各入口图标、大小、文字和透明背景", @"nav", @"liveEntries.appearance", @"paintbrush.pointed"),
                DY778Row(@"恢复入口位置", @"恢复各入口和收纳入口在横竖屏的位置", @"action", @"liveEntries.resetPosition", @"arrow.uturn.backward")]),
            DY778Section(@"使用方式", @"自动贴边为所有直播悬浮入口的共同设置；各入口的不透明度可在对应功能页面独立调整，默认55%。停稳约1.8秒后收边，切后台、查看主页、弹窗及切换直播间后保持吸附，不自动重新展开。手动点击或拖动入口时恢复完整显示。工具菜单点空白处或关闭按钮收起，直播空白处双指双击仍可显隐全部入口。", @[])];
    } else if ([self.page isEqual:@"liveEntries.appearance"]) {
        self.title=@"入口外观";
        NSMutableArray *rows=[NSMutableArray new];
        for (NSDictionary *item in DY778LiveEntryAppearanceItems()) {
            NSString *identifier=item[@"key"];
            BOOL custom=DY778LiveEntryCustomizedIcon(identifier,nil)!=nil;
            NSString *detail=DY778LiveEntryTextHidden(identifier) ? @"仅显示图标" : DY778LiveEntryTransparent(identifier) ? @"透明背景" :
                (custom ? @"自定义图标" : @"默认外观");
            [rows addObject:DY778Row(item[@"name"],detail,@"entryAppearance",identifier,item[@"icon"])];
        }
        self.sections=@[DY778Section(@"悬浮按钮",nil,rows)];
    } else if ([self.page hasPrefix:@"liveEntries.appearance."]) {
        NSDictionary *item=[self liveEntryAppearanceItem];
        NSString *identifier=item[@"key"];
        self.title=item[@"name"];
        self.sections=identifier ? @[DY778Section(@"按钮外观",nil,@[
            DY778Row(self.entryIconLoading ? @"正在读取图片…" : @"从相册选择",@"PNG、GIF、APNG，保留透明区域和动画",@"action",@"liveEntries.pickIcon",item[@"icon"]),
            DY778Row(@"从文件导入",@"选择原始图片文件",@"action",@"liveEntries.pickFile",@"folder"),
            DY778Range(@"图标大小",DY778LiveEntryScaleKey(identifier),.5,1.5,@"%"),
            DY778Row(@"隐藏入口文字",@"只显示居中的图标，收纳菜单同步生效",@"switch",DY778LiveEntryHideTextKey(identifier),@"textformat"),
            DY778Row(@"透明背景",@"单独调整此入口的背景显示",@"switch",DY778LiveEntryTransparentKey(identifier),@"circle.dashed"),
            DY778Row(@"恢复默认外观",@"恢复此入口的图标、大小、文字和背景",@"action",@"liveEntries.resetAppearance",@"arrow.counterclockwise")])] : @[];
    } else if ([self.page isEqualToString:@"liveIdentity"]) {
        self.title = @"直播身份";
        self.sections = @[
            DY778Section(@"直播间身份", @"可按默认设置或在直播卡片上选择游客／账号身份。游客身份使用独立 ttwid，不能评论、点赞、关注、送礼或参与互动。身份选择只作用于对应直播间。", @[
                DY778Row(@"隐身进入直播", @"允许默认游客进入；默认账号与卡片选择按各自身份生效", @"switch", @"liveTools.stealth", @"eye.slash"),
                DY778Options(@"默认进入身份", @"liveTools.defaultIdentity", @[@"当前账号", @"游客"], @[@"account", @"guest"]),
                DY778Row(@"直播卡片身份入口", @"游客／账号胶囊可独立拖动，长按固定或解除", @"switch", @"liveTools.cardIdentity", @"person.crop.circle.badge.checkmark"),
                DY778Row(@"卡片胶囊背景色", @"跟随主题时可使用恢复默认", @"color", @"liveTools.cardIdentity.backgroundColor", @"paintpalette"),
                DY778Row(@"卡片选中背景色", @"游客／账号选中状态", @"color", @"liveTools.cardIdentity.selectedColor", @"paintpalette"),
                DY778Row(@"卡片普通文字色", @"未选中状态", @"color", @"liveTools.cardIdentity.textColor", @"textformat"),
                DY778Row(@"卡片选中文字色", @"建议与背景保持足够对比", @"color", @"liveTools.cardIdentity.selectedTextColor", @"textformat"),
                DY778Range(@"卡片背景不透明度", @"liveTools.cardIdentity.backgroundOpacity", 0, 1, @"%"),
                DY778Row(@"恢复卡片胶囊配色", @"跟随主题 · 背景 92%", @"action", @"cardIdentity.resetStyle", @"arrow.counterclockwise"),
                DY778Row(@"卡片双指双击显隐", @"双指双击卡片空白处，隐藏或恢复当前卡片的插件信息与身份入口；不改变进入身份", @"switch", @"liveTools.cardIdentity.quickHide", @"hand.tap"),
                DY778Row(@"身份切换规则", @"从卡片进入按卡片选择；房间内上下滑切房按默认身份。入房后身份保持不变，只有手动切换才更改；切后台、下拉状态栏、查看主页、回复私信和小窗不会改变身份。真正退出或切到其他直播间后，下一次按入口规则重新确定。默认游客需开启隐身进入，卡片选择独立生效。", @"warning", @"liveTools.identityRules", @"exclamationmark.circle.fill"),
                DY778Row(@"获取游客 ttwid", @"打开独立网页，获取后轻点「保存」", @"action", @"fetchGuestTTWID", @"safari"),
                DY778Row(@"游客 ttwid", DY778LiveGuestNormalizeTTWID(DY778String(@"liveTools.ttwid")) ? @"已设置 · 点击修改或清除" : @"未设置 · 填写独立游客会话的 ttwid", @"action", @"editGuestTTWID", @"key"),
                DY778Row(@"直播间身份入口", @"独立显示当前身份，可手动切换，无需打开隐身进入", @"switch", @"liveTools.identityButton", @"person.crop.circle.badge.checkmark"),
                DY778Row(@"闲置自动吸附", @"与全部直播悬浮入口共用，吸附状态跨页面和房间保留", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
                DY778Range(@"入口闲置不透明度", @"liveTools.identityOpacity", .25, 1, @"%"),
                DY778Row(@"自动任务按房间身份执行", @"账号身份按已开启的红包、福袋、超级福袋及定时弹幕设置执行；游客或身份切换中暂停，开关保留。切回账号后恢复，无需关闭隐身进入。卡片与房内身份入口均独立控制", @"warning", @"liveTools.priority", @"exclamationmark.triangle.fill")])];
    } else if ([self.page isEqualToString:@"liveTools"]) {
        self.title = @"直播定时弹幕";
        self.sections = @[
            DY778Section(@"定时弹幕", @"任务只在当前前台直播间运行，切房、离开、进入后台、切换账号或关闭总开关都会停止。", @[
                DY778Row(@"启用定时弹幕", @"保存多条预选弹幕，按所选模式定时发送", @"switch", @"liveTools.scheduler", @"clock.badge.checkmark"),
                DY778Options(@"发送模式", @"liveTools.sendMode", @[@"单条重复", @"顺序循环", @"随机发送"], @[@0,@1,@2]),
                DY778Row(@"显示悬浮入口", @"点击弹幕图标打开，也可纳入统一收纳", @"switch", @"liveTools.floatingEntry", @"text.bubble"),
                DY778Row(@"闲置自动吸附", @"与全部直播悬浮入口共用，吸附后仅手动操作展开", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
                DY778Range(@"入口闲置不透明度", @"liveTools.schedulerOpacity", .25, 1, @"%"),
                DY778Row(@"双指长按入口", @"空白处长按约 0.65 秒，震动后松手打开", @"switch", @"liveTools.longPressEntry", @"hand.tap")]),
            DY778Section(@"入口说明", @"两个入口独立、立即生效，可任选一个或同时开启。切换入口不会停止已开始的任务。弹窗右上角＋用于添加预选弹幕。", @[]),
            DY778Section(@"发送说明", @"间隔支持 3–600 秒的整数，默认 10 秒。首次发送会等待一个完整间隔，每次提交后提示并轻震动。后台期间不补发。", @[DY778Row(@"注意抖音风控", @"频繁或重复发送可能被限制，无法保证每次正常发送。建议延长发送间隔。", @"warning", @"liveTools.risk", @"exclamationmark.triangle.fill")])];
    } else if ([self.page isEqualToString:@"lamp"]) {
        self.title=@"灯牌助手";
        self.sections=@[DY778Section(@"自动续灯", @"仅处理已关注、已加入粉丝团且灯牌点亮的普通直播间。每天每位主播最多尝试一次；任务已完成或报价不是 1 钻时跳过。", @[
            DY778Row(@"自动续灯牌", @"进入符合条件的直播间后，自动花费 1 钻完成续灯任务", @"switch", @"lamp.autoRenew", @"arrow.triangle.2.circlepath")]),
            DY778Section(@"消费说明", @"默认关闭。开启即允许自动消费钻石，每位符合条件的主播每天 1 钻。确认任务完成及扣钻后提示结果。切号、离房或后台时停止，已提交的任务当天不重复送礼。", @[])];
    } else if ([self.page isEqualToString:@"liveAnalysis"]) {
        self.title=@"直播数据分析";
        NSMutableArray *entryRows=[NSMutableArray arrayWithArray:@[
            DY778Row(@"启用直播数据分析", @"显示当前主播本场新增关注、在线数据和榜单", @"switch", @"liveAnalysis.enabled", @"chart.bar.fill"),
            DY778Row(@"前 9 观众送礼值", @"开启直播数据分析后，显示在线观众榜前 9 名送礼值，可切换原榜并刷新", @"switch", @"liveAnalysis.audienceValues", @"person.3.fill"),
            DY778Row(@"本地礼物榜", @"开启直播数据分析后，从本机进入直播间起记录收到的送礼消息。点送礼值查看礼物明细，离房清空。", @"switch", @"liveAnalysis.localGiftRank", @"gift.fill"),
            DY778Options(@"观众列表默认榜单", @"liveAnalysis.audienceDefault",
                @[@"前 9 贡献榜优先", @"原榜优先", @"本地礼物榜优先"], @[@"contribution", @"original", @"local"])
        ]];
        [entryRows addObjectsFromArray:@[
            DY778Row(@"仅显示图标", @"收起浮窗下方的文字", @"switch", @"liveAnalysis.compact", @"rectangle.compress.vertical"),
            DY778Row(@"闲置自动吸附", @"与全部直播悬浮入口共用，吸附后仅手动操作展开", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
            DY778Range(@"入口闲置不透明度", @"liveAnalysis.entryOpacity", .25, 1, @"%"),
            DY778Row(@"恢复浮窗位置", @"恢复直播数据入口的位置", @"action", @"liveAnalysis.resetPosition", @"arrow.uturn.backward")
        ]];
        self.sections=@[
            DY778Section(@"直播间入口", @"观众列表默认显示前 9 贡献榜，也可选原榜或本地礼物榜。每次重新打开时生效，列表内仍可手动切换。浮窗位置按横竖屏分别保存，双指双击直播画面可随其他助手一起显隐。", entryRows),
            DY778Section(@"显示内容", @"各项数据默认全开。只改变显示，不关闭业务或隐藏来源与错误提示。", @[
                DY778Row(@"自定义显示数据", @"选择当前主播、百强、PK、贡献和礼物明细的显示项目", @"nav", @"liveAnalysisDisplay", @"checklist")]),
            DY778Section(@"弹窗样式", @"预览并调整大小、透明度、圆角和拖动方式。", @[
                DY778Row(@"弹窗预览与自定义", @"内容随缩小适配，横竖屏位置分别记忆", @"action", @"liveAnalysisAppearance", @"slider.horizontal.3")]),
            DY778Section(@"直播站点会话", @"原生榜单随当前抖音账号切换，网页补充查询使用独立访客标识。公开榜单加载失败时可在下方更新访客标识。", @[
                DY778Row(@"获取 ttwid", self.indexing ? @"" : DY778LACredentialSummary(NO), @"action", @"liveAnalysis.getVisitor", @"key.fill"),
                DY778Row(@"清除分析 ttwid", @"暂停本功能使用 ttwid", @"action", @"liveAnalysis.clearVisitor", @"trash")]),
            DY778Section(@"数据说明", @"当前主播和百强卡片显示人气、在线、新增粉丝、助力、累计观看、点赞和粉丝团人数。未公开或未取得的数值保留提示，不按零展示。", @[
                DY778Row(@"观众送礼值范围", @"在线观众榜仅显示前 9 名送礼值，缺失数据会提示等待或暂未获取。", @"warning", @"liveAnalysis.audienceNotice", @"exclamationmark.circle"),
                DY778Row(@"礼物记录范围", @"仅显示本次连接实际收到并归属到该用户的礼物，早先送出的礼物可能未记录。", @"warning", @"liveAnalysis.giftNotice", @"exclamationmark.circle"),
                DY778Row(@"人气与贡献的统计口径", @"人气按榜单原文展示，缺失值不是零", @"action", @"liveAnalysis.info", @"info.circle")])];
    } else if ([self.page isEqualToString:@"redEnvelope"]) {
        self.title = @"红包助手";
        self.sections = @[
            DY778Section(@"启用", @"默认只抢免费红包。粉丝团、等级、关注、口令、送礼和不明条件均跳过。", @[
                DY778Row(@"启用红包助手", @"自动识别并抢当前房间符合条件的红包", @"switch", @"redEnvelope.enabled", @"dy778.redEnvelope"),
                DY778Row(@"未中奖自动关闭", @"仅关闭明确未中奖的结果弹窗，保留中奖、待开奖和支付页面", @"switch", @"redEnvelope.closeMiss", @"xmark.circle"),
                DY778Row(@"按当前房间身份参与", @"账号身份按已开启的设置自动参与；游客或切换中暂停。开关保持原样，切回账号后自动恢复", @"warning", @"redEnvelope.priority", @"exclamationmark.triangle.fill")]),
            DY778Section(@"自动抢红包", @"同一账号在同一场直播最多自动尝试一次 1 钻参与。其他红包仅在明确免费时继续。", @[
                DY778Row(@"参与需 1 钻的红包", @"仅在同卡标价 1 钻且无其他任务时尝试一次，可自动确认本次人气票支付。回执不明也不重复送票。", @"switch", @"redEnvelope.allowOneDiamond", @"diamond.fill"),
                DY778Range(@"操作等待时间", @"redEnvelope.delay", 0, 5, @"秒")]),
            DY778TimingSection(@"redEnvelope"),
            DY778Section(@"提醒与反馈", @"已抢表示点抢后已确认进入等待或结果状态，不代表中奖。未确认时不会计入已抢数量；开奖结果仅按官方页面或回执显示。三个助手的提醒统一排队，上一条向下淡出后再显示下一条。", @[
                DY778Row(@"进度与结果提醒", @"显示已抢数量、1 钻参与与扣费提示、条件跳过及开奖结果", @"switch", @"redEnvelope.notifyResult", @"bell.badge"),
                DY778Row(@"轻触反馈", @"确认参与后提供触感", @"switch", @"redEnvelope.haptics", @"hand.tap")]),
            DY778Section(@"悬浮入口", @"有当前可处理的红包时显示，可拖动并分别记住横竖屏位置。点按查看本场红包；隐藏入口不关闭已开启的任务。", @[
                DY778Row(@"显示悬浮入口", @"在直播画面查看红包与参与状态", @"switch", @"redEnvelope.showEntry", @"dy778.redEnvelope"),
                DY778Row(@"闲置自动吸附", @"与全部直播悬浮入口共用，吸附后仅手动操作展开", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
                DY778Range(@"入口闲置不透明度", @"redEnvelope.entryOpacity", .25, 1, @"%"),
                DY778Row(@"收起悬浮入口", @"收起时只显示图标", @"switch", @"redEnvelope.compact", @"rectangle.compress.vertical")]),
            DY778Section(@"记录与位置", @"记录保留已发生的操作与结果，未取得官方结果时保持待确认。恢复位置会同时重置横屏和竖屏的红包入口。", @[
                DY778Row(@"最近参与记录", @"查看当前账号近期参与、条件与官方结果", @"action", @"redEnvelopeHistory", @"clock.arrow.circlepath"),
                DY778Row(@"恢复悬浮入口位置", @"恢复直播画面右侧的默认位置", @"action", @"resetRedEnvelopePosition", @"arrow.uturn.backward")])];
    } else if ([self.page isEqualToString:@"superLucky"]) {
        self.title = @"超级福袋助手";
        self.sections = @[
            DY778Section(@"启用", @"助手默认关闭。部分超级福袋任务可能附带关注主播，请确认能够接受后再启用。启用后只处理当前前台直播间已确认免费的任务；活动按钮明确要求关注主播时，会按本场主播执行关注。付费、钻石灯牌和未确认条件会跳过。", @[
                DY778Row(@"启用超级福袋助手", @"自动读取条件、完成免费任务并确认报名", @"switch", @"superLucky.enabled", @"gift.circle.fill") ,
                DY778Row(@"未中奖自动关闭", @"仅关闭明确未中奖的结果弹窗，保留中奖、待开奖和支付页面", @"switch", @"superLucky.closeMiss", @"xmark.circle")]),
            DY778Section(@"自动参与", @"指定评论及已确认免费的购物粉丝团任务会自动处理。活动按钮明确写有“关注主播”时，助手会核验本场主播并提交一次关注；参与任务可能附带关注主播，请确认能够接受后再启用。不会伪造报名成功或自动取消已有关注。观看时长任务会在其他条件可满足且剩余时间足够时等待，达标后核对官方资格并自动参与；后台暂停计时，切房重新核对。每步按设置等待，默认0.3秒；已保存的等待时间保持原值。切房、退后台或关闭助手会停止当前任务。", @[
                DY778Range(@"操作等待时间", @"superLucky.delay", 0, 5, @"秒")]),
            DY778TimingSection(@"superLucky"),
            DY778Section(@"提醒与反馈", @"报名经官方确认后才显示成功对勾，不代表中奖。福袋、红包和超级福袋提示按到达顺序逐条展示，切房或退后台后取消过期提醒。", @[
                DY778Row(@"开奖前提醒", @"已在对应直播间时不弹窗", @"switch", @"superLucky.drawReminder", @"alarm"),
                DY778Row(@"提前提醒秒数", @"可输入15–30秒，默认15秒；修改后对尚未提醒的福袋实时生效", @"number", @"superLucky.drawReminderSeconds", @"timer"),
                DY778Row(@"参与与跳过提醒", @"显示观看等待、报名确认与无法参与的原因", @"switch", @"superLucky.notifyResult", @"bell.badge"),
                DY778Row(@"轻触反馈", @"开始等待观看或确认参与时提供触感", @"switch", @"superLucky.haptics", @"hand.tap")]),
            DY778Section(@"悬浮入口", @"和其他直播入口统一排列并避让，可拖动、分别保存横竖屏位置。直播空白处双指双击一起隐藏或显示；隐藏不停止自动参与。点按打开活动详情弹窗。", @[
                DY778Row(@"显示悬浮入口", @"查看奖品、开奖时间、参与条件与处理进度", @"switch", @"superLucky.showEntry", @"gift.circle"),
                DY778Row(@"闲置自动吸附", @"与全部直播悬浮入口共用，吸附后仅手动操作展开", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
                DY778Range(@"入口闲置不透明度", @"superLucky.entryOpacity", .25, 1, @"%"),
                DY778Row(@"收起悬浮入口", @"收起时只显示图标；等待观看期间仍显示倒计时", @"switch", @"superLucky.compact", @"rectangle.compress.vertical")]),
            DY778Section(@"记录与位置", @"参与记录按账号区分，合计保留最近200条活动、跳过原因和条件摘要。中奖与领取请查看官方界面。", @[
                DY778Row(@"最近参与记录", @"查看当前账号的活动条件与处理记录", @"action", @"superLuckyHistory", @"clock.arrow.circlepath"),
                DY778Row(@"恢复悬浮入口位置", @"同时重置横屏和竖屏位置", @"action", @"resetSuperLuckyPosition", @"arrow.uturn.backward")])];
    } else if ([self.page isEqualToString:@"recording"]) {
        self.title=@"拍摄增强";
        self.sections=@[
            DY778Section(@"视频拍摄时长", @"默认关闭。开启后重新进入拍摄页即可生效，无需因切换此开关重启抖音。支持相机→视频及普通分段视频，拍摄上限 99999 秒（27小时46分39秒）。关闭、切到照片等其他拍摄类型或进入编辑页时恢复原生上限。安装新包后需完全退出并重开抖音。", @[
                DY778Row(@"延长视频拍摄", @"普通视频拍摄上限 99999 秒", @"switch", @"record.extendedDuration", @"video.badge.plus")]),
            DY778Section(@"适用范围", @"仅扩展普通视频拍摄。照片、实况、私信拍摄、合拍、模板与已限定素材时长的模式保持原规则。实际可录时长受设备、空间及系统影响；编辑和发布仍以抖音允许的时长为准。", @[])];
    } else if ([self.page isEqualToString:@"aiComment"]) {
        self.title=@"AI 评论";
        self.sections=@[
            DY778Section(@"生成评论",@"点键盘工具栏的 AI 开始分析。收起评论区后进度会继续，重新打开同一作品的评论区可查看结果。",@[
                DY778Row(@"启用 AI 评论",@"",@"switch",@"aiComment.enabled",@"text.bubble"),
                DY778Options(@"评论人设",@"aiComment.personaPreset",
                    @[@"自定义",@"自然随和",@"幽默接梗",@"暖心鼓励",@"细节观察",@"好奇提问",@"简短直白",@"文艺清新",@"理性分析",@"摄影爱好者",@"美食探店",@"运动迷",@"萌宠爱好者"],
                    @[@"",@"自然随和的普通观众，用中文写一句自己的观察，不堆表情。",
                      @"像朋友一样接住作品里的笑点，用一句轻松的俏皮话，不嘲笑人物。",
                      @"语气温和，指出一个具体用心之处并真诚鼓励，不用夸张的赞美。",
                      @"留心一个容易错过的细节，说说它给你的感受，避免复述标题。",
                      @"挑一个作品没有解释的细节，向作者提一个简短又具体的问题。",
                      @"直说最有感触的一点，尽量在十二个字内，不加表情和话题标签。",
                      @"从画面或文字里挑一个意象，用平实又有画面感的一句话写下感受。",
                      @"根据作品给出的信息，说一个简明有依据的看法，拿不准的地方用疑问句。",
                      @"像爱拍照的朋友，聊构图、光影或色彩中最出彩的一点，不猜设备参数。",
                      @"从呈现的食材、做法或摆盘切入，口语化表达食欲，不假装吃过。",
                      @"像一起看比赛的朋友，抓住一个动作或转折，简短说出当时的感受。",
                      @"从小动物的动作或表情出发，配一句有趣的内心独白。"]),
                DY778Row(@"编辑自定义人设",DY778AISettingSummary(@"aiComment.persona"),@"action",@"aiComment.persona",@"person"),
                DY778Options(@"模型输入",@"aiComment.mode",@[@"视频取帧 / 图集",@"视频直传（兼容服务）",@"仅作者文案"],@[@"frames",@"video",@"text"])]),
            DY778Section(@"模型服务",@"每次点击生成，会把人设、作者文案及所选媒体发送给这里配置的服务。普通图文接口使用取帧模式，视频直传支持 8 MB 以内的 MP4，超限改用取帧。",@[
                DY778Row(@"服务地址",DY778AISettingSummary(@"aiComment.base"),@"action",@"aiComment.base",@"network"),
                DY778Row(@"API 密钥",DY778AISettingSummary(@"aiComment.key"),@"action",@"aiComment.key",@"key"),
                DY778Row(@"选择模型",DY778String(@"aiComment.model").length ? DY778String(@"aiComment.model") : @"获取服务的模型列表，或手动填写 ID",@"nav",@"aiComment.models",@"cpu"),
                DY778Options(@"思考等级",@"aiComment.reasoningEffort",@[@"模型默认",@"低",@"中",@"高"],@[@"auto",@"low",@"medium",@"high"]),
                DY778Row(@"服务余额",self.relayLoading ? @"正在查询…" : (self.relayStatus ?: @"点此查询当前密钥可查看的余额"),@"action",@"aiComment.balance",@"creditcard")]),
            DY778Section(@"按钮图标",@"支持透明 PNG、GIF 和 APNG。",@[
                DY778Row(@"从相册导入",@"",@"action",@"aiComment.iconPhotos",@"photo"),
                DY778Row(@"从文件导入",@"",@"action",@"aiComment.iconFiles",@"folder"),
                DY778Row(@"恢复默认 AI 图标",@"",@"action",@"aiComment.iconReset",@"arrow.uturn.backward")])];
    } else if ([self.page isEqualToString:@"aiComment.models"]) {
        self.title=@"选择模型";
        self.sections=[self modelPickerSections];
    } else if ([self.page isEqualToString:@"aiComment.toolbar"]) {
        self.title=@"键盘工具栏";
        self.sections=[self commentToolbarSections];
    } else if ([self.page isEqualToString:@"comments"]) {
        self.title = @"评论设置";
        NSArray *presetPatterns=DY778CommentPresetPatterns();
        NSArray *rules=DY778CommentSymbolRules([DY778Preferences() objectForKey:@"comments.colorSymbols"]);
        NSMutableArray *symbolRows=[NSMutableArray new];
        for (NSUInteger i=0;i<rules.count;i++) {
            NSDictionary *style=DY778CommentStyleForType([rules[i][@"type"] integerValue]);
            [symbolRows addObject:DY778Row(style[@"name"],@"",@"commentSymbol",@(i).stringValue,style[@"icon"])];
        }
        if (rules.count<8) [symbolRows addObject:DY778Row(@"添加符号组",@"为新的文字范围选择符号和标识",@"action",@"addCommentSymbol",@"plus.circle")];
        [symbolRows addObject:DY778Row(@"恢复默认符号",@"《》AI · 【】私信 · {}链接 · <>播放 · 「」对话 · 〔〕纯蓝色",@"action",@"resetCommentSymbols",@"arrow.uturn.backward")];
        self.sections = @[
            DY778Section(@"评论输入",@"",@[
                DY778Row(@"AI 评论",@"人设、模型服务与生成入口",@"nav",@"aiComment",@"text.bubble"),
                DY778Row(@"键盘工具栏",@"调整 AI 和原生按钮的顺序与显示",@"nav",@"aiComment.toolbar",@"slider.horizontal.3")]),
            DY778Section(@"评论排序", @"默认关闭。开启后重新打开评论区即可，在右上角放大按钮左侧显示排序图标；切换此开关无需重启抖音。安装新包后需完全退出并重开抖音。可选点赞最多、回复最多、时间最近、图片实况或恢复默认；按当前作品记住选择。只整理已经加载的评论，继续下滑加载后会重新排序。图片实况优先显示图片或实况评论，其余评论保留；置顶与特殊内容保留位置，回复随主评论移动。", @[
                DY778Row(@"启用评论排序", @"点赞最多 · 回复最多 · 时间最近 · 图片实况 · 恢复默认", @"switch", @"comments.sortEnabled", @"line.3.horizontal.decrease"),
                DY778Row(@"排序按钮外观", @"自定义图标 · 保留图片透明区域 · 透明按钮背景", @"action", @"commentSort.appearance", @"paintpalette")]),
            DY778Section(@"正文显示", @"默认关闭。开启后立即展开当前可见的长评论，后续浏览的长评论也会自动展开。仍可点击“收起”，在当前评论面板内不会再次自动展开您手动操作过的评论。", @[
                DY778Row(@"评论正文默认展开", @"保留原生展开与收起操作", @"switch", @"comments.enabled", @"text.alignleft")]),
            DY778Section(@"评论可见性", @"发布成功8秒后开始查询，结果直接Toast并轻震动。", @[
                DY778Row(@"评论可见性检测（测试）", @"独立开关与检测范围说明", @"nav", @"commentVisibility", @"eye")]),
            DY778Section(@"评论文字样式", @"用于新发布的评论和回复正文，可与图片、表情包或语音共发。选择预设蓝字后，直接输入正文即可按所选标识和排列发送，无需符号。", @[
                DY778Options(@"发布样式", @"comments.publishColor", @[@"默认文字", @"符号标记蓝字", @"预设蓝字"], @[@"default", @"symbols", @"preset"])]),
            DY778Section(@"预设蓝字", @"先选择蓝字标识，再选择排列。全蓝、单字交替、双字交替、首字、尾字或首尾字均按正文顺序处理；表情按一个完整字符计算，黑字沿用当前主题的普通文字颜色。原生@和时间戳保留。", @[
                DY778Row(@"蓝字标识", @"AI · 私信 · 链接 · 播放 · 对话 · 纯蓝色", @"commentPresetType", @"comments.presetType", @"textformat"),
                DY778Options(@"蓝字排列", @"comments.presetPattern", [presetPatterns valueForKey:@"name"], [presetPatterns valueForKey:@"id"])]),
            DY778Section(@"自定义蓝色符号", @"每组可修改左右符号，并从带图标的样式列表中选择 AI、私信、链接、播放、对话或纯蓝色。可在同一条评论中组合；不同组起始符号不能重叠，嵌套和未闭合符号保留原文。", symbolRows),
            DY778Section(@"效果预览", @"预设蓝字直接输入整句，符号模式可输入吉吉《祝》【你】{天天}<开心>「呀」〔！〕。每条最多新增32段蓝字；预设按所选排列处理正文，空白不单独标蓝，异常或超限时保留原文并提示。预览用于核对区间，最终颜色、图标及发布是否接受以抖音实际结果为准。", @[
                DY778Row(@"编辑示例", @"可输入整句文字，留空恢复自动示例", @"action", @"editCommentSample", @"square.and.pencil"),
                DY778Row(@"发送预览", @"", @"commentPreview", @"comments.colorPreview", @"paintpalette")])
        ];
    } else if ([self.page isEqualToString:@"commentVisibility"]) {
        self.title=@"评论可见性检测（测试）";
        self.sections=@[
            DY778Section(@"自动检测",@"发布成功 8 秒后检查当前账号的评论或回复列表，结果通过普通 Toast 提示。",@[
                DY778Row(@"启用自动检测",@"发布成功8秒后开始查询，结果直接提示",@"switch",@"comments.visibilityEnabled",@"eye")]),
            DY778Section(@"运行状态",DY778CommentVisibilityStatus(),@[]),
            DY778Section(@"\u7ed3\u679c\u542b\u4e49",@"\u7528\u300c\u300d\u6807\u51fa\u5bf9\u5e94\u8bc4\u8bba\uff0c\u8d85\u8fc7\u4e94\u4e2a\u5b57\u7b26\u53ea\u663e\u793a\u5f00\u5934\u3002\u53ef\u89c1\u6216\u4e0d\u53ef\u89c1\u4ec5\u6307\u672c\u6b21\u67e5\u8be2\u7684\u9996\u5c4f\u5217\u8868\uff1b\u8bfb\u53d6\u5931\u8d25\u65f6\u63d0\u793a\u6682\u65e0\u6cd5\u5224\u65ad\u3002",@[])];
    } else if ([self.page isEqualToString:@"confirm"]) {
        self.title = @"操作确认";
        self.sections = @[
            DY778Section(@"作品互动", @"执行或取消对应操作前显示紧凑确认弹窗。选择暂不操作不会改变状态；等待确认期间若内容已切换，本次操作会取消。", @[
                DY778Row(@"点赞确认", @"作品点赞与取消点赞", @"switch", @"confirm.like", @"heart"),
                DY778Row(@"收藏确认", @"收藏与取消收藏", @"switch", @"confirm.favorite", @"bookmark"),
                DY778Row(@"关注确认", @"关注与取消关注", @"switch", @"confirm.follow", @"person.badge.plus")]),
            DY778Section(@"评论互动", @"适用于评论和回复，分别确认点赞、点踩及其取消操作。", @[
                DY778Row(@"评论点赞确认", @"点赞前确认，已点赞时确认取消", @"switch", @"confirm.commentLike", @"hand.thumbsup"),
                DY778Row(@"评论点踩确认", @"点踩前确认，已点踩时确认取消", @"switch", @"confirm.commentDislike", @"hand.thumbsdown")])];
    } else if ([self.page isEqualToString:@"edit"]) {
        self.title = @"编辑历史";
        self.sections = @[
            DY778Section(@"记录对方的编辑", @"与消息防撤回独立开关。开启后记录本机实际收到的消息版本；聊天信息页可单独管理每个会话。", @[
                DY778Row(@"记录编辑历史", @"保留原文和收到的编辑版本", @"switch", @"edit.enabled", @"pencil.circle"),
                DY778Row(@"编辑历史标记", @"消息旁显示入口，点按直达该条历史", @"switch", @"edit.badge", @"text.badge.plus"),
                DY778Row(@"标记文字", @"自定义文字或表情，后方显示已留存编辑次数", @"action", @"edit.badgeText", @"character.cursor.ibeam"),
                DY778Options(@"标记位置", @"edit.position", @[@"紧贴消息右侧", @"消息下方", @"消息上方"], @[@"right", @"below", @"above"]),
                DY778Row(@"聊天信息页入口", @"查看当前会话的全部编辑记录", @"switch", @"edit.archiveEntry", @"clock.arrow.circlepath")]),
            DY778Section(@"查看历史", @"按会话、消息和版本整理，区分原消息发送时间、编辑时间和本机接收时间。首次接收时已编辑的消息会注明原文未取得。", @[
                DY778Row(@"查看编辑历史", @"原文、各次编辑、最近变化与会话统计", @"action", @"editArchive", @"clock.arrow.circlepath")]),
            DY778Section(@"编辑消息外观", @"底色开关默认关闭，关闭时保持原来的气泡颜色。仅调整原本有背景的气泡；透明表情、图片和视频画面保持原样。同一条消息也已撤回时，已开启的撤回底色优先。", @[
                DY778Row(@"自定义编辑气泡底色", @"独立控制，不影响撤回气泡设置", @"switch", @"edit.tintBubble", @"paintbrush.pointed"),
                DY778Row(@"编辑气泡颜色", @"上方预览实时显示样式", @"color", @"edit.bubbleColor", @"eyedropper")]),
            DY778Section(@"编辑提醒", @"默认关闭。仅提醒本机已留存消息的新编辑版本，首次加载时已编辑的旧消息不提醒。前台显示卡片，后台实际收到事件时发送本地通知；点按直达该条历史。", @[
                DY778Row(@"对方编辑时提醒", @"仅对已开启编辑历史的会话生效", @"switch", @"edit.notifications", @"bell.badge"),
                DY778Row(@"提醒显示消息摘要", @"默认不显示正文，开启后显示最新留存内容", @"switch", @"edit.notificationPreview", @"text.bubble"),
                DY778Row(@"通知状态", @"检查系统权限与后台提醒说明", @"action", @"notificationStatus", @"bell")]),
            DY778Section(@"记录保留", @"0 表示不限。版本仅保存在本机；应用离线、挂起或未启用期间的版本无法补回。", @[
                DY778Row(@"历史保存天数", @"按最近编辑或留存时间计算", @"number", @"edit.retentionDays", @"calendar"),
                DY778Row(@"消息数量上限", @"每条消息的多个版本一起保留", @"number", @"edit.maxRecords", @"list.number")]),
            DY778Section(@"管理记录", DY778EditHistoryStatus(), @[
                DY778Row(@"清空编辑历史", @"仅清空当前账号，可在历史内按会话删除", @"danger", @"clearEdits", @"trash")])];
    } else if ([self.page isEqualToString:@"recall"]) {
        self.title = @"消息留存";
        self.sections = @[
            DY778Section(@"按会话留存", @"开启总开关后，所有会话默认启用。聊天右上角 ··· → 本会话防撤回，可以单独关闭或开启，修改立即生效。", @[
                DY778Row(@"消息防撤回", @"保留本机已接收到的对方消息", @"switch", @"recall.enabled", @"arrow.uturn.backward.circle.fill"),
                DY778Row(@"撤回标记", @"显示已撤回状态，点按查看记录", @"switch", @"recall.badge", @"text.badge.checkmark"),
                DY778Row(@"标记文字", @"默认为已撤回，可自定义文字或表情", @"action", @"recall.badgeText", @"character.cursor.ibeam"),
                DY778Options(@"标记位置", @"recall.position", @[@"紧贴消息右侧", @"消息下方", @"消息上方"], @[@"right", @"below", @"above"]),
                DY778Row(@"聊天信息页记录入口", @"在会话设置中查看对应的撤回记录", @"switch", @"recall.archiveEntry", @"tray.full")]),
            DY778Section(@"查看留存", @"按联系人和群聊整理，作品卡片直接打开对应原作品。", @[
                DY778Row(@"已撤回的消息", @"按会话查看文字、图片、表情与作品", @"action", @"archive", @"person.2")]),
            DY778Section(@"撤回提醒", @"仅提醒已开启防撤回的会话。前台显示消息卡片；后台收到事件时发送系统通知。抖音被系统挂起或关闭时，插件不能独立接收新消息。", @[
                DY778Row(@"对方撤回时提醒", @"前台提醒卡片 · 后台系统通知", @"switch", @"recall.notifications", @"bell.badge"),
                DY778Row(@"提醒显示消息摘要", @"允许在通知中显示已保存的文字或作品标题", @"switch", @"recall.notificationPreview", @"text.bubble"),
                DY778Row(@"通知状态", @"检查系统权限与后台提醒说明", @"action", @"notificationStatus", @"bell")]),
            DY778Section(@"撤回消息外观", @"默认保留原气泡皮肤。开启普通气泡后，只替换文字消息的皮肤装饰；自定义撤回颜色开启时优先使用该颜色。表情、图片和视频保持原样。右侧同时显示时间与标记时，自动上下排列。", @[
                DY778Row(@"撤回后使用普通气泡", @"默认保留皮肤；开启后恢复纯色气泡", @"switch", @"recall.plainBubbleOnSkin", @"circle.lefthalf.filled"),
                DY778Row(@"自定义撤回气泡底色", @"让保留的消息更容易辨认", @"switch", @"recall.tintBubble", @"paintbrush.pointed"),
                DY778Row(@"撤回气泡颜色", @"选择适合当前聊天背景的颜色", @"color", @"recall.bubbleColor", @"eyedropper")]),
            DY778Section(@"记录保留", @"保存消息正文及分享评论首次收到的文字和作者。默认天数和数量均为 0，不自动删除；手动清理或主动设置限制仍会删除记录。作品及媒体能否打开取决于原内容。", @[
                DY778Row(@"记录保存天数", @"0 表示永久保存，直到手动清理", @"number", @"recall.retentionDays", @"calendar"),
                DY778Row(@"记录数量上限", @"0 表示不限制条数", @"number", @"recall.maxRecords", @"list.number")]),
            DY778Section(@"管理本机空间", @"也可以在联系人记录中只清理一个会话。以下操作仅影响当前账号，清理前会再次确认。", @[
                DY778Row(@"记录统计", @"查看当前账号的撤回记录和会话数量", @"action", @"storageStats", @"externaldrive"),
                DY778Row(@"清空当前账号记录", @"删除全部本地消息记录", @"danger", @"clearArchive", @"trash")])
        ];
    } else if ([self.page isEqualToString:@"time"]) {
        self.title = @"时间标签";
        self.sections = @[
            DY778Section(@"显示", @"仅真实聊天消息显示时间；系统提示、商家评价和其他非消息内容不加标签。随收发贴边时，收到的在右，发出的在左。长文本或卡片旁边空间不足时单独预留一行，上下位置同样预留，不越出消息行边界。", @[
                DY778Row(@"显示消息时间", @"支持文字、图片、语音、视频、表情和分享等聊天消息", @"switch", @"time.enabled", @"clock"),
                DY778Row(@"隐藏原生时间提示", @"自定义时间开启时生效", @"switch", @"time.hideOfficial", @"eye.slash"),
                DY778Options(@"标签位置", @"time.position", @[@"随收发贴边", @"气泡下方", @"气泡上方"], @[@"right", @"below", @"above"])]),
            DY778Section(@"时间格式", @"智能日期会区分今天、昨天和更早日期。自定义格式使用 Apple 日期格式，例如 HH:mm:ss、MM-dd HH:mm。", @[
                DY778Options(@"时间样式", @"time.format", @[@"14:26", @"14:26:08", @"10-30 14:26", @"2026-10-30 14:26:08"], @[@"HH:mm", @"HH:mm:ss", @"MM-dd HH:mm", @"yyyy-MM-dd HH:mm:ss"]),
                DY778Row(@"自定义格式", @"编辑并实时预览效果", @"action", @"customFormat", @"character.cursor.ibeam"),
                DY778Row(@"智能日期", @"让不同时段一眼可辨", @"switch", @"time.smartDate", @"calendar")]),
            DY778Section(@"标签外观", @"上方预览会随设置更新。颜色在不同背景下会调整可读性。", @[
                DY778Range(@"文字大小", @"time.fontSize", 9, 17, @"pt"),
                DY778Row(@"文字颜色", @"选择自定义文字颜色", @"color", @"time.color", @"eyedropper"),
                DY778Row(@"胶囊背景", @"增强复杂聊天背景下的辨识度", @"switch", @"time.background", @"capsule"),
                DY778Range(@"标签不透明度", @"time.opacity", .35, 1, @"%")])
        ];
    } else if ([self.page isEqualToString:@"lucky"]) {
        self.title = @"福袋助手";
        self.sections = @[
            DY778Section(@"进入直播后开始", @"普通福袋默认只处理免费评论和报名。确认模式先展示本场条件，自动模式按下方授权执行。超级福袋请使用独立的超级福袋助手。", @[
                DY778Row(@"启用福袋助手", @"只处理你当前正在观看的直播间", @"switch", @"lucky.enabled", @"gift"),
                DY778Row(@"未中奖自动关闭", @"仅关闭明确未中奖的结果弹窗，保留中奖、待开奖和支付页面", @"switch", @"lucky.closeMiss", @"xmark.circle"),
                DY778Options(@"参与方式", @"lucky.mode", @[@"确认后参与", @"自动参与"], @[@"confirm", @"auto"]),
                DY778Row(@"开奖前提醒", @"已在对应直播间时不弹窗", @"switch", @"lucky.drawReminder", @"alarm"),
                DY778Row(@"提前提醒秒数", @"可输入15–30秒，默认15秒；修改后对尚未提醒的福袋实时生效", @"number", @"lucky.drawReminderSeconds", @"timer"),
                DY778Row(@"发现福袋时弹窗", @"确认模式显示；点 X 后仅当前直播间不再提醒", @"switch", @"lucky.prompt", @"rectangle.on.rectangle"),
                DY778Range(@"操作等待时间", @"lucky.delay", .5, 5, @"秒")]),
            DY778TimingSection(@"lucky"),
            DY778Section(@"额外参与条件", @"两项独立，默认关闭。粉丝团步骤仅限明确标价 1 钻的新加入；实际扣费以官方记录为准，等级不足或无法核实条件时跳过。", @[
                DY778Row(@"加入粉丝团（1 钻）", @"自动模式下，按条件评论后可花 1 钻入团。遇到本场对应的支付提示会选择「确认并不再提醒」，官方后续可能不再提醒。", @"switch", @"lucky.allowFanJoin", @"star.circle"),
                DY778Row(@"允许自动关注主播", @"关闭时拦截关注条件并跳过本场；默认关闭。开启后仅在当前福袋面板出现明确的关注步骤时执行。", @"switch", @"lucky.allowFollow", @"person.badge.plus")]),
            DY778Section(@"直播里的提示", @"已有本主播有效灯牌且等级达标时继续报名；未达标时提醒跳过，资格查询失败会单独说明。同场不重复提醒，详细结果可在记录中查看。", @[
                DY778Row(@"直播悬浮入口", @"小型入口可拖动，点按查看本场福袋", @"switch", @"lucky.showStatus", @"waveform.path"),
                DY778Row(@"闲置自动吸附", @"与全部直播悬浮入口共用，吸附后仅手动操作展开", @"switch", @"liveEntries.snapToEdge", @"rectangle.leadinghalf.inset.filled"),
                DY778Range(@"入口闲置不透明度", @"lucky.entryOpacity", .25, 1, @"%"),
                DY778Row(@"收起悬浮入口", @"收起时只显示图标，长按切换展开状态", @"switch", @"lucky.compact", @"rectangle.compress.vertical"),
                DY778Row(@"轻触反馈", @"需要处理或参与确认时提供触感", @"switch", @"lucky.haptics", @"hand.tap")]),
            DY778Section(@"离开直播后", @"历史只记录已经发生的操作与结果，退出房间后不会继续执行旧任务。", @[
                DY778Row(@"最近参与记录", @"查看房间、奖品、时间与参与状态", @"action", @"luckyHistory", @"clock.arrow.circlepath")])
        ];
    } else if ([self.page isEqualToString:@"liveLike"]) {
        self.title = @"直播自动点赞";
        self.sections = @[
            DY778Section(@"双击开始本轮", @"开启后，在正在观看的直播画面双击，按设定次数逐次点赞，提交完成后停止。再次双击、离开直播、切到后台或关闭开关会结束本轮，返回后需重新双击。", @[
                DY778Row(@"启用自动点赞", @"保留原有双击操作，每次手动开始", @"switch", @"liveLike.enabled", @"hand.thumbsup"),
                DY778Row(@"每轮点赞次数", @"1–9999 次，默认 100 次", @"number", @"liveLike.target", @"number")]),
            DY778Section(@"点赞节奏", @"点赞间隔支持 0.1–2 秒，默认 0.3 秒。每完成 20 次自动点赞，将下一次间隔调整为设定的休息时间（0.5–3 秒，默认 1 秒），且不短于点赞间隔；等待提交反馈时可能更久。修改次数或节奏会结束正在进行的任务；特效开关可即时切换。", @[
                DY778Range(@"点赞间隔", @"liveLike.interval", .1, 2, @"秒"),
                DY778Range(@"每 20 次休息", @"liveLike.pause", .5, 3, @"秒"),
                DY778Row(@"恢复推荐节奏", @"间隔 0.3 秒，每 20 次休息 1 秒；升级保留已有自定义值", @"action", @"liveLike.resetPace", @"arrow.counterclockwise")]),
            DY778Section(@"次数与显示", @"顶部仅显示“自动点赞中 已执行次数/目标次数”，不包含触发时的手动双击。达到目标后等待本轮提交结果，确认完成后提示自动收起。直播间总数还包含其他观众的点赞，并受刷新节奏和平台计数规则影响，实际增量以直播间显示为准。网络异常、提交受限或长时间未收到反馈时会停止本轮。\n\n间隔和休息时间越短、连续使用越频繁，越容易触发抖音的频率限制或风控，可能出现限制、延迟、少计，甚至总点赞数不变。顶部进度表示本机执行次数，不等于服务器新增点赞数。建议优先使用默认节奏，按需设置次数；如遇异常，可延长间隔或休息时间、稍后再试。次数上限与短暂停顿用于控制连续操作，不代表免受风控。", @[
                DY778Row(@"屏蔽点赞特效", @"隐藏直播间点击爱心、飘心及连击特效，独立生效，保留点赞计数与进度", @"switch", @"liveLike.hideEffects", @"eye.slash"),
                DY778Row(@"单行进度", @"显示本轮已执行次数，提交确认完成后自动收起。", @"info", @"liveLike.progress", @"info.circle")])
        ];
    } else if ([self.page isEqualToString:@"autoPlay"]) {
        self.title = @"自动播放";
        NSMutableArray *sections = [NSMutableArray arrayWithObject:
        DY778Section(@"\u81ea\u52a8\u64ad\u653e", @"\u603b\u5f00\u5173\u53ca\u5404\u9875\u9762\u8303\u56f4\u9ed8\u8ba4\u5173\u95ed\u3002\u8bf7\u5f00\u542f\u603b\u5f00\u5173\u5e76\u9009\u62e9\u9700\u8981\u8fde\u64ad\u7684\u9875\u9762\uff1b\u4f5c\u54c1\u7ed3\u675f\u540e\u5c3d\u5feb\u5207\u6362\uff0c\u5c55\u5f00\u8bc4\u8bba\u5217\u8868\u65f6\u505c\u7559\u5f53\u524d\u4f5c\u54c1\u3002", @[
            DY778Row(@"启用自动播放", @"与播完自动暂停互斥，切换前会请你确认", @"switch", @"autoPlay.enabled", @"play.circle")])];
        if (DY778Bool(@"autoPlay.enabled")) {
            [sections addObject:DY778Section(@"播放范围", @"各页面可独立选择。搜索页仅在打开单条作品后连播。", @[
                DY778Row(@"推荐页", @"首页推荐的作品", @"switch", @"autoPlay.recommend", @"house"),
                DY778Row(@"搜索页", @"从搜索结果打开的作品", @"switch", @"autoPlay.search", @"magnifyingglass"),
                DY778Row(@"个人主页", @"从自己或他人主页打开的作品", @"switch", @"autoPlay.profile", @"person.crop.circle")])];
            [sections addObject:DY778Section(@"直播卡片", @"在选中的页面遇到直播卡片时，停留指定时间后继续下一条。", @[
                DY778Options(@"卡片停留时间", @"autoPlay.liveSeconds",
                    @[@"3 秒", @"4 秒", @"5 秒", @"6 秒", @"7 秒", @"8 秒", @"9 秒", @"10 秒", @"11 秒", @"12 秒", @"13 秒", @"14 秒", @"15 秒"],
                    @[@3, @4, @5, @6, @7, @8, @9, @10, @11, @12, @13, @14, @15])])];
        }
        self.sections = sections;
    } else if ([self.page isEqualToString:@"purify"]) {
        self.title=@"净化与过滤";
        self.sections=@[
            DY778Section(@"总开关", @"只处理首页推荐中之后加载的作品，不改动已经显示的内容；自己的作品始终保留。若一批作品全部命中，会原样放行，避免出现空白页。", @[
                DY778Row(@"启用净化与过滤", @"关闭后下方所有规则都不生效", @"switch", @"purify.enabled", @"line.3.horizontal.decrease.circle")]),
            DY778Section(@"按类型过滤", @"各项独立开关。付费内容与特殊卡片依赖抖音内部字段，不同版本可能识别不到。", @[
                DY778Row(@"广告", @"官方标记为广告的作品", @"switch", @"purify.ad", @"megaphone"),
                DY778Row(@"直播", @"推荐流里的直播卡片", @"switch", @"purify.live", @"dot.radiowaves.left.and.right"),
                DY778Row(@"购物", @"带商品、橱窗或星图推广的作品", @"switch", @"purify.shopping", @"cart"),
                DY778Row(@"付费内容", @"需要付费观看的作品", @"switch", @"purify.paid", @"yensign.circle"),
                DY778Row(@"特殊卡片", @"非普通作品的运营卡片", @"switch", @"purify.specialCard", @"rectangle.on.rectangle"),
                DY778Row(@"图文", @"图集和图文作品", @"switch", @"purify.photo", @"photo.on.rectangle"),
                DY778Row(@"长视频", @"时长达到所选分钟数的作品", @"switch", @"purify.longVideo", @"film"),
                DY778Options(@"长视频起点", @"purify.longVideo.minutes", @[@"3 分钟", @"5 分钟", @"10 分钟", @"20 分钟", @"30 分钟"], @[@3, @5, @10, @20, @30])]),
            DY778Section(@"屏蔽作者", @"填写昵称、抖音号或用户 ID，用逗号、顿号或换行分隔。昵称需要与作品上显示的完全一致。", @[
                DY778Row(@"屏蔽作者名单", @"这些作者的作品不再出现在推荐里", @"action", @"purify.editAuthors", @"person.crop.circle.badge.xmark")]),
            DY778Section(@"屏蔽关键词", @"文案中包含任一关键词的作品会被过滤，不区分大小写和全半角。关键词过短会误伤，建议至少两个字。", @[
                DY778Row(@"屏蔽关键词名单", @"按作品文案匹配", @"action", @"purify.editKeywords", @"text.badge.xmark")]),
            DY778Section(@"", @"推荐低赞过滤、已看过滤和广告章节跳过仍在「视频播放」页面设置。", @[
                DY778Row(@"前往视频播放", @"低赞过滤、已看过滤、广告章节", @"nav", @"playback", @"play.rectangle.fill")])];
    } else if ([self.page isEqualToString:@"mediaSave"]) {
        self.title=@"工具与下载";
        self.sections=@[
            DY778Section(@"入口", @"开启后，在首页推荐的作品上用两根手指长按约半秒，弹出保存菜单。仅对推荐页生效；直播间不支持。首次保存需要允许抖音向相册添加内容。", @[
                DY778Row(@"启用两指长按菜单", @"推荐页两指长按弹出", @"switch", @"mediaSave.enabled", @"hand.tap")]),
            DY778Section(@"菜单里显示的项目", @"取消勾选的项目不会出现在菜单里。音乐会交给系统分享面板，可存入「文件」。", @[
                DY778Row(@"保存视频", @"保存当前视频到相册，不含水印", @"switch", @"mediaSave.video", @"video"),
                DY778Row(@"保存全部图片", @"图文作品一次保存所有图片", @"switch", @"mediaSave.images", @"photo.stack"),
                DY778Row(@"保存封面", @"保存作品封面图", @"switch", @"mediaSave.cover", @"photo"),
                DY778Row(@"保存音乐", @"下载作品背景音乐", @"switch", @"mediaSave.music", @"music.note"),
                DY778Row(@"复制文案与昵称", @"复制作品文案或作者昵称", @"switch", @"mediaSave.copyText", @"doc.on.doc")]),
            DY778Section(@"下载选项", @"最高画质会在可用的清晰度里选码率最高的一档，文件更大、下载更慢。", @[
                DY778Row(@"优先最高画质", @"下载码率最高的视频", @"switch", @"mediaSave.highestQuality", @"sparkles.tv"),
                DY778Row(@"完成时震动", @"保存或复制成功后轻震一下", @"switch", @"mediaSave.haptic", @"iphone.radiowaves.left.and.right")])];
    } else if ([self.page isEqualToString:@"playbackScale"]) {
        self.title=@"播放界面比例";
        self.sections=@[DY778Section(@"大小调整", @"100% 为原始大小，调整后即时生效。", @[
            DY778Row(@"启用播放界面比例", @"关闭立即恢复原始大小，保留下方自定义比例", @"switch", @"playbackScale.enabled", @"switch.2"),
            DY778Range(@"右侧栏", @"playbackScale.right", .5, 1.5, @"%"),
            DY778Range(@"昵称", @"playbackScale.nickname", .5, 1.5, @"%"),
            DY778Range(@"文案", @"playbackScale.caption", .5, 1.5, @"%")]),
            DY778Section(@"", @"", @[DY778Row(@"恢复原始比例", @"三项恢复为 100%", @"action", @"playbackScale.reset", @"arrow.counterclockwise")])];
    } else if ([self.page isEqualToString:@"playback"]) {
        self.title = @"视频播放";
        self.sections = @[
            DY778Section(@"播放结束", @"暂停后可手动重播或切换下一条。", @[
                DY778Row(@"播完自动暂停", @"与自动播放互斥，切换前会请你确认", @"switch", @"playback.stopAtEnd", @"pause.circle")]),
            DY778Section(@"广告章节", @"依据视频的原生广告章节标记，只跳过确认的广告章节。跳过成功后显示提示，继续播放并同步弹幕；未标记或时间无效的章节不处理。", @[
                DY778Row(@"自动跳过广告章节", @"跳过视频进度条中明确标记的广告章节", @"switch", @"playback.skipAdChapters", @"forward.end")]),
            DY778Section(@"文案标签", @"默认关闭。开启后保留作品文案和标签文字，阻止文案标签跳转搜索；@用户和文案展开仍可使用。关闭后恢复原有点击行为。", @[
                DY778Row(@"文案标签禁止跳转搜索", @"保留文字显示，阻止点击标签进入搜索", @"switch", @"caption.disableSearchJump", @"text.badge.minus")]),
            DY778Section(@"后台播放", @"默认关闭。仅在抖音视频或非互动直播转入后台时尝试共播。通话、录音和连麦除外；系统或其他应用仍可能中断播放。", @[
                DY778Row(@"后台音频共播", @"在普通视频或非互动直播播放时提前允许混音，切后台后保留。需抖音本身支持后台播放。", @"switch", @"playback.backgroundMix", @"speaker.wave.2")]),
            DY778Section(@"声音增强", @"支持 +30%–+300% 整数自定义，首次启用后如未生效请切换视频。仅用于前台普通播放，草稿、拍摄与剪辑保留原声。+30%为压缩前1.3倍、+100%为2倍、+300%为4倍。高增益会压缩峰值，可能改变音色或产生失真；建议从 +30% 开始按需调整。实际响度受音源和设备限制，保留静音与麦克风输入。", @[
                DY778Options(@"播放音量增强", @"playback.audioBoost", @[@"禁用", @"+30%", @"+50%", @"+100%", @"+150%", @"+200%", @"自定义…"], @[@0, @30, @50, @100, @150, @200, @-1]),
                DY778Row(@"声音增强状态", @"查看实际采样变化与累计处理情况", @"action", @"audioBoostStatus", @"waveform")]),
            DY778Section(@"推荐低赞过滤", @"默认关闭。开启后过滤首页后续推荐中点赞数低于门槛的作品，等于门槛保留；不会改动已显示的作品。直播卡片、未知点赞数和明确的非推荐来源保留。若一批作品全部低于门槛，保留其中最高赞的一条，避免空白页或反复请求；门槛越高，可见内容越少。", @[
                DY778Row(@"推荐过滤低赞", @"仅首页推荐，按当前取得的作品点赞数判断", @"switch", @"feed.lowLikes.enabled", @"line.3.horizontal.decrease.circle"),
                DY778Row(@"最低点赞数", @"支持 1–1000000000 的整数，默认 1000", @"number", @"feed.lowLikes.minimum", @"hand.thumbsup")]),
            DY778Section(@"默认播放速度", @"仅对视频作品生效，直播和图文不调整。长按加速期间优先使用长按速度。", @[
                DY778Row(@"启用默认倍速", @"视频作品使用所选倍速", @"switch", @"playback.defaultEnabled", @"play.circle"),
                DY778Options(@"默认倍速", @"playback.defaultRate", @[@"1.25×", @"2×", @"2.5×", @"3×"], @[@1.25, @2, @2.5, @3]),
                DY778Row(@"自定义默认倍速", @"支持 1×–3×，最多两位小数", @"action", @"customDefaultPlaybackRate", @"speedometer")]),
            DY778Section(@"长按倍速", @"使用抖音原有的长按加速手势，可按习惯设置播放速度。", @[
                DY778Row(@"自定义长按倍速", @"使用抖音原有的长按加速手势", @"switch", @"playback.longPressEnabled", @"hand.point.up.left"),
                DY778Options(@"长按速度", @"playback.longPressRate", @[@"1×", @"1.25×", @"1.5×", @"2×", @"2.5×", @"3×"], @[@1, @1.25, @1.5, @2, @2.5, @3]),
                DY778Row(@"自定义速度", @"支持 1×–3×，最多两位小数，默认 2×", @"action", @"customPlaybackRate", @"speedometer")]),
            DY778Section(@"浏览与布局", @"开启全屏或选择透明底栏后，竖屏作品和普通单主播直播卡片的画面会延伸到底部。PK、多人连线、观众连麦、带边距的直播卡片和进入后的直播间沿用原布局。透明底栏也适用于图文实况、朋友日常和顶部频道切换。图片缩放、搜索预览和小窗保持原布局。", @[
                DY778Row(@"首页重按保留作品", @"再次点按底栏「首页」时保留当前作品", @"switch", @"playback.keepHomeOnRetap", @"hand.tap"),
                DY778Row(@"禁用下拉刷新推荐频道", @"关闭推荐频道的下拉刷新和提示，仍可上下滑动切换作品", @"switch", @"playback.disableRecommendPullRefresh", @"arrow.down.circle"),
                DY778Row(@"首页保持单列", @"隐藏首页双列入口，关闭点按和捏合进入双列浏览", @"switch", @"playback.disableHomeDoubleColumn", @"rectangle.portrait"),
                DY778Row(@"禁止自动进入直播", @"禁止直播卡片倒计时结束自动进房，手动进入正常", @"switch", @"playback.blockAutoLive", @"video.slash"),
                DY778Row(@"隐藏进入直播", @"隐藏直播卡片上的进房提示，倒计时由上方开关控制", @"switch", @"playback.hideLiveEntryTip", @"eye.slash"),
                DY778Row(@"不再推荐看过的视频", @"仅影响首页推荐，按当前账号在本机记录最近浏览作品", @"switch", @"feed.seen.enabled", @"eye.slash"),
                DY778Row(@"放大浏览时锁定作品", @"仅在双指放大后的浏览界面禁止上下滑切换作品；退出后恢复，默认关闭", @"switch", @"playback.pinchLock", @"lock.rectangle"),
                DY778Row(@"分区横滑", @"按手指按下位置划分上下半屏，同次滑动保持动作；最右侧频道沿用官方左滑，图文和控件优先", @"switch", @"playback.splitHorizontalSwipe", @"hand.draw"),
                DY778Options(@"上半屏左滑", @"playback.upperLeftSwipe", @[@"切换导航栏", @"进入作者主页"], @[@"tabs", @"profile"]),
                DY778Options(@"下半屏左滑", @"playback.lowerLeftSwipe", @[@"切换导航栏", @"进入作者主页"], @[@"tabs", @"profile"]),
                DY778Row(@"启用全屏播放", @"画面延伸至屏幕底部，开启立即生效，关闭恢复布局", @"switch", @"playback.homeFullscreen", @"arrow.up.left.and.arrow.down.right"),
                DY778Options(@"底栏背景", @"playback.tabBarStyle", @[@"默认", @"透明", @"磨砂"], @[@0, @1, @2]),
                DY778Row(@"隐藏底栏红点", @"隐藏底栏红点与数字角标，不清空未读、不改变通知", @"switch", @"tabLabels.hideBadges", @"bell.slash"),
                DY778Row(@"底栏文字外观", @"文字隐身仍可点击，也可逐项改名", @"nav", @"tabLabels", @"textformat")]),
            DY778Section(@"系统播放信息", @"关闭屏蔽后，按当前播放内容刷新系统信息。", @[
                DY778Row(@"屏蔽灵动岛播放信息", @"隐藏抖音写入系统的媒体信息", @"switch", @"playback.hideNowPlaying", @"waveform.slash"),
                DY778Row(@"锁屏信息同步隐藏", @"灵动岛与锁屏使用同一套系统媒体信息，开启后会同时隐藏。", @"warning", @"playback.nowPlayingScope", @"info.circle")])
        ];
    } else if ([self.page isEqualToString:@"tabLabels"]) {
        self.title=@"底栏文字外观";
        NSMutableArray *items=[NSMutableArray new];
        id stored=[DY778Preferences() objectForKey:@"tabLabels.rules"];
        NSDictionary *rules=[stored isKindOfClass:NSDictionary.class] ? stored : @{};
        for (NSDictionary *item in DY778TabBarLabelItems()) {
            NSString *itemKey=item[@"key"];
            id rule=rules[itemKey]; if (![rule isKindOfClass:NSDictionary.class]) rule=@{};
            NSString *mode=rule[@"mode"],*description=DY778Bool(@"tabLabels.hideAll") ? @"跟随整体 · 文字隐藏" : @"跟随整体 · 原文字";
            if ([mode isEqual:@"native"]) description=@"保留原文字";
            else if ([mode isEqual:@"hidden"]) description=@"隐藏文字 · 区域仍可点击";
            else if ([mode isEqual:@"custom"]) description=[@"自定义 · " stringByAppendingString:DY778TabBarLabelNormalizeTitle(rule[@"title"])];
            if (![item[@"present"] boolValue]) description=[description stringByAppendingString:@" · 此项当前未显示"];
            NSMutableDictionary *row=[DY778Row(item[@"title"],description,@"tabLabel",itemKey,@"character.cursor.ibeam") mutableCopy];
            row[@"itemKey"]=itemKey; row[@"originalTitle"]=item[@"title"]; [items addObject:row];
        }
        if (!items.count) [items addObject:DY778Row(@"暂未识别到底栏文字",@"先返回首页显示底栏，再打开本页刷新。",@"info",@"tabLabels.empty",@"info.circle")];
        self.sections=@[
            DY778Section(@"整体设置",@"默认关闭。只改变现有底栏文字的外观，保留原区域的点击、长按和跳转。按实际栏目识别，底栏排序变化后仍使用对应设置。",@[
                DY778Row(@"启用底栏文字外观",@"隐藏或改名，不改变跳转目的地",@"switch",@"tabLabels.enabled",@"textformat"),
                DY778Row(@"默认隐藏文字",@"开启后未单独设置的栏目文字透明",@"switch",@"tabLabels.hideAll",@"eye.slash")]),
            DY778Section(@"底栏角标", @"独立开关，默认关闭，无需开启文字外观。隐藏底栏消息等栏目的红点、未读数字及提示角标；只改变显示，不标为已读、不关闭系统通知。关闭后按抖音当前状态恢复。", @[
                DY778Row(@"隐藏底栏红点", @"保留底栏点击、长按和未读消息状态", @"switch", @"tabLabels.hideBadges", @"bell.slash")]),
            DY778Section(@"逐项设置",@"可跟随整体、保留原文字、单独隐藏或自定义名称。支持文字与表情，最多12个字符；长名称会缩小或省略。已被其他插件完全移除的按钮无法恢复点击；纯图标保持原样。",items),
            DY778Section(@"恢复",@"关闭总开关即可恢复文字外观，并保留已保存的自定义设置。",@[
                DY778Row(@"刷新底栏项目",@"重新读取当前底栏",@"action",@"tabLabels.refresh",@"arrow.clockwise"),
                DY778Row(@"清空逐项设置",@"各栏目重新跟随整体设置",@"action",@"tabLabels.reset",@"arrow.counterclockwise")])];
    } else if ([self.page isEqualToString:@"cache"]) {
        self.title = @"缓存管理";
        self.sections = @[
            DY778Section(@"本机缓存", @"清空应用缓存、临时文件、页面资源、投屏缓存和日志，仅保留识别到的插件配置。下拉刷新用量。", @[
                DY778Row(@"缓存用量", @"正在统计…", @"info", @"hostCacheUsage", @"internaldrive"),
                DY778Row(@"清理全部缓存", @"清空缓存目录，保留插件配置", @"action", @"cleanHostCache", @"sparkles"),
                DY778Row(@"最近清理", @"尚未清理", @"info", @"lastCacheClean", @"clock.arrow.circlepath")]),
            DY778Section(@"打开时清理", @"两个开关独立生效，每次触发都会清空上述缓存，顶部显示本次清理量。与下方容量、时间规则无关。", @[
                DY778Row(@"启动抖音时清理", @"抖音重新启动后执行一次", @"switch", @"cache.onLaunch", @"power"),
                DY778Row(@"从后台返回时清理", @"从其他应用返回抖音后执行一次", @"switch", @"cache.onReturn", @"arrow.clockwise.circle")]),
            DY778Section(@"自动整理", @"上限针对上述目录中的缓存，插件配置不计入。超限时先清理最旧文件；手动清空无需开启此项。", @[
                DY778Row(@"按规则自动清理", @"按容量与时间整理，最旧文件优先", @"switch", @"cache.enabled", @"arrow.triangle.2.circlepath"),
                DY778Row(@"可管理缓存上限", @"单位 MB，0 表示不限制", @"number", @"cache.maxMB", @"internaldrive")]),
            DY778Section(@"文件存放时间", @"时间与容量分别生效。“从不”只关闭按时间清理，容量超限仍会整理。使用抖音时新产生的缓存会计入下一次检查。", @[
                DY778Options(@"超过多久清理", @"cache.maxAgeHours", @[@"从不", @"1 天", @"1 周", @"1 个月（30 天）"], @[@0, @24, @168, @720]),
                DY778Row(@"自定义小时数", @"按文件存放时间计算，0 表示从不", @"action", @"customCacheHours", @"clock.badge.checkmark")])
        ];
    } else if ([self.page isEqualToString:@"appearance"]) {
        self.title = @"外观设置";
        self.sections = @[
            DY778Section(@"主题", @"跟随抖音时，插件页面会同步抖音的深浅色设置。独立主题仅作用于 DY778 界面。", @[
                DY778Options(@"背景主题", @"appearance", @[@"跟随抖音", @"浅色", @"深色"], @[@"system", @"light", @"dark"]),
                DY778Row(@"点缀色", @"按钮、图标与卡片的统一色彩", @"color", @"accent", @"paintpalette")])
        ];
    } else if ([self.page isEqualToString:@"liveAnalysisDisplay"]) {
        self.title = @"自定义显示数据";
        NSMutableArray *sections = [NSMutableArray new];
        NSMutableArray *groups = [NSMutableArray new];
        NSMutableDictionary *rowsByGroup = [NSMutableDictionary new];
        for (NSDictionary *item in DY778LADisplayCatalog()) {
            NSString *group = item[@"group"] ?: @"显示内容";
            if (!rowsByGroup[group]) { rowsByGroup[group] = [NSMutableArray new]; [groups addObject:group]; }
            [rowsByGroup[group] addObject:DY778Row(item[@"title"], item[@"detail"], @"switch", item[@"key"], item[@"icon"])];
        }
        for (NSString *group in groups) [sections addObject:DY778Section(group, @"默认全开，修改即时生效。关闭上级卡片时保留下级选择；身份归属、权限及覆盖范围说明始终保留。", rowsByGroup[group])];
        self.sections = sections;
    } else if ([self.page isEqualToString:@"quickSettings.preferences"]) {
        self.title = @"快捷设置小窗";
        self.sections = @[
            DY778Section(@"唤起方式", @"两种入口独立生效。与快捷切号同时开启时，长按“我”先选择入口；VoiceOver 开启时不占用三指手势。", @[
                DY778Row(@"长按底栏“我”", @"打开插件小窗，兼容快捷切换账号", @"switch", DY778QuickSettingsLongPressKey, @"hand.tap"),
                DY778Row(@"三指双击界面", @"三根手指同时双击当前窗口", @"switch", DY778QuickSettingsThreeFingerKey, @"hand.draw")]),
            DY778Section(@"小窗外观", @"拖动小窗顶部的短横条可移动位置。打开小窗后可边调边看。", @[
                DY778Range(@"小窗宽度", @"quickSettings.width", .72, 1, @"%"),
                DY778Range(@"小窗高度", @"quickSettings.height", .50, 1, @"%"),
                DY778Range(@"小窗不透明度", @"quickSettings.opacity", .35, 1, @"%"),
                DY778Row(@"恢复默认大小和位置", @"同时恢复不透明度", @"action", @"quickSettings.reset", @"arrow.uturn.backward")]),
            DY778Section(@"使用说明", @"小窗与完整设置共用同一套界面和偏好，修改即时生效。", @[
                DY778Row(@"分类与搜索", @"小窗保留功能分类、搜索、插件说明及更新日志。", @"info", @"quickSettings.guide", @"magnifyingglass")])
        ];
    } else if ([self.page isEqualToString:@"toast.preferences"]) {
        self.title = @"Toast 提示中心";
        NSMutableArray *rows = [NSMutableArray new];
        NSDictionary *icons = @{@"playback":@"speedometer",@"feed":@"line.3.horizontal.decrease.circle",@"comments":@"text.bubble",@"messages":@"tray",@"account":@"person.crop.circle",@"backup":@"externaldrive",@"settings":@"gearshape",@"fansCheckin":@"calendar.badge.checkmark",@"livePoints":@"star.circle",@"liveAnalysis":@"chart.bar",@"radar":@"person.crop.circle.badge.checkmark"};
        for (NSDictionary *category in DY778ToastCategories()) {
            NSMutableDictionary *row = [DY778Row(category[@"title"], category[@"detail"], @"switch", category[@"key"], icons[category[@"id"]] ?: @"bell") mutableCopy];
            row[@"searchTerms"] = [category[@"channels"] componentsJoinedByString:@" "];
            [rows addObject:row];
        }
        self.sections = @[
            DY778Section(@"总开关", @"关闭总开关不清除下方选择，重新开启时恢复原有提示设置。", @[
                DY778Row(@"显示 Toast 提示", @"统一控制 DY778 提示，不关闭实际功能", @"switch", DY778ToastEnabledKey, @"text.bubble")]),
            DY778Section(@"按功能显示", @"所有分类默认开启，修改即时生效。只隐藏提示及其震动／播报，不取消业务、系统通知或确认弹窗；提示内的停止按钮也会隐藏，请从原功能页停止任务。", rows)
        ];
    } else if ([self.page isEqualToString:@"changelog"]) {
        self.title = @"更新日志";
        self.sections = @[
            DY778Section(@"1.1-7 · 更新", @"相较 1.1-6", @[
                DY778Row(@"福袋助手", @"修复仅评论时对附带状态行和报名按钮的识别，等待发送成功后继续报名。", @"info", @"changes.117.lucky", @"gift"),
                DY778Row(@"红包助手", @"同账号同场直播最多自动尝试一次 1 钻参与，后续明确免费才继续。", @"info", @"changes.117.ticket", @"diamond"),
                DY778Row(@"未中奖自动关闭", @"普通和超级福袋支持“没抽中福袋”等结果。优先点“知道了”，中奖、待开奖和付款弹窗保留。各助手独立设置，默认关闭。", @"info", @"changes.117.miss", @"xmark.circle"),
                DY778Row(@"草稿与拍摄配乐", @"选曲、草稿、录制和编辑时保留原生音频及音乐时长。", @"info", @"changes.117.draft", @"music.note"),
                DY778Row(@"声音增强与共播", @"兼容声音比画面先启动的情况。可查看输出启动次数、音频回调和累计增强帧数。拍摄、编辑和草稿保留原声。", @"info", @"changes.117.audio", @"speaker.wave.2"),
                DY778Row(@"评论可见性检测", @"发布评论或回复 8 秒后检查本次查询的首屏列表，结果仅供参考。", @"info", @"changes.117.visibility", @"eye"),
                DY778Row(@"直播数据", @"恢复主播数据、人气榜、前 9 贡献榜、本地礼物榜和礼物明细，可自定义显示项目。", @"info", @"changes.117.analysis", @"chart.bar.xaxis"),
                DY778Row(@"精准 PK 进度条", @"同时开启直播数据分析和 PK 进度条，显示双方分数和差值。", @"info", @"changes.117.pk", @"chart.bar.fill"),
                DY778Row(@"撤回消息定位", @"按会话和消息编号查找原消息，居中并短暂高亮。", @"info", @"changes.117.locate", @"bubble.left"),
                DY778Row(@"iOS 14", @"调整音频框架链接，兼容早期系统的加载路径。", @"info", @"changes.117.ios", @"iphone")]),
            DY778Section(@"1.1-6 · 修复", @"相较 1.1-5", @[
                DY778Row(@"评论可见性检测（测试）", @"修复抖音 41.4.0 开启检测后发布评论可能闪退的问题。正文被隐藏时单独说明本次列表的检测结果。", @"info", @"changes.116.visibility", @"bubble.left"),
                DY778Row(@"连线主播人数", @"适配 41.4.0 双人、多人 PK 和媒体连线。人数跟随各自画面，避开 PK 条和官方礼物胶囊，同角时优先排在礼物下方。弹窗可盖住人数，切房、换位或下线后清除旧显示。", @"info", @"changes.116.seats", @"person.2.fill"),
                DY778Row(@"粉丝团自动签到", @"适配 41.4.0 的主播名单、签到日期、免费资格和已签状态，兼容新版签到结果，减少漏签和重复提交。", @"info", @"changes.116.fansCheckin", @"checkmark.circle"),
                DY778Row(@"星牌查询", @"适配 41.4.0 主页导航栏及吸顶切换，修复入口缺失或重复的问题。取消启动时的主播预热搜索，自动任务不再搜索抖音号。", @"info", @"changes.116.starQuery", @"star.circle.fill"),
                DY778Row(@"推荐页直播预览", @"修复部分 PK、多人连线和组合画面被当成单主播视频拉伸的问题，保留原生预览布局。", @"info", @"changes.116.preview", @"rectangle.on.rectangle")]),
            DY778Section(@"1.1-6 · 优化", @"", @[
                DY778Row(@"快捷设置小窗", @"二级及更深页面可从列表中部、普通按钮或只读说明上右滑。返回时画面跟手移动，短滑可回弹，点返回也有过渡。减少连续返回失灵、滚动冲突和底部遮挡。宽高、位置和不透明度可调。", @"info", @"changes.116.quick", @"rectangle.inset.filled"),
                DY778Row(@"直播间滚动", @"减少滑动列表时开播时长、悬浮入口和快捷小窗的重复布局，保留切房、转屏与定时刷新。", @"info", @"changes.116.liveLayout", @"waveform.path.ecg"),
                DY778Row(@"日常作品解析", @"日常作品改为先显示解析卡片，确认后再保存。按本机已有资料展示作者、文案、媒体和统计，发布时间可精确到秒，缺失时不推算。普通和日常作品都可点卡片外或右上角的 × 关闭。", @"info", @"changes.116.daily", @"square.and.arrow.down")]),
            DY778Section(@"1.1-6 · 新增", @"", @[
                DY778Row(@"直播自动领积分", @"开启后，进入直播间即可自动领取已解锁的积分。兼容从 0 开始编号的八档状态，逐档核对领取回执，全部领完后当天停止。", @"info", @"changes.116.points", @"star.circle"),
                DY778Row(@"福袋助手 · 额外参与条件", @"可分别允许关注主播、花 1 钻加入粉丝团，默认均关闭。支持与口令评论组合，已完成的步骤不会重复提交。修复多页面时找不到参与容器的问题，入团后重新核对资格再报名。", @"info", @"changes.116.lucky", @"gift"),
                DY778Row(@"红包助手 · 1 钻参与和提醒", @"独立开关「参与需 1 钻的红包」默认关闭。兼容分行标价和人气票红包，修正重新开启后仍提示付费跳过的问题。已参与但未确认扣费时提示需 1 钻，收到同一红包的消费回执才提示已花费 1 钻石。", @"info", @"changes.116.redEnvelope", @"diamond"),
                DY778Row(@"直播自动任务时机", @"福袋、超级福袋、红包和自动领积分可独立选择立即执行、倒计时执行或入场延时，默认立即执行。活动按各自剩余时间判断，积分以北京时间当日结束为准。", @"info", @"changes.116.timing", @"timer"),
                DY778Row(@"开播时长收纳", @"新增“收纳开播时长”开关，默认关闭。开启“合并悬浮入口”后仍保留独立胶囊，可自行收纳到直播工具。收纳后按秒更新，点按可查看时长。“悬浮入口 → 入口外观”支持自定义图标、大小、隐藏文字和透明背景。", @"info", @"changes.116.clockEntry", @"clock.fill"),
                DY778Row(@"精准 PK 进度条", @"己方在左、对方在右，差值跟随红蓝交界。支持双人 PK 和多人团战，比分使用等宽数字，减少数值变化时的跳动。胶囊大小、底色、不透明度及数字字号、颜色可调。", @"info", @"changes.116.livePK", @"chart.bar.fill"),
                DY778Row(@"本地礼物榜", @"可切换原榜、前 9 贡献榜和本地榜，支持设置默认榜。仅统计本机入场并开启记录后收到的礼物。沿用前 9 贡献榜的排名、头像和昵称样式，显示礼物种数与钻石合计。点按送礼人查看礼物、数量和对应送礼值，返回时保留列表位置。", @"info", @"changes.116.localGiftRank", @"gift.fill"),
                DY778Row(@"直播定时弹幕", @"支持单条重复、顺序循环和随机发送。顺序模式从所选条目开始，多条随机时避免连续发送同一条。可在设置和直播间编辑页选择模式。", @"info", @"changes.116.barrage", @"clock"),
                DY778Row(@"作品解析 · 互动统计", @"增加点赞、评论、收藏、分享、下载和推荐六项统计，默认全开。可在「自定义显示内容」逐项关闭。每行两项，缺失或隐藏时自动补位，保留零值和单项复制。", @"info", @"changes.116.shareStats", @"square.grid.2x2"),
                DY778Row(@"后台音频共播", @"在「视频播放 → 后台播放」开启后，正在播放的视频或非互动直播切到后台或画中画时，可尝试和其他应用同时发声。默认关闭。", @"info", @"changes.116.mix", @"speaker.wave.2"),
                DY778Row(@"AI 评论 · 模型与余额", @"中转站支持刷新、搜索和选择可用模型，也可手填模型 ID。入口显示当前模型，可查询余额和用量。思考等级默认跟随模型，支持时可选低、中、高。", @"info", @"changes.116.relay", @"cpu"),
                DY778Row(@"AI 评论 · 人设", @"提供自然随和、幽默接梗、细节观察等 12 种预设，也可编辑自定义人设。", @"info", @"changes.116.persona", @"person"),
                DY778Row(@"AI 评论 · 收起后继续分析", @"抖音保持前台时，收起键盘或评论区仍可继续分析。回到同一作品点 AI 查看结果，可复制或手动确认发布。", @"info", @"changes.116.analysis", @"text.bubble"),
                DY778Row(@"评论键盘工具栏", @"支持拖动排序、移除、加回按钮和恢复默认排列。按钮间距适应可用宽度及发送按钮变化。关闭 AI 评论后仍可调整原生按钮。", @"info", @"changes.116.toolbar", @"slider.horizontal.3")]),
            DY778Section(@"1.1-5 更新：", @"", @[
                DY778Row(@"粉丝团免费签到", @"识别当月签到数为零的日历。已签到的主播自动跳过，日历数据不完整时保留待核对。", @"info", @"changes.115.fansCalendar", @"calendar"),
                DY778Row(@"快捷小窗逐级返回", @"在视频播放等子菜单点左上角返回或向右滑动可回到上一级。短滑取消后可继续操作，回到首页后再返回即关闭小窗。", @"info", @"changes.115.quickBack", @"chevron.backward"),
                DY778Row(@"推荐频道与底栏", @"可在「视频播放」关闭下拉刷新推荐频道。底栏文字设为透明后，从冷启动第一帧应用。", @"info", @"changes.115.feedAppearance", @"arrow.down"),
                DY778Row(@"灯牌续灯", @"等待关注状态和当日任务就绪再检查续灯。默认关闭，开启后每位符合条件的主播每天自动消费 1 钻。", @"info", @"changes.115.lampRenewal", @"star"),
                DY778Row(@"自定义图标备份", @"备份与还原包含评论排序及直播悬浮入口选用的图片。", @"info", @"changes.115.iconBackup", @"square.and.arrow.down"),
                DY778Row(@"连线人数四角定位", @"支持精准或模糊人数、纯数字和四角定位。刷新间隔默认 5 秒，房内修改即时生效。", @"info", @"changes.115.seatCorners", @"person.2.fill"),
                DY778Row(@"播放模式互斥", @"修正连播完成判断，自动播放与播完自动暂停切换前弹窗确认。旧双开配置保留自动播放。", @"info", @"changes.115.playbackConflict", @"play.circle"),
                DY778Row(@"入口隐藏文字", @"直播悬浮入口可调整大小和文字，支持透明 PNG、GIF 与 APNG。", @"info", @"changes.115.entryText", @"textformat"),
                DY778Row(@"在线观众贡献榜", @"展示能确认的送礼值，缺少精确数据时保留等待提示。", @"info", @"changes.115.rank", @"list.number"),
                DY778Row(@"日常作品直存", @"分享栏解析按钮识别日常后直接保存模型中的资源，完成时显示打钩提示和震动。", @"info", @"changes.115.dailySave", @"square.and.arrow.down"),
                DY778Row(@"直播与首页", @"新增连线主播人数、首页重按保留作品和保持单列；调整直播卡片进房时的画面交接。", @"info", @"changes.115.seatAndHome", @"rectangle.on.rectangle"),
                DY778Row(@"设置界面统一", @"快捷小窗与提示中心共用 DY778 卡片和搜索，修正转场几何冲突；提示中心保持独立入口。", @"info", @"changes.115.unifiedUI", @"rectangle.inset.filled"),
                DY778Row(@"多人 PK 默认折叠", @"按主播展开贡献列表，主播标题保持置顶，可再次点击收起。", @"info", @"changes.115.pkGroups", @"list.bullet.indent"),
                DY778Row(@"主播数据卡片", @"当前主播与百强卡片保留七项指标，粉丝团人数独占一行。", @"info", @"changes.115.metrics", @"chart.bar"),
                DY778Row(@"自定义显示数据", @"在直播数据设置逐项选择显示内容，默认全开、实时生效，不关闭业务或隐藏安全说明。", @"info", @"changes.115.display", @"checklist"),
                DY778Row(@"播放比例总开关", @"可统一关闭缩放并恢复原比例，保留右侧栏、昵称和文案各自设置。", @"info", @"changes.115.scale", @"arrow.up.left.and.arrow.down.right"),
                DY778Row(@"主页视频布局", @"改善主页点开作品后的画面缩小、留白与旧视图复用问题。", @"info", @"changes.115.layout", @"play.rectangle"),
                DY778Row(@"主页与搜索返回稳定性", @"移除布局中的懒加载路由读取，增加重入和转场保护；复杂真机场景仍需复测。", @"info", @"changes.115.stability", @"checkmark.shield"),
                DY778Row(@"评论排序外观", @"改善滚动及查看大图返回时的排序图标闪烁，支持透明或动态图标。", @"info", @"changes.115.sort", @"arrow.up.arrow.down"),
                DY778Row(@"全屏播放", @"调整转场和根视图恢复时机，避免修改无关页面及错位叠加。", @"info", @"changes.115.fullscreen", @"arrow.up.left.and.arrow.down.right"),
                DY778Row(@"广告章节", @"修正虚拟首章导致的广告索引错位；无法确认章节结构时不自动跳转。", @"info", @"changes.115.ads", @"forward.end"),
                DY778Row(@"编辑与录音隔离", @"声音增强不接管编辑、录音和通话音频；不改变宿主音频会话与路由。", @"info", @"changes.115.editing", @"waveform"),
                DY778Row(@"长评论可见性", @"用「」标出对应评论；超过五个字符显示开头和省略号，再标注本次列表的结果。", @"info", @"changes.115.visibility", @"eye"),
                DY778Row(@"粉丝团签到", @"支持按主播选择、设定每日时间和一键补签，按当前账号保存签到结果。", @"info", @"changes.115.fansCheckin", @"calendar.badge.checkmark"),
                DY778Row(@"声音增强", @"仅处理已确认前台播放的独占输出；通话、中断、录音、编辑和未知后端自动旁路。", @"info", @"changes.115.audio", @"speaker.wave.2"),
                DY778Row(@"直播卡片身份入口", @"支持四种配色和透明背景；双指双击卡片空白处快速显示或隐藏外显入口。", @"info", @"changes.115.liveCard", @"paintpalette"),
                DY778Row(@"特别关注", @"修复冷启动依赖设置页的问题，完善账号就绪、前台调度与超时恢复。", @"info", @"changes.115.radar", @"bell.badge"),
                DY778Row(@"快捷设置小窗", @"长按“我”或三指双击打开；支持搜索、分类、实时设置与账号切换入口选择。", @"info", @"changes.115.quickSettings", @"slider.horizontal.3"),
                DY778Row(@"隐私上传保护", @"补齐任务启动层与日常上报路径，两项保护独立生效，不拦截点赞评论等无关请求。", @"info", @"changes.115.privacy", @"hand.raised"),
                DY778Row(@"权限内原生下载", @"优先使用当前作品已获权限的原生清晰度与镜像地址；受限作品不交给外部解析。", @"info", @"changes.115.download", @"square.and.arrow.down"),
                DY778Row(@"免费评论福袋", @"收敛已确认参与的本轮评论面板；失败和超时不重复提交，不干扰用户手动编辑。", @"info", @"changes.115.lucky", @"gift"),
                DY778Row(@"Toast 管理", @"增加总开关与分功能开关，默认全部开启；关闭提示不停止业务或破坏完成回调。", @"info", @"changes.115.toast", @"text.bubble"),
            ]),
            DY778Section(@"1.1-4 更新：", @"", @[
                DY778Row(@"分享栏与头像", @"改善分享栏解析按钮显示，支持保存作者原图及尺寸提示。", @"info", @"changes.114.share", @"sparkles"),
                DY778Row(@"游客关注限制", @"游客及身份切换期间暂停关注操作，切回账号后刷新关注和会员资料。", @"info", @"changes.114.identity", @"person.crop.circle"),
                DY778Row(@"上下半屏左滑", @"上下半屏可分别选择左滑切换频道或进入作者主页。", @"info", @"changes.114.gesture", @"hand.draw"),
                DY778Row(@"蓝字与附件共发", @"蓝字可与图片、表情包及语音一起发布，改善交替样式。", @"info", @"changes.114.comment", @"textformat"),
                DY778Row(@"贡献榜进入主页", @"点击前九贡献榜用户可打开主页，并正常返回直播。", @"info", @"changes.114.audience", @"person.crop.circle"),
                DY778Row(@"超级福袋参与与面板", @"打开面板时保留当前活动和参与结果，完善免费购物粉丝团任务的参与衔接。", @"info", @"changes.114.capture", @"waveform.path.ecg"),
                DY778Row(@"刷视频性能优化", @"减少刷视频、全屏布局和图片处理中的重复工作。", @"info", @"changes.114.performance", @"speedometer"),
                DY778Row(@"星牌查询排版", @"恢复消费等级钻石上下限、数字千位分组与多行排版。", @"info", @"changes.114.stars", @"diamond"),
                DY778Row(@"声音增强自定义", @"增加30%至300%自定义增强；高档位可能改变音色。", @"info", @"changes.114.audio", @"waveform"),
                DY778Row(@"评论可见性检测", @"发布成功 8 秒后检测，后台取消且返回时不补弹提示；结果仅供参考。", @"info", @"changes.114.visibility", @"eye"),
                DY778Row(@"解析滑条与底栏文字", @"解析弹窗滑条可连续调整，底栏文字支持隐藏和自定义。", @"info", @"changes.114.tabs", @"textformat"),
                DY778Row(@"直播粉丝团数据", @"当前主播及百强榜显示粉丝团人数，未取得数据时明确提示。", @"info", @"changes.114.club", @"star.circle"),
                DY778Row(@"福袋参与与提醒", @"改善报名衔接；已在对应直播间时，不再弹出开奖前提醒。", @"info", @"changes.114.lucky", @"gift"),
                DY778Row(@"灯牌助手", @"默认关闭；开启后为已关注且灯牌点亮的主播自动消费 1 钻续灯，确认完成后提示。", @"info", @"changes.114.lamp", @"star.circle"),
                DY778Row(@"自动播放", @"完善播放结束后的连播，避免重复切换和图集背景音乐引发误切换。", @"info", @"changes.114.autoplay", @"forward.end"),
                DY778Row(@"阻止上传浏览记录", @"可关闭作品浏览记录上传，包含视频、图文和日常。", @"info", @"changes.114.viewHistory", @"eye.slash"),
                DY778Row(@"播放界面比例", @"右侧栏、昵称、文案支持独立缩放。", @"info", @"changes.114.playbackScale", @"arrow.up.left.and.arrow.down.right"),
                DY778Row(@"低赞作品过滤", @"按自定义点赞门槛过滤后续推荐作品。", @"info", @"changes.114.lowLikes", @"line.3.horizontal.decrease.circle"),
                DY778Row(@"分享防误建群", @"多选私信分享时隐藏建群发送，保留分别发送。", @"info", @"changes.114.quietShare", @"square.and.arrow.up"),
                DY778Row(@"新群自动免打扰", @"可为启用后新加入的群设置免打扰，手动设置优先。", @"info", @"changes.114.newGroup", @"bell.slash"),
                DY778Row(@"底栏红点", @"可独立隐藏底栏红点和未读角标。", @"info", @"changes.114.badges", @"circle"),
                DY778Row(@"直播自动点赞提速", @"默认间隔0.3秒，每20次休息1秒；保留已设置的节奏。", @"info", @"changes.114.like", @"hand.thumbsup")]),
            DY778Section(@"1.1-3 更新：", @"", @[
                DY778Row(@"直播卡片与全屏", @"人数、时长和身份入口分别拖动、固定并记住位置；调整昵称与标题的间距，改善全屏首帧、底栏衔接及图文实况显示。", @"info", @"changes.113.livecard", @"play.rectangle"),
                DY778Row(@"悬浮入口", @"各入口可独立调整闲置不透明度；贴边后在切房、查看主页或返回前台时保持位置，点按或拖动后展开。", @"info", @"changes.113.dock", @"rectangle.leadinghalf.inset.filled"),
                DY778Row(@"消费等级与样式预览", @"主页取得消费等级后稳定显示，查询页复用已有资料；等级胶囊支持全屏预览、保存，以及左上角和右划返回。", @"info", @"changes.113.level", @"diamond"),
                DY778Row(@"特别关注", @"支持抖音号、用户 UID 和主页分享链接查询，核对头像昵称后添加；不同账号分别保存关注对象与记录。", @"info", @"changes.113.radar", @"person.crop.circle.badge.checkmark"),
                DY778Row(@"直播数据弹窗", @"调整深浅色、预览背景和遮罩，大小、圆角、不透明度及拖动设置更协调。", @"info", @"changes.113.analysis", @"slider.horizontal.3"),
                DY778Row(@"直播身份切换", @"切回账号后刷新左上角的主播关注关系、灯牌和会员信息；完善游客请求与点赞限制，防止旧身份资料覆盖当前显示。", @"info", @"changes.113.identity", @"arrow.triangle.2.circlepath"),
                DY778Row(@"红包参与", @"处理等待结束后未及时收起的情况，避免影响后续红包；切房或退出时及时结束当前任务。", @"info", @"changes.113.redEnvelope", @"dy778.redEnvelope"),
                DY778Row(@"聊天时间标签", @"仅为真实消息显示时间，排除系统提示与商家评价；长文本、视频回复和分享卡片在空间不足时单独预留一行。", @"info", @"changes.113.messageTime", @"text.bubble"),
                DY778Row(@"分享按钮管理", @"作品解析 → 配置分享栏按钮：按名称显示或隐藏分享按钮，支持合拍、举报与自定义名称。长按拖动排序，开启“显示解析按钮”后可一并排列“解析作品”，立即生效。", @"info", @"changes.113.shareMenu", @"text.alignleft"),
                DY778Row(@"作品解析与下载", @"作品解析 → 显示解析按钮：展示作者头像昵称、作品文案、发布时间、IP 属地、原画和背景音乐。三种弹窗样式支持深浅色与尺寸自适应，点按胶囊复制链接，点击按钮下载。视频、图片和实况支持单项或批量保存到相册；音乐以 .mp3 命名并打开系统保存界面。开始下载后自动收起弹窗，可继续浏览视频；下载显示进度，保存成功后打钩并轻震动。", @"info", @"changes.113.shareParser", @"sparkles"),
                DY778Row(@"主播库与查询记录", @"直播 → 星牌查询 → 主播库：支持搜索、启停和批量添加抖音号、用户 UID 或主页链接。查询可停止后继续，关闭查询页后仍可运行；结果按账号保存并记录北京时间，重新打开可查看历史。抖音进入后台后暂停，回到前台自动续查，手动停止的任务需手动继续。", @"info", @"changes.113.fans", @"person.crop.rectangle.stack"),
                DY778Row(@"观众列表选项", @"直播 → 直播数据 → 观众列表默认榜单：可选贡献榜优先或原榜优先，下次打开时生效；前九贡献榜的可识别用户支持点按进入主页。", @"info", @"changes.113.audience", @"person.3.fill"),
                DY778Row(@"预设蓝字", @"视频与互动 → 评论设置 → 发布样式：选择“预设蓝字”后无需输入符号，支持六种标识与八种排列，可预览后发布评论或回复。", @"info", @"changes.113.commentPreset", @"textformat"),
                DY778Row(@"分区横滑", @"视频与互动 → 视频播放 → 分区横滑：上半屏左右滑切换频道，下半屏左滑进入作者主页；最右侧频道、图文翻页和控件保留原有操作。", @"info", @"changes.113.splitSwipe", @"hand.draw"),
                DY778Row(@"独立底栏背景", @"视频与互动 → 视频播放 → 底栏背景：可选默认、透明或磨砂，适配视频、图文实况和朋友日常，切换页面时匹配对应布局。", @"info", @"changes.113.tabBar", @"rectangle.bottomthird.inset.filled"),
                DY778Row(@"声音增强", @"视频与互动 → 视频播放 → 声音增强：支持 +50% 至 +300% 的声音增益，切换档位或关闭即时生效，保留静音。", @"info", @"changes.113.audio", @"speaker.wave.3"),
                DY778Row(@"文案标签点击控制", @"视频与互动 → 视频播放 → 文案标签：可禁止标签跳转搜索，保留标签文字、@用户及文案展开。", @"info", @"changes.113.caption", @"text.badge.minus"),
                DY778Row(@"放大浏览锁定", @"视频与互动 → 视频播放 → 放大浏览时锁定作品：双指放大后禁止上下滑切换作品，仍可缩放和拖动画面，退出放大后恢复。", @"info", @"changes.113.pinch", @"lock.rectangle"),
                DY778Row(@"广告章节跳过", @"视频与互动 → 视频播放 → 自动跳过广告章节：跳过视频中已标记的广告片段，保持播放并同步弹幕，完成后显示数量与成功反馈。", @"info", @"changes.113.chapters", @"forward.end"),
                DY778Row(@"主页默认标签", @"视频与互动 → 主页与隐私 → 进入主页默认进入作品页：打开主页时优先显示作品，仍可手动切换其他标签。", @"info", @"changes.113.profile", @"square.grid.2x2"),
                DY778Row(@"访客记录控制", @"视频与互动 → 主页与隐私 → 禁止上传访客记录：阻止本机新发起的主页访问记录上传，不删除已有记录。", @"info", @"changes.113.privacy", @"eye.slash"),
                DY778Row(@"快捷切换账号", @"长按底栏“我”打开账号列表，改善列表尺寸与切换动画。", @"info", @"changes.113.account", @"person.crop.circle")]),
            DY778Section(@"1.1-2 更新：", @"", @[
                DY778Row(@"评论排序", @"评论可按点赞、回复、时间或图片实况排序，入口跟随评论面板显示。", @"info", @"changes.112.sort", @"line.3.horizontal.decrease"),
                DY778Row(@"延长视频拍摄", @"普通视频支持延长拍摄，关闭或切换模式后恢复原有限制。", @"info", @"changes.112.record", @"video.badge.plus"),
                DY778Row(@"自动播放", @"推荐、搜索打开的作品和个人主页作品可分别连播；直播卡片停留时间可设为 3–15 秒。总开关及三个页面范围均默认关闭。", @"info", @"changes.112.autoplay", @"forward.end"),
                DY778Row(@"看过作品筛选", @"可在首页后续推荐中过滤本机已记录的作品，记录按账号分开保存，并支持清空。", @"info", @"changes.112.seen", @"eye.slash"),
                DY778Row(@"主页消费等级", @"主页可显示消费等级，支持样式调整，改善刷新与对齐。", @"info", @"changes.112.fans", @"diamond"),
                DY778Row(@"直播卡片身份入口", @"游客与账号选择入口独立开关，默认关闭。从卡片进入使用卡片选择；普通进入与上下滑换房使用默认身份规则。", @"info", @"changes.112.identityEntry", @"person.crop.circle.badge.checkmark"),
                DY778Row(@"本场新增粉丝", @"当前主播和人气榜百强主播均可显示接口返回的本场新增关注，缺失或请求失败时明确提示，不以零代替未知。", @"info", @"changes.112.followers", @"person.badge.plus"),
                DY778Row(@"评论蓝字样式", @"支持六种蓝字样式、自定义符号和混合预览，改善短文字与回复的显示稳定性。", @"info", @"changes.112.blue", @"paintpalette"),
                DY778Row(@"DYstorage 共存", @"同时注入 DYstorage 时将设置入口交由其收纳，兼容入口添加顺序并避免重复；未注入或接口不可用时保留原有入口。", @"info", @"changes.112.storage", @"square.stack"),
                DY778Row(@"启动模块与全屏", @"沿用前台分批安装，合并重复布局；全屏适配结果按应用版本缓存在本机，后台分片安装，减少重复查找与刷新。", @"info", @"changes.112.startup", @"bolt"),
                DY778Row(@"全屏画面与底栏", @"优化作品首帧、个人主页作品、直播预览及底部控件衔接，处理画面错位和底部黑线；搜索预览与小窗保持对应布局。", @"info", @"changes.112.fullscreen", @"arrow.up.left.and.arrow.down.right"),
                DY778Row(@"推荐历史存取", @"看过记录在后台读取和合并保存，推荐回调使用内存快照；未准备好或整页均被过滤时保留原页，避免反复补页。", @"info", @"changes.112.seenStorage", @"internaldrive"),
                DY778Row(@"直播卡片与入口", @"调整人数、时长胶囊的默认位置、横竖屏布局与点击区域，完善身份胶囊、入口避让和位置保持。", @"info", @"changes.112.livecard", @"clock"),
                DY778Row(@"红包与福袋反馈", @"按当前房间和账号核对任务结果，红包确认进入等待或结果状态后再计入已抢数量；多个助手的提示依次显示。", @"info", @"changes.112.helpers", @"gift"),
                DY778Row(@"超级福袋任务", @"完善观看等待、同房多活动及明确免费入团任务，核对本场原生按钮与参与回执；参与条件和可能附带关注以红字提醒。", @"info", @"changes.112.superLucky", @"gift.circle"),
                DY778Row(@"提醒与弹窗", @"特别关注提醒延后到界面稳定时显示；调整操作确认的紧凑布局、深浅色和大字号显示，内容变化时取消过期操作。", @"info", @"changes.112.notice", @"bell.badge"),
                DY778Row(@"设置说明与默认值", @"新增功能默认关闭，已保存的选择继续保留。测试功能说明更清晰，排序范围、拍摄限制和数据缺失等重点使用红字。", @"info", @"changes.112.settings", @"slider.horizontal.3"),
                DY778Row(@"直播身份保持", @"修复切后台、下拉状态栏、查看主页、回复私信和小窗造成身份变化；当前房间沿用进入时身份，手动切换或真正换房后再确定身份。", @"info", @"changes.112.identity", @"person.crop.circle"),
                DY778Row(@"身份与助手联动", @"修复开启隐身进入后账号房间也停用助手的问题；账号身份继续执行已开启的红包、福袋、超级福袋和定时弹幕，游客及切换中暂停，开关保留。", @"info", @"changes.112.automation", @"checkmark.circle"),
                DY778Row(@"直播数据面板", @"修复榜单请求未启动、刷新无响应和关闭按钮无效的路径；人气榜百强与主播详情独立展示，关闭时取消过期任务。", @"info", @"changes.112.panel", @"chart.bar.xaxis")]),
            DY778Section(@"1.1-1 更新：", @"", @[
                DY778Row(@"自动点赞隔离", @"阻止插件自动任务互相触发，手动点赞保留原行为。", @"info", @"changes.9.like", @"hand.thumbsup"),
                DY778Row(@"视频播放增强", @"禁止倒计时自动进房，全屏覆盖正常刷作品，并可隐藏系统播放信息。", @"info", @"changes.9.playback", @"play.rectangle"),
                DY778Row(@"直播数据窗口", @"缩小直播数据面板，并压缩内部文字与胶囊。", @"info", @"changes.9.analysis", @"chart.bar.xaxis"),
                DY778Row(@"设置分类整理", @"首页入口按名称字数排列，直播定时弹幕移至直播分组末尾。", @"info", @"changes.9.settings", @"slider.horizontal.3"),
                DY778Row(@"评论蓝字样式", @"可自定义符号并预览标记区间，未取得有效话题编号时保留原文。", @"info", @"changes.9.comments", @"paintpalette"),
                DY778Row(@"直播悬浮收纳", @"支持合并入口、左右贴边与停靠透明度，直播时长可单独设置样式。", @"info", @"changes.9.dock", @"square.stack"),
                DY778Row(@"聊天时间标签", @"系统通知和商家评分卡使用原有布局。", @"info", @"changes.9.time", @"clock")]),
            DY778Section(@"1.0-8 更新：", @"", @[
                DY778Row(@"直播数据分析", @"百强人气标明精度。点 PK 查看双方贡献，点观众查看已记录礼物。", @"info", @"changes.8.analysis", @"chart.bar.xaxis"),
                DY778Row(@"聊天时间标签", @"收到的消息在气泡右侧显示时间，自己发送的在左侧。回复视频时跟随回复文字。", @"info", @"changes.8.time", @"clock"),
                DY778Row(@"完整备份与还原", @"支持系统文件导出 ZIP、账号归属保留、特别关心及消息记录还原、二次确认清空。非互关次数不受影响。", @"info", @"changes.8.backup", @"externaldrive")]),
            DY778Section(@"1.0-7 更新：", @"", @[
                DY778Row(@"搜索与开奖提醒", @"新增首页功能搜索及开奖前15秒提醒，支持直接调整设置、查看主播和返回直播间。", @"info", @"changes.7.searchReminder", @"magnifyingglass"),
                DY778Row(@"星牌与附带关注", @"改善灯牌数据复核，补充助手任务后异步关注的拦截。", @"info", @"changes.7.fansFollow", @"star.circle"),
                DY778Row(@"收藏与关注清理", @"新增分类多选、未分类清理、关注筛选与排除，改善中断恢复和处理节奏。", @"info", @"changes.7.cleanup", @"rectangle.stack.badge.minus"),
                DY778Row(@"直播助手", @"修复福袋多条件参与，完善点赞与连击特效屏蔽。", @"info", @"changes.7.live", @"gift")]),
            DY778Section(@"1.0-6 更新：", @"", @[
                DY778Row(@"超级福袋与红包助手", @"新增自动参与与悬浮状态；完善观看任务、多活动及团购福袋识别。", @"info", @"changes.6.helpers", @"gift"),
                DY778Row(@"直播体验", @"完善 41.0 点赞适配，修复点赞特效屏蔽，优化状态提示与胶囊衔接。", @"info", @"changes.6.live", @"hand.thumbsup"),
                DY778Row(@"使用须知与说明", @"新增首次进入设置时的阅读确认，补充使用提醒与版本更新日志。", @"info", @"changes.6.notice", @"doc.text")]),
            DY778Section(@"1.0-5 更新：", @"", @[
                DY778Row(@"直播卡片与常用工具", @"完善卡片样式预览、拖动定位、游客观看及定时弹幕设置。", @"info", @"changes.5.tools", @"rectangle.on.rectangle"),
                DY778Row(@"兼容性与提示", @"优化福袋提醒，完善 41.0 列表清理与播放暂停适配。", @"info", @"changes.5.compatibility", @"checkmark.circle")]),
            DY778Section(@"1.0-4 更新：", @"", @[
                DY778Row(@"直播工具", @"新增游客直播与定时弹幕常用设置，优化直播卡片定位和操作反馈。", @"info", @"changes.4", @"play.rectangle")]),
            DY778Section(@"1.0-3 更新：", @"", @[
                DY778Row(@"主页与互动增强", @"新增主页数字自定义、特别关注、星牌查询与互动二次确认，完善列表清理和聊天火花设置。", @"info", @"changes.3", @"person.crop.circle")]),
            DY778Section(@"1.0-2 更新：", @"", @[
                DY778Row(@"直播自动点赞", @"新增双击启动、次数及节奏设置，支持进度显示与中途停止。", @"info", @"changes.2", @"hand.thumbsup")]),
            DY778Section(@"1.0-1 更新：", @"", @[
                DY778Row(@"基础功能", @"提供消息防撤回、编辑历史、时间标签、普通福袋助手及播放和缓存设置。", @"info", @"changes.1", @"sparkles")])
        ];

    } else {
        self.title = @"关于插件";
        self.sections = @[
            DY778Section(@"版本信息", @"", @[
                DY778Row(@"插件名称", @"DY778", @"info", @"pluginName", @"app.badge"),
                DY778Row(@"版本号", DY778Version, @"info", @"pluginVersion", @"number.circle"),
                DY778Row(@"构建时间", DY778BuildTimeLabel(), @"info", @"buildTime", @"clock")]),
            DY778Section(@"项目与频道", @"", @[
                DY778Row(@"开源项目", @"https://github.com/jijiang2333/DY778", @"link", @"https://github.com/jijiang2333/DY778", @"chevron.left.forwardslash.chevron.right"),
                DY778Row(@"TG 频道", @"https://t.me/JiJiang_778", @"link", @"https://t.me/JiJiang_778", @"paperplane")]),
            DY778Section(@"使用指南", @"仅在抖音 39.9.0 版本测试使用，其他版本的兼容性可能不同。", @[
                DY778Row(@"使用须知", @"个人学习使用、免费获取与版本说明", @"action", @"usageNotice", @"doc.text"),
                DY778Row(@"更新日志", @"查看各版本的主要变化", @"nav", @"changelog", @"clock.arrow.circlepath"),
                DY778Row(@"使用说明", @"消息留存、编辑历史与常用设置", @"action", @"help", @"book.closed")]),
            DY778Section(@"偏好管理", @"重置仅恢复 DY778 设置，不删除已保存的消息。", @[
                DY778Row(@"恢复默认设置", @"保留消息记录，关闭福袋自动参与", @"danger", @"reset", @"arrow.counterclockwise")])
        ];
    }
    if ([@[@"toast.preferences", @"liveAnalysisDisplay"] containsObject:self.page] && self.featureQuery.length) [self filterLocalSections];
    if ([self.page isEqual:@"home"] && self.featureQuery.length) [self applyFeatureSearch];
}

- (void)filterLocalSections {
    NSMutableArray *filtered = [NSMutableArray new];
    for (NSDictionary *section in self.sections) {
        NSMutableArray *rows = [NSMutableArray new];
        for (NSDictionary *row in section[@"rows"]) {
            NSMutableDictionary *search = [row mutableCopy];
            search[@"subtitle"] = [NSString stringWithFormat:@"%@ %@ %@",row[@"subtitle"] ?: @"",row[@"searchTerms"] ?: @"",row[@"key"] ?: @""];
            if ([row[@"key"] isEqual:DY778ToastEnabledKey] || DY778SettingsSearchScore(self.featureQuery, search)>0) [rows addObject:row];
        }
        if (rows.count) [filtered addObject:DY778Section(section[@"title"],section[@"footer"],rows)];
    }
    self.sections=filtered;
}

- (NSArray *)externalFeatureRows {
    NSMutableArray *rows=[NSMutableArray new];
    [rows addObject:@{@"name":@"直播数据分析 · ttwid · PK",@"path":@"直播",@"title":@"直播数据分析",@"kind":@"action",@"key":@"liveAnalysis"}];
    [rows addObject:@{@"name":@"粉丝团自动签到",@"path":@"直播",@"title":@"粉丝团自动签到",@"subtitle":@"主播多选 每日时间 免费签到 静默 跨日 前台",@"kind":@"nav",@"key":@"fansCheckin"}];
    [rows addObject:@{@"name":@"直播自动领积分",@"path":@"直播",@"title":@"直播自动领积分",@"subtitle":@"静默领取 跨日 前台 完成提示",@"kind":@"nav",@"key":@"livePoints"}];
    [rows addObject:@{@"name":@"PK进度条",@"path":@"直播",@"title":@"PK进度条",@"subtitle":@"双方真实值 精确分 比分 差值 胶囊",@"kind":@"nav",@"key":@"livePK"}];
    [rows addObject:@{@"name":@"连线主播人数",@"path":@"直播",@"title":@"连线主播人数",@"subtitle":@"PK 多人连线 在线人数 胶囊",@"kind":@"nav",@"key":@"seatAudience"}];
    NSArray *specs=@[
        @[@"列表清理",@"listClear",@"启用列表清理",@0,@0],@[@"列表清理",@"listClear",@"当前清理任务",@0,@1],
        @[@"列表清理",@"listClear",@"清理推荐",@1,@0],@[@"列表清理",@"listClear",@"清理收藏作品与未分类收藏",@1,@1],
        @[@"列表清理",@"listClear",@"清理喜欢",@1,@2],@[@"列表清理",@"listClear",@"清理关注用户 · 排除互关与特别关注",@2,@0],
        @[@"特别关注",@"radar",@"启用特别关注",@0,@0],@[@"特别关注",@"radar",@"动态提醒",@0,@1],@[@"特别关注",@"radar",@"刷新间隔",@0,@2],
        @[@"特别关注",@"radar",@"添加关注对象 · 抖音号 · 用户 UID · 主页分享链接",@1,@0],@[@"特别关注",@"radar",@"查看动态档案",@3,@0],
        @[@"特别关注",@"radar",@"自动清理记录天数",@3,@1],@[@"特别关注",@"radar",@"记录上限",@3,@2],
        @[@"特别关注",@"radar",@"清空动态档案",@3,@3],@[@"特别关注",@"radar",@"检查到期对象",@3,@4],
        @[@"聊天火花",@"spark",@"启用火花自定义",@0,@0],@[@"聊天火花",@"spark",@"恢复当前账号全部火花",@1,@0],
        @[@"数字自定义",@"displayStats",@"启用数字自定义",@0,@0],
        @[@"数字自定义",@"displayStats",@"主页获赞数",@1,@0],@[@"数字自定义",@"displayStats",@"主页互关数",@1,@1],
        @[@"数字自定义",@"displayStats",@"主页关注数",@1,@2],@[@"数字自定义",@"displayStats",@"主页粉丝数",@1,@3],
        @[@"数字自定义",@"displayStats",@"按作品单独设置数字",@2,@0],@[@"数字自定义",@"displayStats",@"通用点赞数",@2,@1],
        @[@"数字自定义",@"displayStats",@"通用评论数",@2,@2],@[@"数字自定义",@"displayStats",@"通用收藏数",@2,@3],
        @[@"数字自定义",@"displayStats",@"通用分享数",@2,@4],@[@"数字自定义",@"displayStats",@"通用播放数",@2,@5],
        @[@"数字自定义",@"displayStats",@"恢复当前账号原状",@3,@0]];
    for (NSArray *v in specs) [rows addObject:@{@"name":v[2],@"path":v[0],@"title":[NSString stringWithFormat:@"%@ › %@",v[0],v[2]],@"kind":@"searchExternal",@"key":v[1],@"section":v[3],@"row":v[4]}];

    for (NSArray *spec in @[@[@"快捷设置小窗",@"quickSettings.preferences",@"长按我 三指双击 实时设置"],@[@"Toast 提示中心",@"toast.preferences",@"提示总开关 分类 3x 快进"]])
        [rows addObject:@{@"name":spec[0],@"title":spec[0],@"subtitle":spec[2],@"path":@"工具与外观",@"kind":@"nav",@"key":spec[1]}];
    return rows;
}
- (void)applyFeatureSearch {
    if (!self.featureIndex) {
        NSMutableArray *index=[NSMutableArray new]; NSMutableSet *seen=[NSMutableSet new];
        for (NSString *page in @[@"recall",@"edit",@"time",@"fans",@"shareParser",@"experimental",@"liveInfo",@"seatAudience",@"liveAnalysis",@"livePK",@"liveIdentity",@"liveEntries",@"liveTools",@"lamp",@"redEnvelope",@"superLucky",@"comments",@"aiComment",@"recording",@"profilePrivacy",@"accountSwitch",@"confirm",@"lucky",@"liveLike",@"playback",@"playbackScale",@"purify",@"mediaSave",@"tabLabels",@"newGroupMute",@"commentVisibility",@"autoPlay",@"cache",@"appearance",@"quickSettings.preferences",@"toast.preferences",@"liveAnalysisDisplay",@"livePoints"]) {
            DY778SettingsViewController *source=[[DY778SettingsViewController alloc] initWithPage:page]; source.indexing=YES; [source buildSections];
            for (NSDictionary *section in source.sections) for (NSDictionary *row in section[@"rows"]) {
                if ([@[@"info",@"warning",@"link"] containsObject:row[@"kind"]] || ([row[@"kind"] isEqual:@"nav"] && ![@[@"liveEntries.appearance",@"aiComment.models",@"aiComment.toolbar"] containsObject:row[@"key"]]) || [seen containsObject:row[@"key"]]) continue;
                [seen addObject:row[@"key"]]; NSMutableDictionary *r=[row mutableCopy]; r[@"name"]=row[@"title"]; r[@"path"]=source.title ?: page;
                r[@"title"]=[NSString stringWithFormat:@"%@ › %@",r[@"path"],r[@"name"]]; [index addObject:r];
            }
        }
        [index addObjectsFromArray:[self externalFeatureRows]]; self.featureIndex=index;
    }
    NSMutableArray *matches=[NSMutableArray new];
    for (NSDictionary *row in self.featureIndex) {
        NSInteger score=DY778SettingsSearchScore(self.featureQuery,row); if (!score) continue;
        NSMutableDictionary *copy=[row mutableCopy]; copy[@"score"]=@(score); [matches addObject:copy];
    }
    [matches sortUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){ NSComparisonResult order=[b[@"score"] compare:a[@"score"]]; return order==NSOrderedSame ? [a[@"title"] localizedStandardCompare:b[@"title"]] : order; }];
    self.sections=@[DY778Section([NSString stringWithFormat:@"找到 %lu 项功能",(unsigned long)matches.count],matches.count ? @"开关与滑块直接生效；点按数值可修改。需要确认的操作仍保留原确认步骤。" : @"试试更短的关键词，例如：撤回、收藏、火花。",matches)];
}
- (void)searchBar:(UISearchBar *)bar textDidChange:(NSString *)text {
    NSString *query=[text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    self.featureQuery=query.length>128 ? [query substringToIndex:128] : query;
    if (!self.featureQuery.length) { [self.searchControllers removeAllObjects]; self.featureIndex=nil; }
    [self refresh];
}
- (void)searchBarTextDidBeginEditing:(UISearchBar *)bar { [bar setShowsCancelButton:YES animated:YES]; }
- (void)searchBarSearchButtonClicked:(UISearchBar *)bar { [bar resignFirstResponder]; }
- (void)searchBarCancelButtonClicked:(UISearchBar *)bar {
    bar.text=@""; self.featureQuery=nil; [self.searchControllers removeAllObjects]; [bar resignFirstResponder]; [bar setShowsCancelButton:NO animated:YES]; [self refresh];
}
- (void)viewDidDisappear:(BOOL)animated { [super viewDidDisappear:animated]; [self.searchControllers removeAllObjects]; if (self.featureQuery.length) self.needsRefresh=YES; }
- (UITableViewController *)searchSource:(NSDictionary *)row {
    if (!self.searchControllers) self.searchControllers=[NSMutableDictionary new]; NSString *page=row[@"key"];
    if ([page isEqual:@"radar"]) [DY778RadarMonitor.shared synchronizeAccount];
    UITableViewController *source=self.searchControllers[page]; if (source) return source;
    UIViewController *created=[page isEqual:@"radar"] ? [DY778RadarSettingsController new] :
        [page isEqual:@"listClear"] ? DY778ListClearSettingsController() : [page isEqual:@"displayStats"] ? DY778DisplayStatsController() : DY778SparkSettingsController();
    if (![created isKindOfClass:UITableViewController.class]) return nil;
    source=(UITableViewController *)created; [source loadViewIfNeeded]; self.searchControllers[page]=source; return source;
}
- (NSIndexPath *)searchPath:(NSDictionary *)row source:(UITableViewController *)source {
    if (!source) return nil;
    NSIndexPath *p=[NSIndexPath indexPathForRow:[row[@"row"] integerValue] inSection:[row[@"section"] integerValue]];
    return p.section<[source numberOfSectionsInTableView:source.tableView] && p.row<[source tableView:source.tableView numberOfRowsInSection:p.section] ? p : nil;
}
- (UITableViewCell *)searchExternalCell:(NSDictionary *)row {
    UITableViewController *source=[self searchSource:row]; NSIndexPath *p=[self searchPath:row source:source];
    UITableViewCell *cell=p ? [source tableView:source.tableView cellForRowAtIndexPath:p] : [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil];
    if ([cell.contentConfiguration isKindOfClass:UIListContentConfiguration.class]) {
        UIListContentConfiguration *content=[(UIListContentConfiguration *)cell.contentConfiguration copy];
        content.text=row[@"title"]; content.textProperties.numberOfLines=0; content.textProperties.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
        content.secondaryTextProperties.numberOfLines=0; cell.contentConfiguration=content;
    } else {
        cell.textLabel.text=row[@"title"]; cell.textLabel.numberOfLines=0; cell.textLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody]; cell.textLabel.adjustsFontForContentSizeCategory=YES;
        cell.detailTextLabel.numberOfLines=0;
    }
    cell.backgroundColor=DY778CardBackground();
    if (!p) { cell.detailTextLabel.text=@"进入功能页查看当前设置"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
    if ([cell.accessoryView isKindOfClass:UISwitch.class]) {
        UISwitch *toggle=(UISwitch *)cell.accessoryView; toggle.enabled=toggle.enabled && DY778CurrentAccountID().length>0;
    }
    return cell;
}
- (void)openSearchExternal:(NSDictionary *)row {
    UITableViewController *source=[self searchSource:row]; if (!source) return;
    DY778PresentController(self,source);
    void (^select)(void)=^{
        if (!source.viewIfLoaded.window || source.presentedViewController || (source.navigationController && source.navigationController.topViewController!=source)) return;
        NSIndexPath *p=[self searchPath:row source:source]; if (!p) return;
        [source.tableView scrollToRowAtIndexPath:p atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
        UITableViewCell *cell=[source tableView:source.tableView cellForRowAtIndexPath:p];
        if (![cell.accessoryView isKindOfClass:UISwitch.class] && [source respondsToSelector:@selector(tableView:didSelectRowAtIndexPath:)]) [source tableView:source.tableView didSelectRowAtIndexPath:p];
    };
    id<UIViewControllerTransitionCoordinator> transition=source.transitionCoordinator ?: source.navigationController.transitionCoordinator;
    if (transition) [transition animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context){ if (!context.isCancelled) select(); }];
    else dispatch_async(dispatch_get_main_queue(),select);
}

- (void)buildHeader {
    BOOL showsPreview = [@[@"time", @"recall", @"edit"] containsObject:self.page];
    BOOL about = [self.page isEqual:@"about"];
    BOOL searchable = [@[@"home", @"toast.preferences", @"liveAnalysisDisplay", @"fansCheckin", @"aiComment.models"] containsObject:self.page];
    UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, showsPreview ? 160 : searchable ? 64 : .01)];
    container.backgroundColor = DY778Background(); container.opaque = YES; container.clipsToBounds = YES;
    self.tableView.tableHeaderView = container;
    if (searchable) {
        self.featureSearch=[UISearchBar new]; self.featureSearch.searchBarStyle=UISearchBarStyleMinimal;
        self.featureSearch.placeholder=[self.page isEqual:@"fansCheckin"] ? @"搜索主播昵称或 UID" : [self.page isEqual:@"home"] ? @"搜索功能，例如：撤回、福袋、点赞" : [self.page isEqual:@"liveAnalysisDisplay"] ? @"搜索显示项目，例如：会员、贡献" : @"搜索提示分类，例如：倍速、评论"; self.featureSearch.accessibilityLabel=[self.page isEqual:@"fansCheckin"] ? @"搜索主播昵称或 UID" : @"搜索DY778具体功能";
        self.featureSearch.delegate=self; self.featureSearch.text=self.featureQuery;
        if ([self.page isEqual:@"aiComment.models"]) {
            self.featureSearch.placeholder=@"搜索模型 ID";
            self.featureSearch.accessibilityLabel=@"搜索模型 ID";
            self.featureSearch.autocorrectionType=UITextAutocorrectionTypeNo;
        }
        self.featureSearch.autocapitalizationType=UITextAutocapitalizationTypeNone;
        self.featureSearch.translatesAutoresizingMaskIntoConstraints=NO;
        [container addSubview:self.featureSearch];
        UILayoutGuide *safe=container.safeAreaLayoutGuide;
        [NSLayoutConstraint activateConstraints:@[
            [self.featureSearch.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:8],
            [self.featureSearch.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-8],
            [self.featureSearch.topAnchor constraintEqualToAnchor:container.topAnchor constant:6],
            [self.featureSearch.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:-6]
        ]];
        [self sizeHeader]; return;
    }
    if (!showsPreview && !about) return;
    self.headerStack = [UIStackView new]; self.headerStack.axis = UILayoutConstraintAxisVertical;
    self.headerStack.translatesAutoresizingMaskIntoConstraints = NO; [container addSubview:self.headerStack];
    [NSLayoutConstraint activateConstraints:@[
        [self.headerStack.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:20],
        [self.headerStack.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-20],
        [self.headerStack.topAnchor constraintEqualToAnchor:container.topAnchor constant:about ? 24 : 8],
        [self.headerStack.bottomAnchor constraintEqualToAnchor:container.bottomAnchor constant:about ? -24 : -8]
    ]];
    if (about) {
        self.headerStack.alignment = UIStackViewAlignmentCenter;
        self.aboutAvatar = [UIImageView new];
        self.aboutAvatar.contentMode = UIViewContentModeScaleAspectFill;
        self.aboutAvatar.layer.cornerRadius = 44; self.aboutAvatar.clipsToBounds = YES;
        self.aboutAvatar.isAccessibilityElement = YES; self.aboutAvatar.accessibilityLabel = @"当前账号头像";
        [NSLayoutConstraint activateConstraints:@[[self.aboutAvatar.widthAnchor constraintEqualToConstant:88], [self.aboutAvatar.heightAnchor constraintEqualToConstant:88]]];
        [self.headerStack addArrangedSubview:self.aboutAvatar];
        DY778LoadCurrentAccountAvatar(self.aboutAvatar);
        [self sizeHeader]; return;
    }
    [self updatePreview];
}
- (void)updatePreview {
    self.measuredHeaderWidth=0;
    self.tableView.tableHeaderView.backgroundColor = DY778Background();
    if (!self.headerStack) return;
    if ([self.page isEqual:@"about"]) { DY778LoadCurrentAccountAvatar(self.aboutAvatar); [self sizeHeader]; return; }
    if (!self.preview) {
        self.preview = [self.page isEqualToString:@"edit"] ? DY778CreateEditPreview() : DY778CreateTimePreview();
        if (self.preview) {
            self.preview.clipsToBounds = YES; [self.headerStack addArrangedSubview:self.preview];
            [self.preview.heightAnchor constraintGreaterThanOrEqualToConstant:150].active = YES;
        }
    }
    [self.preview setNeedsLayout]; [self sizeHeader];
}
- (void)sizeHeader {
    UIView *header = self.tableView.tableHeaderView; if (self.resizingHeader || (!self.headerStack && !self.featureSearch) || !header || self.tableView.bounds.size.width < 1) return;
    CGFloat width = self.tableView.bounds.size.width;
    UIContentSizeCategory category=self.traitCollection.preferredContentSizeCategory;
    if (width==self.measuredHeaderWidth && [category isEqual:self.measuredHeaderCategory]) return;
    self.resizingHeader = YES;
    self.measuredHeaderWidth=width; self.measuredHeaderCategory=category;
    CGSize fitted = self.featureSearch ? CGSizeMake(width, MAX(56, [self.featureSearch sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height + 12)) : [header systemLayoutSizeFittingSize:CGSizeMake(width, UILayoutFittingCompressedSize.height)
                       withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
    if (fabs(header.frame.size.height - fitted.height) > .5 || fabs(header.frame.size.width - width) > .5) {
        [UIView performWithoutAnimation:^{ header.frame = CGRectMake(0, 0, width, fitted.height); self.tableView.tableHeaderView = header; }];
    }
    self.resizingHeader = NO;
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews]; [self sizeHeader];
    if (self.tableView.dragging || self.tableView.decelerating || !DY778QuickOwnsController(self.navigationController)) return;
    UIEdgeInsets insets=self.tableView.contentInset;

    CGFloat height=MIN(760,ceil(self.tableView.contentSize.height+insets.top+insets.bottom));
    if (height!=self.quickContentHeight) {
        self.quickContentHeight=height;
        [self.navigationController.parentViewController.view setNeedsLayout];
    }
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return [self.sections[section][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section { return self.sections[section][@"title"]; }
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section { NSString *footer = self.sections[section][@"footer"]; return footer.length ? footer : nil; }
- (void)tableView:(UITableView *)tableView willDisplayFooterView:(UIView *)view forSection:(NSInteger)section {
    if (![view isKindOfClass:UITableViewHeaderFooterView.class] || section < 0 || (NSUInteger)section >= self.sections.count) return;
    UILabel *label = ((UITableViewHeaderFooterView *)view).textLabel;
    NSString *text = self.sections[section][@"footer"];
    NSArray *warnings = @[
        @"结果仅供参考，不保证准确。", @"未检出不等于被屏蔽", @"也不保证所有账号都能看到", @"后续仍可能因审核或分发变化而不可见",
        @"可能误判或漏判", @"只整理已经加载的评论",
        @"实际可录时长受设备、空间及系统影响", @"编辑和发布仍以抖音允许的时长为准",
        @"最终颜色、图标及发布是否接受取决于客户端和服务端", @"缺失值不会按 0 处理"];
    for (NSDictionary *row in self.sections[section][@"rows"]) {
        if ([row[@"key"] isEqualToString:@"lucky.enabled"]) {
            warnings = @[@"免费评论和报名", @"超级福袋助手"]; break;
        }
        if ([@[@"redEnvelope.allowOneDiamond",@"lucky.allowFanJoin"] containsObject:row[@"key"]]) {
            warnings=@[@"扣 1 钻",@"累计扣费"]; break;
        }
        if ([row[@"key"] isEqualToString:@"superLucky.enabled"]) {
            warnings = @[@"部分超级福袋任务可能附带关注主播", @"请确认能够接受后再启用"]; break;
        }
        if ([row[@"key"] isEqualToString:@"liveTools.priority"]) {
            warnings = @[@"游客或身份切换中暂停", @"开关保留", @"切回账号后恢复"]; break;
        }
    }
    if ([self.sections[section][@"title"] isEqualToString:@"观察记录"])
        warnings=@[@"切换或离开直播间后清空"];
    if ([self.page isEqualToString:@"lamp"] && [self.sections[section][@"title"] isEqualToString:@"消费说明"])
        warnings=@[@"开启即允许自动消费钻石，每位符合条件的主播每天 1 钻。"];
    label.attributedText = DY778WarningText(text, label.font, UIColor.secondaryLabelColor, warnings);
}
- (NSDictionary *)rowAt:(NSIndexPath *)path { return self.sections[path.section][@"rows"][path.row]; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)path {
    NSDictionary *row = [self rowAt:path]; NSString *kind = row[@"kind"], *key = row[@"key"];
    if ([kind isEqual:@"fansCheckinAnchor"]) {
        DY778FansRowCell *cell = [tableView dequeueReusableCellWithIdentifier:@"fansCheckinMember"];
        if (!cell) cell = [[DY778FansRowCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"fansCheckinMember"];
        [cell configureCheckinRow:row account:self.fansCheckinAccount selected:[self.fansCheckinSnapshot[@"selected"] containsObject:key]];
        return cell;
    }
    if ([kind isEqual:@"searchExternal"]) return [self searchExternalCell:row];
    if ([kind isEqualToString:@"slider"]) {
        DY778SliderCell *cell = [DY778SliderCell new]; cell.name.text = row[@"title"]; cell.preferenceKey = key; cell.unit = row[@"unit"];
        cell.slider.minimumValue = [row[@"min"] floatValue]; cell.slider.maximumValue = [row[@"max"] floatValue];
        cell.slider.value = DY778Number(key); cell.slider.accessibilityLabel = row[@"title"]; [cell updateValue]; return cell;
    }
    NSString *reuse=([kind isEqual:@"nav"] && [self.page isEqual:@"home"] && !self.featureQuery.length) ? @"DY778HomeNavigation" : nil;
    UITableViewCell *cell=reuse ? [tableView dequeueReusableCellWithIdentifier:reuse] : nil;
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuse];
    cell.backgroundColor = DY778CardBackground(); cell.textLabel.textColor = UIColor.labelColor;
    cell.textLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody]; cell.textLabel.adjustsFontForContentSizeCategory = YES;
    cell.textLabel.numberOfLines = 0; cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote]; cell.detailTextLabel.adjustsFontForContentSizeCategory = YES;
    cell.detailTextLabel.numberOfLines = 0; cell.detailTextLabel.textColor = UIColor.secondaryLabelColor;
    cell.detailTextLabel.text = row[@"subtitle"]; cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    if ([@[@"redEnvelope.allowOneDiamond",@"lucky.allowFanJoin"] containsObject:key])
        cell.detailTextLabel.textColor=UIColor.systemRedColor;
    if ([key isEqualToString:@"lamp.autoRenew"])
        cell.detailTextLabel.attributedText=DY778WarningText(row[@"subtitle"],cell.detailTextLabel.font,
            UIColor.secondaryLabelColor,@[@"自动花费 1 钻"]);
    cell.imageView.image = DY778MenuIcon(row[@"icon"]);
    cell.imageView.tintColor = DY778Accent();
    cell.contentView.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(17, 20, 17, 16);
    if ([kind isEqual:@"relayModel"]) {
        BOOL selected=[row[@"title"] isEqual:DY778String(@"aiComment.model")];
        cell.accessoryType=selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        cell.tintColor=DY778Accent();
        if (selected) cell.accessibilityTraits |= UIAccessibilityTraitSelected;
        return cell;
    }
    if ([kind isEqual:@"toolbarItem"]) {
        cell.accessoryType=UITableViewCellAccessoryNone;
        cell.showsReorderControl=path.section==0;
        return cell;
    }
    if ([kind isEqual:@"entryAppearance"] || [key isEqual:@"liveEntries.pickIcon"]) {
        NSString *identifier=[kind isEqual:@"entryAppearance"] ? key : [self liveEntryAppearanceItem][@"key"];
        UIImage *icon=DY778LiveEntryCustomizedIcon(identifier,nil);
        if (icon) {
            UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(28,28)];
            cell.imageView.image=[[renderer imageWithActions:^(__unused UIGraphicsImageRendererContext *context) {
                [icon drawInRect:CGRectMake(0,0,28,28)];
            }] imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
        }
        if ([key isEqual:@"liveEntries.pickIcon"] && self.entryIconLoading) {
            cell.userInteractionEnabled=NO;
            UIActivityIndicatorView *spinner=[[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
            spinner.color=DY778Accent();
            [spinner startAnimating];
            cell.accessoryView=spinner;
        }
    }
    if ([key isEqual:@"liveEntries.resetAppearance"]) cell.textLabel.textColor=UIColor.systemRedColor;
    if ([kind isEqualToString:@"commentPreview"]) {
        NSString *sample=[self commentSample];
        NSString *issue=DY778CommentPreviewIssue(sample);
        cell.detailTextLabel.text=issue.length ? [NSString stringWithFormat:@"%@\n输入示例  %@",issue,sample] :
            [@"输入示例  " stringByAppendingString:sample];
        cell.textLabel.attributedText=DY778CommentRenderedSample(sample);
        cell.accessoryType=UITableViewCellAccessoryNone;
        cell.selectionStyle=UITableViewCellSelectionStyleNone;
    } else if ([kind isEqualToString:@"commentPresetType"]) {
        NSDictionary *style=DY778CommentStyleForType((NSInteger)DY778Number(@"comments.presetType"));
        cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",style[@"name"],style[@"hint"]];
        cell.imageView.image=DY778MenuIcon(style[@"icon"]); cell.imageView.tintColor=UIColor.systemBlueColor;
    } else if ([kind isEqualToString:@"commentSymbol"]) {
        NSArray *rules=DY778CommentSymbolRules([DY778Preferences() objectForKey:@"comments.colorSymbols"]);
        NSDictionary *rule=rules[key.integerValue];
        NSDictionary *style=DY778CommentStyleForType([rule[@"type"] integerValue]);
        cell.detailTextLabel.text=[NSString stringWithFormat:@"%@文字%@ · %@",rule[@"open"],rule[@"close"],style[@"hint"]];
        cell.imageView.tintColor=UIColor.systemBlueColor;

    } else if ([kind isEqualToString:@"switch"]) {
        UISwitch *toggle = [UISwitch new];
        id stored = [DY778Preferences() objectForKey:key];
        BOOL defaultsOn = [key hasPrefix:@"toast."] || [key hasPrefix:@"quickSettings."] || [key hasPrefix:@"liveAnalysis.display."];
        toggle.on = defaultsOn ? (![stored isKindOfClass:NSNumber.class] || [stored boolValue]) : DY778Bool(key);
        if ([key hasPrefix:@"liveEntries.hideText."])
            toggle.on=DY778LiveEntryTextHidden([key substringFromIndex:@"liveEntries.hideText.".length]);

        if ([key isEqual:@"fansCheckin.enabled"]) {
            toggle.on = [self.fansCheckinSnapshot[@"enabled"] boolValue];
            toggle.enabled = [self fansCheckinScopeCurrent];
        }
        toggle.accessibilityIdentifier = key;
        toggle.onTintColor = DY778Accent();
        toggle.accessibilityLabel = row[@"title"];
        toggle.accessibilityHint = row[@"subtitle"];
        objc_setAssociatedObject(toggle, @selector(toggleChanged:), key, OBJC_ASSOCIATION_COPY_NONATOMIC);
        [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = toggle; cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else if ([kind isEqualToString:@"choice"]) {
        id value = [DY778Preferences() objectForKey:key]; NSUInteger index = [row[@"values"] indexOfObject:value];
        cell.detailTextLabel.text = index != NSNotFound ? row[@"labels"][index] : [NSString stringWithFormat:@"自定义 · %@", value ?: @""];
        if ([key isEqual:@"comments.presetPattern"] && index!=NSNotFound && index<DY778CommentPresetPatterns().count) {
            NSDictionary *pattern=DY778CommentPresetPatterns()[index];
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",pattern[@"name"],pattern[@"hint"]];
        }
    } else if ([kind isEqualToString:@"number"]) {
        long long value = (long long)DY778Number(key);
        NSString *unit = [key isEqualToString:@"liveLike.target"] ? @"次" : ([key hasSuffix:@"MB"] ? @"MB" : ([key hasSuffix:@"retentionDays"] ? @"天" : @"条"));
        if ([key isEqualToString:@"liveLike.target"]) value = DY778LiveLikeTarget(DY778Number(key));
        if ([key isEqual:@"livePoints.checkMinutes"]) { value=DY778LivePointsMinutes(DY778Number(key)); unit=@"分钟"; }
        if (DY778TimingNumberKey(key)) unit=@"秒";
        if ([key hasSuffix:@".drawReminderSeconds"]) { value=DY778DrawReminderSeconds([DY778Preferences() objectForKey:key]); unit=@"秒"; }
        cell.detailTextLabel.text = value == 0 ? @"不限制 · 点击自定义" : [NSString stringWithFormat:@"%lld %@ · 点击修改", value, unit];
    } else if ([kind isEqualToString:@"color"]) {
        cell.detailTextLabel.text = [DY778String(key) uppercaseString];
        UIView *swatch = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28, 28)];
        swatch.backgroundColor = DY778ColorFromHex(DY778String(key), DY778Accent()); swatch.layer.cornerRadius = 14;
        swatch.layer.borderWidth = 1; swatch.layer.borderColor = [UIColor.separatorColor resolvedColorWithTraitCollection:self.traitCollection].CGColor;
        cell.accessoryView = swatch;
    } else if ([kind isEqualToString:@"danger"]) { cell.textLabel.textColor = UIColor.systemRedColor; cell.imageView.tintColor = UIColor.systemRedColor; }
    if ([kind isEqualToString:@"warning"]) {
        cell.textLabel.textColor = UIColor.systemRedColor;
        cell.detailTextLabel.textColor = UIColor.systemRedColor;
        cell.imageView.tintColor = UIColor.systemRedColor;
        cell.accessoryType = UITableViewCellAccessoryNone;
        cell.accessoryView = nil;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    if ([key isEqual:@"playback.audioBoost"] && [kind isEqual:@"choice"] && DY778Number(key)>0) {
        BOOL custom=![@[@30,@50,@100,@150,@200] containsObject:[DY778Preferences() objectForKey:key]];
        cell.detailTextLabel.text=[NSString stringWithFormat:@"%@+%.0f%%",custom ? @"自定义 · " : @"",DY778Number(key)];
    }
    if ([key isEqual:@"feed.lowLikes.minimum"]) cell.detailTextLabel.text=[NSString stringWithFormat:@"%.0f 赞 · 低于此数才过滤",DY778Number(key)];
    if ([key isEqualToString:@"recall.badgeText"]) cell.detailTextLabel.text = DY778RecallMarkerText();
    if ([key isEqualToString:@"edit.badgeText"]) cell.detailTextLabel.text = DY778EditMarkerText();
    if ([key isEqualToString:@"customPlaybackRate"]) cell.detailTextLabel.text = [NSString stringWithFormat:@"当前 %g× · 点击输入", DY778Number(@"playback.longPressRate")];
    if ([key isEqualToString:@"purify.editAuthors"]) cell.detailTextLabel.text = [NSString stringWithFormat:@"已屏蔽 %lu 位 · 点击编辑", (unsigned long)DY778PurifyList(@"purify.authors").count];
    if ([key isEqualToString:@"purify.editKeywords"]) cell.detailTextLabel.text = [NSString stringWithFormat:@"已屏蔽 %lu 个词 · 点击编辑", (unsigned long)DY778PurifyList(@"purify.keywords").count];
    if ([key isEqualToString:@"customDefaultPlaybackRate"]) cell.detailTextLabel.text = [NSString stringWithFormat:@"当前 %g× · 点击输入", DY778Number(@"playback.defaultRate")];
    if ([key isEqualToString:@"customCacheHours"]) cell.detailTextLabel.text = DY778Number(@"cache.maxAgeHours") > 0 ? [NSString stringWithFormat:@"当前 %.0f 小时 · 点击修改", DY778Number(@"cache.maxAgeHours")] : @"从不按时间清理 · 点击输入";
    if ([key isEqualToString:@"archive"]) cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu 条已撤回记录 · 点击查看", (unsigned long)DY778RecallCount()];
    if ([kind isEqualToString:@"nav"] && ![key isEqualToString:@"appearance"] && ![key isEqualToString:@"about"] && ![key isEqualToString:@"changelog"] && ![key isEqual:@"experimental"] && ![@[@"aiComment.models",@"quickSettings.preferences",@"toast.preferences",@"liveAnalysisDisplay",@"liveEntries.appearance"] containsObject:key]) {
        if ([key isEqual:@"liveEntries"]) {
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@", DY778Bool(@"liveEntries.collect") ? @"已合并收纳" : @"独立显示", DY778Bool(@"liveEntries.snapToEdge") ? @"自动贴边" : @"自由放置"];
            return cell;
        }
        if ([key isEqual:@"shareParser"]) {
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",DY778Bool(@"shareParser.showParserButton") ? @"已开启" : @"未开启",row[@"subtitle"]]; return cell;
        }
        if ([key isEqual:@"playbackScale"]) {
            cell.detailTextLabel.text=[NSString stringWithFormat:@"右侧栏 %.0f%% · 昵称 %.0f%% · 文案 %.0f%%",DY778Number(@"playbackScale.right")*100,DY778Number(@"playbackScale.nickname")*100,DY778Number(@"playbackScale.caption")*100]; return cell;
        }
        if ([key isEqual:@"lamp"]) {
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",DY778Bool(@"lamp.autoRenew") ? @"已开启" : @"未开启",row[@"subtitle"]]; return cell;
        }
        if ([key isEqual:@"newGroupMute"]) {
            NSUInteger enabled=(NSUInteger)DY778Bool(@"messages.autoMuteNewGroups")+(NSUInteger)DY778Bool(@"messages.foldKeepNotifications");
            cell.detailTextLabel.text=enabled ? [NSString stringWithFormat:@"已开启 %lu 项 · %@",(unsigned long)enabled,row[@"subtitle"]] : row[@"subtitle"]; return cell;
        }
        if ([key isEqual:@"tabLabels"]) {
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",(DY778Bool(@"tabLabels.enabled") || DY778Bool(@"tabLabels.hideBadges")) ? @"已开启" : @"未开启",row[@"subtitle"]]; return cell;
        }
        if ([key isEqual:@"accountSwitch"]) {
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",DY778Bool(@"account.quickSwitch") ? @"已开启" : @"未开启",row[@"subtitle"]]; return cell;
        }
        if ([key isEqual:@"profilePrivacy"]) {
            BOOL on=DY778Bool(@"profile.defaultWorks") || DY778Bool(@"privacy.disableVisitUpload") || DY778Bool(@"privacy.disableViewUpload");
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",on ? @"已开启" : @"未开启",row[@"subtitle"]]; return cell;
        }
        if ([key isEqual:@"comments"] || [key isEqual:@"recording"]) {
            BOOL on=[key isEqual:@"recording"] ? DY778Bool(@"record.extendedDuration") :
                (DY778Bool(@"comments.visibilityEnabled") || DY778Bool(@"comments.enabled") || DY778Bool(@"comments.sortEnabled") ||
                 [@[@"symbols",@"preset"] containsObject:DY778String(@"comments.publishColor")]);
            cell.detailTextLabel.text=[NSString stringWithFormat:@"%@ · %@",on ? @"已开启" : @"未开启",row[@"subtitle"]]; return cell;
        }
        if ([key isEqual:@"fansCheckin"]) {
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", [DY778FansCheckinSnapshot()[@"enabled"] boolValue] ? @"已开启" : @"未开启", row[@"subtitle"]]; return cell;
        }
        NSString *enabledKey = [key stringByAppendingString:@".enabled"];
        if ([key isEqualToString:@"commentVisibility"]) enabledKey = @"comments.visibilityEnabled";
        if ([key isEqualToString:@"experimental"]) enabledKey = @"experimental.skipAds";
        if ([key isEqual:@"liveInfo"] || [key isEqual:@"liveIdentity"] || [key isEqual:@"liveTools"] || [key isEqual:@"confirm"] || [key isEqual:@"radar"]) {
            BOOL on = [key isEqual:@"radar"] ? [DY778RadarStore.shared.options[@"enabled"] boolValue] :
                [key isEqual:@"liveInfo"] ?
                    (DY778Bool(@"liveInfo.viewers") || DY778Bool(@"liveInfo.cardDuration") || DY778Bool(@"liveInfo.duration")) :
                [key isEqual:@"liveIdentity"] ? (DY778Bool(@"liveTools.stealth") || DY778Bool(@"liveTools.identityButton") || DY778Bool(@"liveTools.cardIdentity")) :
                [key isEqual:@"liveTools"] ? DY778Bool(@"liveTools.scheduler") :
                    (DY778Bool(@"confirm.like") || DY778Bool(@"confirm.favorite") || DY778Bool(@"confirm.follow") || DY778Bool(@"confirm.commentLike") || DY778Bool(@"confirm.commentDislike"));
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", on ? @"已开启" : @"未开启", row[@"subtitle"]]; return cell;
        }
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", ([key isEqualToString:@"playback"] ? (DY778Bool(@"playback.stopAtEnd") || DY778Bool(@"playback.longPressEnabled") || DY778Bool(@"playback.defaultEnabled") || DY778Bool(@"playback.keepHomeOnRetap") || DY778Bool(@"playback.disableHomeDoubleColumn") || DY778Bool(@"playback.disableRecommendPullRefresh") || DY778Bool(@"playback.blockAutoLive") || DY778Bool(@"playback.hideLiveEntryTip") || DY778Bool(@"playback.homeFullscreen") || DY778Bool(@"playback.hideNowPlaying") || DY778Bool(@"playback.skipAdChapters") || DY778Bool(@"caption.disableSearchJump") || DY778Bool(@"playback.splitHorizontalSwipe") || DY778Bool(@"playback.pinchLock") || DY778Bool(@"feed.seen.enabled") || DY778Bool(@"feed.lowLikes.enabled") || DY778Bool(@"tabLabels.hideBadges") || DY778Bool(@"tabLabels.enabled") || DY778Number(@"playback.tabBarStyle")>0 || DY778Number(@"playback.audioBoost")>0) : DY778Bool(enabledKey)) ? @"已开启" : @"未开启", row[@"subtitle"]];
    }
    if ([kind isEqualToString:@"info"]) { cell.accessoryType = UITableViewCellAccessoryNone; cell.selectionStyle = UITableViewCellSelectionStyleNone; }
    if ([kind isEqualToString:@"link"]) { cell.accessibilityTraits |= UIAccessibilityTraitLink; cell.detailTextLabel.textColor = DY778Accent(); }
    if (!DY778StyleRowEnabled(row)) {
        cell.userInteractionEnabled=NO;
        cell.accessibilityTraits |= UIAccessibilityTraitNotEnabled;
        cell.accessoryType=UITableViewCellAccessoryNone;
        cell.selectionStyle=UITableViewCellSelectionStyleNone;
        cell.textLabel.textColor=UIColor.tertiaryLabelColor;
        cell.detailTextLabel.textColor=UIColor.tertiaryLabelColor;
        cell.imageView.tintColor=UIColor.tertiaryLabelColor;
    }
    if ([key isEqual:@"fansCheckin.refreshRoster"]) {
        cell.userInteractionEnabled = !self.fansRosterLoading && [self fansCheckinScopeCurrent];
        if (self.fansRosterLoading) {
            UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
            spinner.color = DY778Accent(); [spinner startAnimating]; cell.accessoryView = spinner;
            cell.accessibilityValue = @"正在刷新";
        }
    }
    if ([key isEqual:@"fansCheckin.catchUp"]) {
        cell.userInteractionEnabled = [self fansCheckinScopeCurrent] && ![self.fansCheckinSnapshot[@"catching_up"] boolValue];
        if ([self.fansCheckinSnapshot[@"catching_up"] boolValue]) {
            UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
            spinner.color = DY778Accent(); [spinner startAnimating]; cell.accessoryView = spinner;
            cell.accessibilityValue = @"正在补签";
        }
    }
    [self configureCacheCell:cell key:key];
    return cell;
}
- (void)toggleChanged:(UISwitch *)toggle {
    NSString *key = objc_getAssociatedObject(toggle, @selector(toggleChanged:));
    NSString *peer = [key isEqual:@"autoPlay.enabled"] ? @"playback.stopAtEnd" :
        [key isEqual:@"playback.stopAtEnd"] ? @"autoPlay.enabled" : nil;
    if (toggle.on && peer && DY778Bool(peer)) {
        [toggle setOn:DY778Bool(key) animated:YES];
        BOOL autoplay = [key isEqual:@"autoPlay.enabled"];
        NSString *selected = autoplay ? @"自动播放" : @"播完自动暂停";
        NSString *other = autoplay ? @"播完自动暂停" : @"自动播放";
        NSString *message = [NSString stringWithFormat:@"“%@”已开启。自动播放会在作品结束后切换下一条，播完自动暂停会停留在当前作品，两项无法同时生效。\n\n确认后将开启“%@”并关闭“%@”。取消则保留当前设置。", other, selected, other];
        __weak typeof(self) weakSelf = self;
        DY778ConfirmEmphasized(self, @"播放设置冲突", message,
            [@"开启" stringByAppendingString:selected], @[other, selected], ^{
                DY778Set(key, @YES);
                [weakSelf refresh];
            });
        return;
    }
    if ([key isEqual:@"fansCheckin.enabled"]) {
        [self saveFansCheckinSelected:nil minutes:nil enabled:@(toggle.on)]; return;
    }

    if ([key isEqualToString:@"liveTools.stealth"] && toggle.on && DY778LiveToolsHasOpenRoom()) {
        [toggle setOn:DY778Bool(key) animated:YES];
        DY778ShowNotice(self, @"请使用房内身份按钮", @"当前正在观看直播。请返回直播间，点击身份按钮切换；也可以退出直播间后在此修改。");
        return;
    }
    if (toggle.on && [key isEqualToString:@"liveTools.stealth"]) {
        NSString *problem = DY778LiveGuestConfigurationProblem();
        if (problem) {
            [toggle setOn:NO animated:YES];
            DY778ShowNotice(self, @"游客模式暂未就绪", problem);
            return;
        }
        [toggle setOn:NO animated:YES];
        __weak typeof(self) weakSelf = self;
        DY778ConfirmDelayedEmphasized(self, @"隐身进入",
            @"开启后按“默认进入身份”决定新直播间身份；从直播卡片进入仍按卡片选择。卡片身份入口与房内身份入口有各自开关，无需绑定此开关。\n\n账号身份下，已开启的红包、福袋、超级福袋和定时弹幕继续按设置执行。只有游客身份或切换身份期间暂停，设置开关保持原样，切回账号后恢复。游客 ttwid 失效时请退出直播间更新。",
            @[@"账号身份下", @"只有游客身份或切换身份期间暂停", @"设置开关保持原样"], 2, ^{
                if (DY778LiveToolsHasOpenRoom() || DY778LiveGuestConfigurationProblem()) {
                    DY778Toast(@"状态已变化，请退出直播间并检查游客配置后再开启");
                    [weakSelf.tableView reloadData];
                    return;
                }
                DY778Set(@"liveTools.stealth", @YES);
                [weakSelf refresh];
            });
        return;
    }
    if (toggle.on && [key isEqualToString:@"lucky.enabled"] && !DY778Bool(@"lucky.enableNoticeShown")) {
        [toggle setOn:NO animated:YES];
        __weak typeof(self) weakSelf = self;
        DY778ConfirmDelayedEmphasized(self, @"福袋助手 · 参与范围", @"本入口处理普通福袋。超级福袋请在独立的“超级福袋助手”中设置。\n\n普通福袋会按本场要求发送评论并报名。关注主播和加入粉丝团默认关闭。开启加入粉丝团后，每次新加入扣 1 钻。自动模式会在本场 1 钻入团弹窗选择“确认并不再提醒”。等级不足、其他消费或条件无法确认时跳过。\n\n已持有本主播的有效灯牌且等级达标时，可继续报名。自动模式不展示报名过程，参与成功或灯牌资格不符时简短提示，同场不重复提醒。", @[@"每次新加入扣 1 钻", @"超级福袋助手"], 2, ^{
            [DY778Preferences() setBool:YES forKey:@"lucky.enableNoticeShown"];
            DY778Set(@"lucky.enabled", @YES);
            if (DY778LiveToolsHasOpenRoom() && DY778LiveIdentityAutomaticActionsPaused())
                DY778ShowNotice(weakSelf, @"自动任务已保留", @"当前房间为游客身份或正在切换身份，福袋自动参与暂时暂停。使用账号身份后恢复，设置开关保持开启，无需关闭隐身进入。");
            [weakSelf.tableView reloadData];
        });
        return;
    }
    DY778Set(key, @(toggle.on));
    if (toggle.on && ([key isEqualToString:@"liveTools.scheduler"] || [key isEqualToString:@"lucky.enabled"] ||
        [key isEqualToString:@"redEnvelope.enabled"] || [key isEqualToString:@"redEnvelope.autoClaim"] ||
        [key isEqualToString:@"superLucky.enabled"]) &&
        (DY778LiveToolsHasOpenRoom() && DY778LiveIdentityAutomaticActionsPaused())) {
        DY778ShowNotice(self, @"自动任务已保留", @"当前房间为游客身份或正在切换身份，自动任务暂时暂停。使用账号身份后恢复，设置开关保持开启，无需关闭隐身进入。");
    }
    if (toggle.on && [key isEqual:@"liveAnalysis.enabled"]) {
        DY778LARetryVisitorOnNextRequest(); DY778LAPrepareSession(nil);
    }
    if (toggle.on && [key isEqualToString:@"recall.enabled"] && !DY778Bool(@"recall.enableNoticeShown")) {
        [DY778Preferences() setBool:YES forKey:@"recall.enableNoticeShown"];
        DY778ShowNotice(self, @"消息留存已开启", @"全部会话默认启用。打开聊天右上角 ··· → 本会话防撤回，可以单独关闭或重新开启。\n\n从现在起保存本机收到的消息。撤回提醒可以在本页单独开启。");
    }
    if (toggle.on && [key isEqualToString:@"recall.notifications"]) DY778RequestRecallNotificationPermission(self);
    if (toggle.on && [key isEqualToString:@"edit.notifications"]) DY778RequestEditNotificationPermission(self);
}
- (NSString *)commentSample {
    NSString *custom=DY778String(@"comments.colorSample");
    if (custom.length) return custom;
    if (![DY778String(@"comments.publishColor") isEqual:@"symbols"]) return @"祝你天天开心";
    NSArray *rules=DY778CommentSymbolRules([DY778Preferences() objectForKey:@"comments.colorSymbols"]);
    NSMutableString *sample=[@"吉吉" mutableCopy];
    NSArray *words=@[@"祝",@"你",@"天天",@"开心",@"呀",@"顺利",@"如意",@"平安"];
    for (NSUInteger i=0;i<MIN(rules.count,words.count);i++) [sample appendFormat:@"%@%@%@",rules[i][@"open"],words[i],rules[i][@"close"]];
    return sample;
}
- (void)editCommentSymbols:(NSUInteger)index {
    DY778PresentCommentSymbolEditor(self,index);
}
- (void)editCommentSample {
    DY778CommentSampleEditor *editor=[DY778CommentSampleEditor new];
    editor.initialSample=[self commentSample];
    DY778PresentController(self,editor);
}
- (void)editGuestTTWID {
    if (DY778LiveToolsHasOpenRoom()) {
        DY778ShowNotice(self, @"请先退出直播间", @"退出当前直播间后再修改游客 ttwid。");
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"游客 ttwid"
        message:@"请填独立游客会话的 ttwid 纯值或 ttwid=值。不要填完整 Cookie，也不要使用当前登录账号的 ttwid。内容仅保存在本机。"
        preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle = DY778InterfaceStyle(); alert.view.tintColor = DY778Accent();
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = DY778String(@"liveTools.ttwid"); field.placeholder = @"ttwid=…";
        field.secureTextEntry = YES; field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
        field.accessibilityLabel = @"游客 ttwid";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSString *input = weakAlert.textFields.firstObject.text ?: @"";
        NSString *value = DY778LiveGuestNormalizeTTWID(input);
        if (DY778LiveToolsHasOpenRoom()) { DY778Toast(@"请先退出直播间"); return; }
        if (value) {
            DY778Set(@"liveTools.ttwid", value);
            [weakSelf refresh];
        } else if (!input.length) {
            DY778Set(@"liveTools.stealth", @NO);
            DY778Set(@"liveTools.ttwid", @"");
            [weakSelf refresh];
        } else {
            DY778Toast(@"格式无效：只接受单个 ttwid，不接受完整 Cookie");
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)editNumber:(NSDictionary *)row {
    NSString *key = row[@"key"]; self.numberKey = key;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:row[@"title"]
        message:@"输入 0 表示不限制。" preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle = DY778InterfaceStyle(); alert.view.tintColor = DY778Accent(); self.numberAlert = alert;
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = [NSString stringWithFormat:@"%.0f", [key hasSuffix:@".drawReminderSeconds"] ? (double)DY778DrawReminderSeconds([DY778Preferences() objectForKey:key]) : DY778Number(key)]; field.keyboardType = UIKeyboardTypeNumberPad;
        if ([key isEqual:@"livePoints.checkMinutes"]) field.text=[@(DY778LivePointsMinutes(DY778Number(key))) stringValue];
        if ([key isEqual:@"playback.audioBoost"] && DY778Number(key)==0) field.text=@"30";
        field.clearButtonMode = UITextFieldViewModeWhileEditing; field.accessibilityLabel = row[@"title"];
        [field addTarget:self action:@selector(numberChanged:) forControlEvents:UIControlEventEditingChanged];
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        if ([key isEqual:@"livePoints.checkMinutes"]) {
            NSUInteger minutes; if (DY778LivePointsParseMinutes(weakSelf.numberAlert.textFields.firstObject.text,&minutes)) DY778Set(key,@(minutes));
            return;
        }
        long long value = weakSelf.numberAlert.textFields.firstObject.text.longLongValue;
        if (DY778TimingNumberKey(key)) {
            if (DY778TaskSecondsTextValid(weakSelf.numberAlert.textFields.firstObject.text)) DY778Set(key,@(value));
            return;
        }
        if ([key hasSuffix:@".drawReminderSeconds"]) {
            NSInteger seconds=15; if (!DY778DrawReminderParseSeconds(weakSelf.numberAlert.textFields.firstObject.text,&seconds)) return;
            DY778Set(key,@(seconds)); return;
        }
        double previous = DY778Number(key);
        if (([key hasPrefix:@"recall."] || [key hasPrefix:@"edit."]) && value > 0 && (previous == 0 || value < previous)) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                NSString *message = @"超出限制的旧记录将被清理，此操作无法恢复。";
                DY778Confirm(weakSelf, @"应用新的保存限制？", message, @"应用限制", YES, ^{ DY778Set(key, @(value)); });
            });
        } else DY778Set(key, @(value));
    }]];
    [self numberChanged:alert.textFields.firstObject]; [self presentViewController:alert animated:YES completion:nil];
}
- (void)numberChanged:(UITextField *)field {
    NSString *text = field.text ?: @"";
    if ([self.numberKey isEqual:@"livePoints.checkMinutes"]) {
        self.numberAlert.actions.lastObject.enabled=DY778LivePointsParseMinutes(text,NULL);
        self.numberAlert.message=@"请输入 1–1440 的整数（分钟）。从上一轮结束起计时，修改不会重复领取。";
        return;
    }

    if ([self.numberKey isEqual:@"playback.audioBoost"] || [self.numberKey isEqual:@"feed.lowLikes.minimum"]) {
        BOOL audio=[self.numberKey isEqual:@"playback.audioBoost"];
        NSUInteger min=audio ? 30 : 1,max=audio ? 300 : 1000000000;
        BOOL valid=text.length && text.length<=10 && [text rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:@"0123456789"] invertedSet]].location==NSNotFound && text.longLongValue>=(long long)min && text.longLongValue<=(long long)max;
        self.numberAlert.actions.lastObject.enabled=valid;
        self.numberAlert.message=audio ? @"请输入 30–300 的整数（单位 %），例如 65 表示 +65%。保存后立即生效；取消保留原值。高增益可能改变音色，建议从较低值开始。关闭增强请在档位中选择“禁用”。" : @"请输入 1–1000000000 的整数（单位：赞），默认 1000。低于门槛才过滤，等于门槛保留；需开启“推荐过滤低赞”。";
        return;
    }
    if (DY778TimingNumberKey(self.numberKey)) {
        self.numberAlert.actions.lastObject.enabled=DY778TaskSecondsTextValid(text);
        self.numberAlert.message=@"请输入 1–86400 的整数，单位为秒。";
        return;
    }
    if ([self.numberKey hasSuffix:@".drawReminderSeconds"]) {
        self.numberAlert.actions.lastObject.enabled=DY778DrawReminderParseSeconds(text,NULL);
        self.numberAlert.message=@"请输入 15–30 的整数，单位为秒，默认 15 秒。保存后立即作用于尚未提醒的福袋；已提醒的不会重复弹出。";
        return;
    }
    if ([self.numberKey isEqualToString:@"liveLike.target"]) {
        NSCharacterSet *invalid = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789"] invertedSet];
        BOOL valid = text.length > 0 && text.length <= 4 && [text rangeOfCharacterFromSet:invalid].location == NSNotFound &&
            text.longLongValue >= 1 && text.longLongValue <= DY778LiveLikeMaximumTarget;
        self.numberAlert.actions.lastObject.enabled = valid;
        self.numberAlert.message = @"请输入 1–9999 的整数，默认 100。达到本轮目标并完成提交后停止；修改次数会结束正在进行的任务。";
        return;
    }
    NSUInteger maximum = [self.numberKey hasSuffix:@"MB"] ? 1048576 : ([self.numberKey isEqualToString:@"cache.maxAgeHours"] ? 876000 : ([self.numberKey hasSuffix:@"retentionDays"] ? 36500 : 10000000));
    NSCharacterSet *invalid = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789"] invertedSet];
    BOOL valid = text.length > 0 && text.length <= 8 && [text rangeOfCharacterFromSet:invalid].location == NSNotFound && text.longLongValue <= (long long)maximum;
    self.numberAlert.actions.lastObject.enabled = valid;
    self.numberAlert.message = valid ? ([self.numberKey isEqualToString:@"cache.maxAgeHours"] ? @"输入小时数。0 表示从不按时间清理，容量限制仍独立生效。" : @"输入 0 表示不限制。清理会优先处理较旧的内容。") : [NSString stringWithFormat:@"请输入 0–%lu 的整数，0 表示不限制。", (unsigned long)maximum];
    if (valid && [self.numberKey isEqualToString:@"cache.maxMB"]) self.numberAlert.message = [NSString stringWithFormat:@"单位 MB · 当前 %@\n0 表示不限容量，插件配置不计入。", text.longLongValue ? DY778CacheFormatBytes(text.longLongValue * 1048576ULL) : @"不限制"];
}
- (void)editTabLabel:(NSDictionary *)row {
    NSString *itemKey=row[@"itemKey"],*original=row[@"originalTitle"] ?: row[@"title"];
    id stored=[DY778Preferences() objectForKey:@"tabLabels.rules"];
    id rule=[stored isKindOfClass:NSDictionary.class] ? stored[itemKey] : nil;
    if (![rule isKindOfClass:NSDictionary.class]) rule=@{};
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:original
        message:@"自定义只改变显示文字，仍跳转到原栏目。最多12个字符，留空保存则跟随整体设置。"
        preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle=DY778InterfaceStyle(); alert.view.tintColor=DY778Accent();
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text=DY778TabBarLabelNormalizeTitle(rule[@"title"]); field.placeholder=@"输入自定义名称";
        field.autocorrectionType=UITextAutocorrectionTypeNo;
    }];
    __weak UIAlertController *weakAlert=alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存自定义名称" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        DY778TabBarLabelSetRule(itemKey,@"custom",weakAlert.textFields.firstObject.text,original);
    }]];
    NSArray *titles=@[@"跟随整体设置",@"保留原文字",@"隐藏文字（仍可点击）"];
    NSArray *modes=@[@"inherit",@"native",@"hidden"];
    for (NSUInteger i=0;i<modes.count;i++) {
        NSString *mode=modes[i];
        [alert addAction:[UIAlertAction actionWithTitle:titles[i] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            DY778TabBarLabelSetRule(itemKey,mode,nil,original);
        }]];
    }
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)editMarker:(NSString *)key {
    BOOL edit = [key isEqual:@"edit.badgeText"];
    NSString *fallback = edit ? @"编辑历史" : @"已撤回";
    NSString *title = edit ? @"编辑标记文字" : @"撤回标记文字";
    NSString *message = [NSString stringWithFormat:@"支持文字与表情，最多 12 个字符。换行自动合并，留空恢复“%@”；较长文字会自动省略以避让消息。%@", fallback, edit ? @"后方保留编辑次数。" : @""];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle = DY778InterfaceStyle(); alert.view.tintColor = DY778Accent();
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = edit ? DY778EditMarkerText() : DY778RecallMarkerText(); field.placeholder = fallback;
        field.clearButtonMode = UITextFieldViewModeWhileEditing; field.accessibilityLabel = title;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) { DY778Set(key, weakAlert.textFields.firstObject.text); }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)editPurifyList:(NSString *)key {
    BOOL authors=[key isEqualToString:@"purify.authors"];
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:authors ? @"屏蔽作者" : @"屏蔽关键词"
        message:authors ? @"填写昵称、抖音号或用户 ID，用逗号、顿号或换行分隔。" : @"填写关键词，用逗号、顿号或换行分隔。留空并保存会清空名单。" preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle=DY778InterfaceStyle(); alert.view.tintColor=DY778Accent();
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text=[DY778PurifyList(key) componentsJoinedByString:@"，"]; field.clearButtonMode=UITextFieldViewModeWhileEditing;
        field.placeholder=authors ? @"例如：某某某，某某号" : @"例如：广告，抽奖"; field.accessibilityLabel=authors ? @"屏蔽作者名单" : @"屏蔽关键词名单";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak UIAlertController *weakAlert=alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSArray *list=DY778PurifyParseList(weakAlert.textFields.firstObject.text ?: @"");
        DY778PurifySetList(key,list);
        DY778SuccessToast(list.count ? [NSString stringWithFormat:@"已保存 %lu 项",(unsigned long)list.count] : @"已清空名单");
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)editPlaybackRate:(NSString *)key {
    self.rateKey = key;
    BOOL normal = [key isEqualToString:@"playback.defaultRate"];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:normal ? @"视频默认倍速" : @"长按播放速度" message:@"输入 1–3 之间的倍数，最多两位小数，例如 1.25 或 2.50。" preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle = DY778InterfaceStyle(); alert.view.tintColor = DY778Accent(); self.rateAlert = alert;
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = [NSString stringWithFormat:@"%g", DY778Number(key)];
        field.keyboardType = UIKeyboardTypeDecimalPad; field.clearButtonMode = UITextFieldViewModeWhileEditing;
        field.accessibilityLabel = normal ? @"默认播放倍数" : @"长按速度倍数";
        [field addTarget:self action:@selector(rateChanged:) forControlEvents:UIControlEventEditingChanged];
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSString *value = [weakSelf.rateAlert.textFields.firstObject.text stringByReplacingOccurrencesOfString:@"," withString:@"."];
        DY778Set(key, @(value.doubleValue));
    }]];
    [self rateChanged:alert.textFields.firstObject]; [self presentViewController:alert animated:YES completion:nil];
}
- (void)rateChanged:(UITextField *)field {
    NSString *text = [field.text stringByReplacingOccurrencesOfString:@"," withString:@"."] ?: @"";
    NSScanner *scanner = [NSScanner scannerWithString:text]; scanner.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    double rate = 0;
    BOOL valid = text.length > 0 && text.length <= 8 && [scanner scanDouble:&rate] && scanner.isAtEnd && isfinite(rate) && rate >= 1 && rate <= 3 && fabs(rate * 100 - round(rate * 100)) < .000001;
    self.rateAlert.actions.lastObject.enabled = valid;
    self.rateAlert.message = valid ? ([self.rateKey isEqualToString:@"playback.defaultRate"] ? [NSString stringWithFormat:@"开启默认倍速后，视频作品以 %g× 播放。", rate] : [NSString stringWithFormat:@"长按加速时使用 %g×。", rate]) : @"请输入 1–3 之间的倍数，最多两位小数，例如 1.25 或 2.50。";
}
- (void)configureCacheCell:(UITableViewCell *)cell key:(NSString *)key {
    NSDictionary *statistics = self.cacheStatistics;
    BOOL busy = [statistics[@"busy"] boolValue], manual = [statistics[@"manual"] boolValue];
    uint64_t available = [statistics[@"bytes"] unsignedLongLongValue];
    if ([key isEqualToString:@"cache"] && statistics) {
        if ([statistics[@"phase"] isEqualToString:@"scanning"] && ![statistics[@"bytes"] unsignedLongLongValue]) { cell.detailTextLabel.text = @"正在统计缓存用量…"; return; }
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · 自动清理%@", DY778CacheFormatBytes([statistics[@"bytes"] unsignedLongLongValue]), (DY778Bool(@"cache.enabled") || (DY778Bool(@"cache.onLaunch") || DY778Bool(@"cache.onReturn"))) ? @"已开启" : @"已关闭"];
    } else if ([key isEqualToString:@"cleanHostCache"]) {
        BOOL enabled = busy ? manual : statistics && available > 0 && !self.cacheStatisticsPending;
        cell.textLabel.text = busy && manual ? @"停止本次清理" : @"清理全部缓存";
        cell.detailTextLabel.text = busy ? (manual ? @"随时停止，已清理的空间不会回退" : @"正在检查缓存，请稍候") :
            (statistics ? (available ? @"清空缓存目录，仅保留插件配置" : @"暂无缓存") : @"统计完成后即可清理");
        cell.textLabel.textColor = enabled ? (busy ? UIColor.systemRedColor : DY778Accent()) : UIColor.tertiaryLabelColor;
        cell.imageView.tintColor = cell.textLabel.textColor;
        cell.imageView.image = DY778MenuIcon(busy && manual ? @"stop.circle" : @"sparkles");
        cell.accessoryType = UITableViewCellAccessoryNone;
        cell.selectionStyle = enabled ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
        cell.accessibilityTraits = enabled ? UIAccessibilityTraitButton : UIAccessibilityTraitButton | UIAccessibilityTraitNotEnabled;
    } else if ([key isEqualToString:@"hostCacheUsage"]) {
        BOOL initial = !statistics || ([statistics[@"phase"] isEqualToString:@"scanning"] && !available);
        cell.textLabel.text = initial ? @"缓存用量" : [NSString stringWithFormat:@"缓存用量  %@", DY778CacheFormatBytes(available)];
        cell.detailTextLabel.text = statistics[@"status"] ?: @"正在统计…";
    } else if ([key isEqualToString:@"lastCacheClean"]) {
        NSDictionary *last = statistics[@"lastCleanup"];
        NSDate *date = last[@"date"];
        if ([date isKindOfClass:NSDate.class]) {
            NSDateFormatter *formatter = [NSDateFormatter new]; formatter.dateFormat = @"MM-dd HH:mm";
            NSString *summary = [last[@"deletedCount"] unsignedLongLongValue] ? [NSString stringWithFormat:@"释放 %@ · %@ 个文件", DY778CacheFormatBytes([last[@"deletedBytes"] unsignedLongLongValue]), last[@"deletedCount"]] :
                [last[@"cancelled"] boolValue] ? @"本次已停止" : [last[@"partial"] boolValue] ? @"未释放空间 · 部分文件未能清理" : @"无需清理 · 未发现可清理缓存";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@", [formatter stringFromDate:date], summary];
        } else cell.detailTextLabel.text = @"尚未完成过清理";
    } else if ([key isEqualToString:@"cache.maxMB"]) {
        double mb = DY778Number(key);
        cell.detailTextLabel.text = mb > 0 ? [NSString stringWithFormat:@"%@ · 点击修改", DY778CacheFormatBytes((uint64_t)(mb * 1048576))] : @"不限制 · 点击自定义";
    }
}
- (void)updateCacheUsage {
    if (![self.page isEqualToString:@"cache"] && ![self.page isEqualToString:@"home"]) return;
    for (NSIndexPath *path in self.tableView.indexPathsForVisibleRows) [self configureCacheCell:[self.tableView cellForRowAtIndexPath:path] key:[self rowAt:path][@"key"]];
    if ([self.page isEqualToString:@"cache"]) self.navigationItem.rightBarButtonItem.enabled = !self.cacheStatisticsPending && ![self.cacheStatistics[@"busy"] boolValue];
}
- (void)cacheStatisticsChanged:(NSNotification *)notification {
    if (![self.page isEqualToString:@"cache"] && ![self.page isEqualToString:@"home"]) return;
    self.cacheStatistics = notification.userInfo;
    if ([self isCurrentPage]) {
        [self updateCacheUsage];
        if (![self.cacheStatistics[@"busy"] boolValue] && !self.tableView.dragging && !self.tableView.decelerating)
            [UIView performWithoutAnimation:^{ [self.tableView beginUpdates]; [self.tableView endUpdates]; }];
    }
}
- (void)loadCacheUsage:(BOOL)refresh {
    if (self.cacheStatisticsPending) { [self.refreshControl endRefreshing]; return; }
    self.cacheStatisticsPending = YES; [self updateCacheUsage];
    __weak typeof(self) weakSelf = self;
    void (^completion)(NSDictionary *) = ^(NSDictionary *statistics) {
        DY778SettingsViewController *self = weakSelf; if (!self) return;
        self.cacheStatistics = statistics; self.cacheStatisticsPending = NO;
        [self.refreshControl endRefreshing]; [self updateCacheUsage];
    };
    if (refresh) DY778RefreshCacheStatistics(completion); else DY778CacheStatistics(completion);
}
- (void)refreshCacheUsage { [self loadCacheUsage:YES]; }
- (void)cleanHostCache {
    if ([self.cacheStatistics[@"busy"] boolValue]) {
        if ([self.cacheStatistics[@"manual"] boolValue]) { DY778CancelHostCacheCleanup(); DY778Toast(@"正在停止本次清理"); }
        return;
    }
    uint64_t available = [self.cacheStatistics[@"bytes"] unsignedLongLongValue];
    if (self.cacheStatisticsPending || !available) return;
    NSString *message = [NSString stringWithFormat:@"当前用量 %@。将清空应用缓存、临时文件、页面资源、投屏缓存和日志，仅保留识别到的插件配置。清理后会重新统计，继续使用时可能产生新缓存。", DY778CacheFormatBytes(available)];
    __weak typeof(self) weakSelf = self;
    DY778Confirm(self, @"清空全部缓存？", message, @"开始清理", NO, ^{
        DY778SettingsViewController *self = weakSelf; if (!self || [self.cacheStatistics[@"busy"] boolValue]) return;
        NSMutableDictionary *pending = [self.cacheStatistics mutableCopy]; pending[@"busy"] = @YES; pending[@"manual"] = @YES;
        pending[@"status"] = @"正在重新检查可清理文件"; self.cacheStatistics = pending; [self updateCacheUsage];
        DY778ShowToast(@"cache.manual", @"正在清理缓存", YES, NO);
        DY778CleanHostCache(^(NSDictionary *result) {
            DY778SettingsViewController *self = weakSelf;
            self.cacheStatistics = result; [self updateCacheUsage];
            BOOL cancelled = [result[@"cancelled"] boolValue];
            NSString *message = [NSString stringWithFormat:@"%@ · 本次已清理 %@", cancelled ? @"已停止" : @"清理完成", DY778CacheFormatBytes([result[@"deletedBytes"] unsignedLongLongValue])];
            if (!cancelled && ![result[@"deletedCount"] unsignedLongLongValue]) message = @"缓存已检查 · 暂无需要清理的内容";
            if (!cancelled && [result[@"partial"] boolValue]) message = [NSString stringWithFormat:@"已清理 %@ · 部分文件暂未删除", DY778CacheFormatBytes([result[@"deletedBytes"] unsignedLongLongValue])];
            DY778ShowToast(@"cache.manual", message, NO, !cancelled);
        });
    });
}
- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)path {
    if (![self.page isEqual:@"fansCheckin"] || ![self fansCheckinScopeCurrent]) return nil;
    NSDictionary *row=[self rowAt:path];
    if (![row[@"kind"] isEqual:@"fansCheckinAnchor"]) return nil;
    NSString *uid=row[@"key"], *account=self.fansCheckinAccount;
    NSUInteger generation=self.fansCheckinGeneration;
    UIContextualAction *action=[UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"删除" handler:^(__unused UIContextualAction *sender,__unused UIView *view,void (^done)(BOOL)) {
        if (path.section < 0 || (NSUInteger)path.section >= self.sections.count || ![self fansCheckinScopeCurrent]) { done(NO); return; }
        NSArray *oldRows=self.sections[path.section][@"rows"];
        if (path.row < 0 || (NSUInteger)path.row >= oldRows.count || ![oldRows[path.row][@"key"] isEqual:uid] || self.fansRosterTransition) { done(NO); return; }
        self.fansRosterTransition=YES;
        BOOL removed=DY778FansCheckinRemoveMember(account,generation,uid);
        if (!removed) { self.fansRosterTransition=NO; done(NO); [self refresh]; return; }

        NSMutableArray *rows=[oldRows mutableCopy]; [rows removeObjectAtIndex:path.row];
        NSMutableArray *sections=[self.sections mutableCopy]; NSMutableDictionary *section=[sections[path.section] mutableCopy];
        section[@"rows"]=rows; sections[path.section]=section; self.sections=sections;
        [tableView performBatchUpdates:^{ [tableView deleteRowsAtIndexPaths:@[path] withRowAnimation:UITableViewRowAnimationAutomatic]; }
            completion:^(__unused BOOL finished){ self.fansRosterTransition=NO; [self refresh]; }];
        done(YES);
    }];
    return [UISwipeActionsConfiguration configurationWithActions:@[action]];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    [tableView deselectRowAtIndexPath:path animated:YES]; NSDictionary *row = [self rowAt:path];
    NSString *kind = row[@"kind"], *key = row[@"key"];
    [self.featureSearch resignFirstResponder];
    if (!DY778StyleRowEnabled(row)) return;
    if ([kind isEqual:@"relayModel"]) {
        NSString *model=row[@"title"];
        if ([self.relayEndpoint isEqual:DY778AIEndpoint(DY778String(@"aiComment.base"))] && [self.relayModels containsObject:model]) {
            DY778Set(@"aiComment.model",model);
            if (self.navigationController.viewControllers.count>1) [self.navigationController popViewControllerAnimated:YES];
            else [self refresh];
        }
        return;
    }
    if ([key isEqual:@"aiComment.balance"]) {
        if ([self.page isEqual:@"aiComment"]) [self requestRelayData];
        else DY778PresentController(self,DY778SettingsPageController(@"aiComment"));
        return;
    }
    if ([key isEqual:@"aiComment.refreshModels"]) { [self requestRelayData]; return; }
    if ([key isEqual:@"aiComment.toolbarReset"]) {
        DY778Set(@"aiComment.toolbarOrder",nil);
        DY778Set(@"aiComment.toolbarHidden",nil);
        [self refresh];
        return;
    }
    if ([kind isEqual:@"tabLabel"]) { [self editTabLabel:row]; return; }
    if ([key isEqual:@"tabLabels.refresh"]) { [self refresh]; return; }
    if ([kind isEqual:@"fansCheckinAnchor"]) {
        if (![self fansCheckinScopeCurrent]) { [self saveFansCheckinSelected:nil minutes:nil enabled:nil]; return; }
        NSMutableArray *selected = [NSMutableArray arrayWithArray:DY778FansCheckinSnapshot()[@"selected"] ?: @[]];
        if ([selected containsObject:key]) [selected removeObject:key]; else [selected addObject:key];
        [self saveFansCheckinSelected:selected minutes:nil enabled:nil]; return;
    }
    if ([key isEqual:@"fansCheckin.refreshRoster"]) { [self refreshFansCheckinRosterQuietly:NO]; return; }
    if ([key isEqual:@"fansCheckin.catchUp"]) {
        if (![self fansCheckinScopeCurrent]) { DY778ShowToast(@"fansCheckin", @"账号已变化，请重新进入签到设置", NO, NO); return; }
        DY778FansCheckinCatchUp(self.fansCheckinAccount, self.fansCheckinGeneration);
        return;
    }
    if ([key isEqual:@"fansCheckin.time"]) { [self editFansCheckinTime]; return; }
    if ([key isEqualToString:@"fansCheckin"]) { DY778PresentFansCheckin(self); return; }
    if ([key isEqual:@"quickSettings.reset"]) {
        NSDictionary *defaults=DY778DefaultValues();
        for (NSString *name in @[@"quickSettings.width",@"quickSettings.height",@"quickSettings.opacity",@"quickSettings.x",@"quickSettings.y"])
            DY778Set(name,defaults[name]);
        [self refresh]; return;
    }
    if ([key isEqualToString:@"quickSettings.preferences"]) { DY778PresentController(self,DY778QuickSettingsPreferencesController()); return; }
    if ([key isEqualToString:@"toast.preferences"]) { DY778PresentController(self,DY778ToastSettingsController()); return; }
    if ([key hasPrefix:@"aiComment."] && [kind isEqual:@"action"]) {
        if ([key isEqual:@"aiComment.iconReset"]) DY778SetButtonAsset(@"aiComment.icon",nil);
        else if ([key isEqual:@"aiComment.iconPhotos"] || [key isEqual:@"aiComment.iconFiles"])
            DY778ChooseButtonAsset(self,@"aiComment.icon",[key isEqual:@"aiComment.iconFiles"],^{ [self refresh]; });
        else DY778EditAICommentSetting(self,key,^{ [self refresh]; });
        return;
    }
    if ([key isEqual:@"commentSort.appearance"]) { DY778PresentCommentSortAppearanceEditor(self); return; }
    if ([key isEqual:@"cardIdentity.resetStyle"]) { for (NSString *name in @[@"backgroundColor",@"selectedColor",@"textColor",@"selectedTextColor",@"backgroundOpacity"]) { NSString *full=[@"liveTools.cardIdentity." stringByAppendingString:name]; DY778Set(full,DY778DefaultValues()[full]); } [self refresh]; return; }
    if ([key isEqual:@"playbackScale.reset"]) { for (NSString *name in @[@"right",@"nickname",@"caption"]) DY778Set([@"playbackScale." stringByAppendingString:name],@1); [self refresh]; return; }
    if ([key isEqual:@"tabLabels.reset"]) { DY778Set(@"tabLabels.rules",@{}); return; }
    if ([kind isEqualToString:@"commentSymbol"]) { [self editCommentSymbols:key.integerValue]; return; }
    if ([kind isEqualToString:@"commentPresetType"]) { DY778PresentCommentPresetTypePicker(self); return; }
    if ([key isEqual:@"liveLike.resetPace"]) { DY778Set(@"liveLike.interval",@.3); DY778Set(@"liveLike.pause",@1); DY778SuccessToast(@"已恢复推荐点赞节奏"); return; }
    if ([key isEqualToString:@"audioBoostStatus"]) { DY778ShowNotice(self,@"声音增强状态",DY778AudioBoostStatus()); return; }
    if ([key isEqualToString:@"editCommentSample"]) { [self editCommentSample]; return; }
    if ([key isEqualToString:@"addCommentSymbol"]) {
        [self editCommentSymbols:DY778CommentSymbolRules([DY778Preferences() objectForKey:@"comments.colorSymbols"]).count]; return;
    }
    if ([key isEqualToString:@"resetCommentSymbols"]) {
        DY778Set(@"comments.colorSymbols",DY778CommentDefaultSymbols());
        [self refresh]; DY778SuccessToast(@"已恢复六组默认蓝字符号"); return;
    }
    if ([key isEqual:@"liveAnalysisAppearance"]) { DY778PresentController(self,DY778LiveAnalysisAppearanceController()); return; }
    if ([key isEqual:@"liveAnalysis"]) { DY778PresentController(self,[[DY778SettingsViewController alloc] initWithPage:@"liveAnalysis"]); return; }
    if ([key isEqual:@"liveAnalysis.getVisitor"]) {
        DY778LAAcquireCredential(self,NO); return;
    }
    if ([key isEqual:@"liveAnalysis.clearVisitor"]) {
        DY778Confirm(self,@"清除分析 ttwid？", @"只删除直播分析的 ttwid 副本，不改变账号登录状态或隐身模式的设置。", @"清除",YES,^{ DY778LAClearCredential(NO); }); return;
    }
    if ([key isEqual:@"liveAnalysis.resetPosition"]) {
        for (NSString *k in @[@"liveAnalysis.entryPosition.portrait",@"liveAnalysis.entryPosition.landscape",
            @"liveAnalysis.popularityPosition.portrait",@"liveAnalysis.popularityPosition.landscape"]) [DY778Preferences() removeObjectForKey:k];
        [NSNotificationCenter.defaultCenter postNotificationName:DY778PreferencesChangedNotification object:nil userInfo:@{@"key":key}];
        DY778SuccessToast(@"已恢复直播榜单入口位置"); return;
    }
    if ([key isEqual:@"liveAnalysis.info"]) {
        DY778ShowNotice(self,@"人气与贡献",@"人气按榜单提供的精度显示。≈ 表示约数，100万+ 表示至少 100 万。\n\nPK 页面按主播展示观众及贡献来源，点按观众可查看已记录的礼物，按累计音浪排序。礼物明细按面板标出的开始时间累计收到的消息，断线期间可能缺少记录。房间贡献和已记录礼物会显示各自的来源标签。\n\n暂未收到 PK 数据时可查看在线观众贡献。部分明细需要登录后查看。"); return;
    }
    if ([key isEqual:@"backup.export"]) { DY778BackupExport(self); return; }
    if ([key isEqual:@"backup.import"]) { DY778BackupImport(self); return; }
    if ([key isEqual:@"backup.clear"]) { DY778BackupClear(self); return; }
    if ([kind isEqual:@"searchExternal"]) { [self openSearchExternal:row]; return; }
    if ([kind isEqual:@"link"]) {
        NSURL *url = [NSURL URLWithString:key];
        if (![@[@"https://github.com/jijiang2333/DY778", @"https://t.me/JiJiang_778"] containsObject:key]) return;
        [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL opened) {
            if (!opened) dispatch_async(dispatch_get_main_queue(), ^{ DY778Toast(@"暂时无法打开链接，请稍后重试"); });
        }]; return;
    }
    if ([key isEqualToString:@"radar"]) { DY778InstallRadar(); DY778RadarOpenSettings(self); return; }
    if ([key isEqualToString:@"displayStats"]) { DY778PresentController(self, DY778DisplayStatsController()); return; }
    if ([key isEqualToString:@"spark"]) { DY778PresentController(self, DY778SparkSettingsController()); return; }
    if ([key isEqualToString:@"listClear"]) { DY778PresentController(self, DY778ListClearSettingsController()); return; }
    if ([key isEqualToString:@"resetLiveClockPosition"]) { DY778ResetLiveClockPosition(); DY778SuccessToast(@"已恢复直播间时长的默认位置"); return; }
    if ([key isEqualToString:@"liveClockAppearance"]) { DY778PresentLiveClockStyle(self); return; }
    if ([key isEqualToString:@"fans.library"]) { DY778PresentController(self,DY778FansLibraryController()); return; }
    if ([key isEqualToString:@"fans.levelStyle"]) { DY778PresentFansLevelStyle(self); return; }
    if ([key isEqualToString:@"shareParser.hiddenTitles"]){DY778PresentController(self,DY778ShareTextEditorController(key));return;}
    if ([key isEqualToString:@"shareParser.endpoint"]){UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"自定义解析接口" message:@"留空停止解析普通作品；接口基址需以 url= 结尾，作品链接会自动编码附加。" preferredStyle:UIAlertControllerStyleAlert];[alert addTextFieldWithConfigurationHandler:^(UITextField *f){f.text=DY778String(key);f.placeholder=@"https://example/api?url=";f.autocorrectionType=UITextAutocorrectionTypeNo;f.keyboardType=UIKeyboardTypeURL;}];[alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];[alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction*a){NSString*v=[alert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];DY778Set(key,v);[self refresh];}]];[self presentViewController:alert animated:YES completion:nil];return;}
    if ([key isEqualToString:@"account.openSwitcher"]) { DY778PresentAccountSwitcher(self); return; }
    if ([key isEqualToString:@"liveEntries.resetPosition"]) { DY778ResetLiveEntryPositions(); DY778SuccessToast(@"已恢复悬浮入口位置"); return; }
    if ([kind isEqual:@"entryAppearance"]) {
        NSString *page=[@"liveEntries.appearance." stringByAppendingString:key];
        DY778PresentController(self,[[DY778SettingsViewController alloc] initWithPage:page]);
        return;
    }
    if ([key isEqual:@"liveEntries.pickIcon"] || [key isEqual:@"liveEntries.pickFile"] || [key isEqual:@"liveEntries.resetAppearance"]) {
        NSString *identifier=[self liveEntryAppearanceItem][@"key"];
        if (!identifier.length) return;
        if ([key isEqual:@"liveEntries.pickIcon"]) [self pickLiveEntryIcon:identifier];
        else if ([key isEqual:@"liveEntries.pickFile"]) [self pickLiveEntryIcon:identifier fromFiles:YES];
        else {
            self.entryIconSelection++;
            self.entryIconLoading=NO;
            NSString *old=DY778String(DY778LiveEntryIconKey(identifier));
            DY778Set(DY778LiveEntryIconKey(identifier),nil);
            DY778DiscardLiveEntryAsset(old);
            DY778Set(DY778LiveEntryTransparentKey(identifier),@NO);
            DY778Set(DY778LiveEntryHideTextKey(identifier),@NO);
            DY778Set(DY778LiveEntryScaleKey(identifier),@1);
            [self refresh];
        }
        return;
    }
    if ([key isEqualToString:@"resetLivePreviewPosition"]) { DY778ResetLivePreviewPosition(); DY778SuccessToast(@"已恢复各页面直播卡片的默认位置"); return; }
    if ([kind isEqualToString:@"nav"]) { DY778PresentController(self, DY778SettingsPageController(key)); return; }
    if ([kind isEqualToString:@"number"]) { [self editNumber:row]; return; }
    if ([kind isEqualToString:@"choice"]) {
        UIAlertController *sheet = [UIAlertController alertControllerWithTitle:row[@"title"] message:nil preferredStyle:UIAlertControllerStyleActionSheet];
        sheet.overrideUserInterfaceStyle = DY778InterfaceStyle(); sheet.view.tintColor = DY778Accent();
        NSArray *values = row[@"values"], *labels = row[@"labels"];
        __weak UIAlertController *weakSheet=sheet;
        __weak typeof(self) weakSelf=self;
        for (NSUInteger i = 0; i < values.count; i++) {
            NSString *title = [[DY778Preferences() objectForKey:key] isEqual:values[i]] ? [labels[i] stringByAppendingString:@"  ✓"] : labels[i];
            [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
                if (!DY778StyleRowEnabled(row)) return;
                if ([key isEqual:@"playback.audioBoost"] && [values[i] integerValue]==-1) {
                    DY778AfterAlertDismissal(weakSheet, ^{
                        typeof(self) page=weakSelf;
                        if (page.viewIfLoaded.window && !page.presentedViewController &&
                            (!page.navigationController || page.navigationController.visibleViewController==page))
                            [page editNumber:row];
                    });
                } else DY778Set(key,values[i]);
            }]];
        }
        [sheet addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
        sheet.popoverPresentationController.sourceView = [tableView cellForRowAtIndexPath:path];
        sheet.popoverPresentationController.sourceRect = [tableView cellForRowAtIndexPath:path].bounds;
        [self presentViewController:sheet animated:YES completion:nil]; return;
    }
    if ([kind isEqualToString:@"color"]) {
        self.colorKey = key; UIColorPickerViewController *picker = [UIColorPickerViewController new];
        picker.supportsAlpha = NO; picker.selectedColor = DY778ColorFromHex(DY778String(key), DY778Accent()); picker.delegate = self;
        picker.title = row[@"title"]; picker.overrideUserInterfaceStyle = DY778InterfaceStyle();
        [self presentViewController:picker animated:YES completion:nil]; return;
    }
    if ([key isEqualToString:@"editArchive"]) { DY778PresentEditHistory(self, nil, nil); return; }
    if ([key isEqualToString:@"clearEdits"]) { DY778Confirm(self, @"清空当前账号的编辑历史？", @"将删除原文和全部已留存编辑版本，无法恢复。", @"清空历史", YES, ^{ DY778ClearEditHistory(); }); return; }
    if ([key isEqualToString:@"archive"]) { DY778PresentRecallArchive(self, nil); return; }
    if ([@[@"recall.badgeText", @"edit.badgeText"] containsObject:key]) { [self editMarker:key]; return; }
    if ([key isEqualToString:@"customPlaybackRate"]) { [self editPlaybackRate:@"playback.longPressRate"]; return; }
    if ([key isEqualToString:@"customDefaultPlaybackRate"]) { [self editPlaybackRate:@"playback.defaultRate"]; return; }
    if ([key isEqualToString:@"purify.editAuthors"]) { [self editPurifyList:@"purify.authors"]; return; }
    if ([key isEqualToString:@"purify.editKeywords"]) { [self editPurifyList:@"purify.keywords"]; return; }
    if ([key isEqualToString:@"customCacheHours"]) { [self editNumber:DY778Row(@"自定义小时数", @"", @"number", @"cache.maxAgeHours", @"clock")]; return; }
    if ([key isEqualToString:@"cleanHostCache"]) { [self cleanHostCache]; return; }
    if ([key isEqualToString:@"luckyHistory"]) { DY778PresentLuckyHistory(self); return; }
    if ([key isEqualToString:@"redEnvelopeHistory"]) { DY778PresentRedEnvelopeHistory(self); return; }
    if ([key isEqualToString:@"superLuckyHistory"]) { DY778PresentSuperLuckyHistory(self); return; }
    if ([key isEqualToString:@"resetSuperLuckyPosition"]) {
        for (NSString *positionKey in @[@"superLucky.entryPosition.portrait", @"superLucky.entryPosition.landscape"])
            [DY778Preferences() removeObjectForKey:positionKey];
        [NSNotificationCenter.defaultCenter postNotificationName:DY778PreferencesChangedNotification object:nil userInfo:@{@"key": @"superLucky.entryPosition"}];
        DY778SuccessToast(@"已恢复超级福袋入口位置"); return;
    }
    if ([key isEqualToString:@"resetRedEnvelopePosition"]) {
        for (NSString *positionKey in @[@"redEnvelope.entryPosition.portrait", @"redEnvelope.entryPosition.landscape", @"redEnvelope.cardX", @"redEnvelope.cardY"])
            [DY778Preferences() removeObjectForKey:positionKey];
        [NSNotificationCenter.defaultCenter postNotificationName:DY778PreferencesChangedNotification object:nil userInfo:@{@"key": @"redEnvelope.entryPosition"}];
        DY778SuccessToast(@"已恢复红包悬浮入口的默认位置"); return;
    }
    if ([key isEqualToString:@"notificationStatus"]) { DY778ShowRecallNotificationStatus(self); return; }
    if ([key isEqualToString:@"storageStats"]) {
        __weak typeof(self) weakSelf = self;
        DY778RecallStorageStatistics(^(NSDictionary *statistics) {
            if (!weakSelf.view.window) return;
            if (![statistics[@"account"] isEqual:DY778CurrentAccountID()]) return;
            DY778ShowNotice(weakSelf, @"当前账号的撤回记录", [NSString stringWithFormat:@"已撤回记录：%@ 条\n涉及会话：%@ 个", statistics[@"records"], statistics[@"conversations"]]);
        }); return;
    }
    if ([key isEqualToString:@"clearArchive"]) {
        DY778Confirm(self, @"清空当前账号的消息记录？", @"已保存的撤回记录将被删除。其他账号的记录不会受到影响。此操作无法恢复。", @"清空记录", YES, ^{
            DY778ClearRecallArchive(); [self refresh];
        }); return;
    }
    if ([key isEqualToString:@"customFormat"]) { [self editFormat]; return; }
    if ([key isEqualToString:@"editGuestTTWID"]) { [self editGuestTTWID]; return; }
    if ([key isEqualToString:@"fetchGuestTTWID"]) { DY778PresentGuestBrowser(self); return; }
    if ([key isEqualToString:@"liveCardAppearance"]) { DY778PresentLiveAppearanceEditor(self); return; }
    if ([key isEqualToString:@"usageNotice"]) { DY778PresentUsageNotice(self, nil); return; }
    if ([key isEqualToString:@"help"]) { DY778PresentHelp(self); return; }
    if ([key isEqualToString:@"reset"]) DY778Confirm(self, @"恢复默认设置？", @"各项增强功能将关闭，样式恢复默认。已保存的撤回记录和编辑历史继续保留。", @"恢复默认", YES, ^{
        DY778ResetSettings(); DY778SuccessToast(@"已恢复默认设置");
    });
}
- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)viewController {
    CGFloat r, g, b, a;
    if (![viewController.selectedColor getRed:&r green:&g blue:&b alpha:&a]) return;
    NSString *hex = [NSString stringWithFormat:@"#%02X%02X%02X", (int)round(r*255), (int)round(g*255), (int)round(b*255)];
    DY778Set(self.colorKey, hex);
}
- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController { [self refresh]; }
- (void)editFormat {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"自定义时间格式" message:@"" preferredStyle:UIAlertControllerStyleAlert];
    alert.overrideUserInterfaceStyle = DY778InterfaceStyle(); alert.view.tintColor = DY778Accent(); self.formatAlert = alert;
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.text = DY778String(@"time.format"); field.placeholder = @"HH:mm:ss"; field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone; field.clearButtonMode = UITextFieldViewModeWhileEditing;
        field.accessibilityLabel = @"时间格式";
        [field addTarget:self action:@selector(formatChanged:) forControlEvents:UIControlEventEditingChanged];
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        NSString *format = weakSelf.formatAlert.textFields.firstObject.text;
        if (format.length && format.length <= 64) DY778Set(@"time.format", format);
    }]];
    [self formatChanged:alert.textFields.firstObject];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)formatChanged:(UITextField *)field {
    NSString *format = field.text ?: @""; BOOL valid = format.length > 0 && format.length <= 64;
    NSString *sample = @"请输入 1–64 个字符";
    if (valid) {
        @try {
            NSDateFormatter *formatter = [NSDateFormatter new]; formatter.locale = [NSLocale localeWithLocaleIdentifier:@"zh_CN"];
            formatter.dateFormat = format; sample = [formatter stringFromDate:NSDate.date] ?: @""; valid = sample.length > 0 && sample.length < 160;
        } @catch (__unused NSException *exception) { valid = NO; sample = @"暂不支持这个格式"; }
    }
    self.formatAlert.message = [NSString stringWithFormat:@"预览：%@\nHH = 小时 · mm = 分钟 · ss = 秒\nMM = 月份 · dd = 日期", sample];
    self.formatAlert.actions.lastObject.enabled = valid;
}
@end
UIViewController *DY778SettingsController(void) { return [[DY778SettingsViewController alloc] initWithPage:@"home"]; }
@interface DY778CommentToolbarEditor : DY778SettingsViewController
@end
@implementation DY778CommentToolbarEditor
- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.allowsSelectionDuringEditing=YES;
    [self.tableView setEditing:YES animated:NO];
}
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)path {
    return path.section<2;
}
- (UITableViewCellEditingStyle)tableView:(UITableView *)tableView editingStyleForRowAtIndexPath:(NSIndexPath *)path {
    if (path.section==0) return UITableViewCellEditingStyleDelete;
    if (path.section==1) return UITableViewCellEditingStyleInsert;
    return UITableViewCellEditingStyleNone;
}
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)path {
    NSString *item=[self rowAt:path][@"key"];
    NSMutableArray *hidden=[DY778CommentToolbarHidden() mutableCopy];
    if (path.section==0 && style==UITableViewCellEditingStyleDelete && ![hidden containsObject:item]) [hidden addObject:item];
    else if (path.section==1 && style==UITableViewCellEditingStyleInsert) [hidden removeObject:item];
    else return;
    DY778Set(@"aiComment.toolbarHidden",hidden);
    [self refresh];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)path {
    if (path.section<2) {
        [self tableView:tableView commitEditingStyle:[self tableView:tableView editingStyleForRowAtIndexPath:path] forRowAtIndexPath:path];
    } else [super tableView:tableView didSelectRowAtIndexPath:path];
}
- (BOOL)tableView:(UITableView *)tableView canMoveRowAtIndexPath:(NSIndexPath *)path {
    return path.section==0;
}
- (NSIndexPath *)tableView:(UITableView *)tableView targetIndexPathForMoveFromRowAtIndexPath:(NSIndexPath *)source toProposedIndexPath:(NSIndexPath *)target {
    if (target.section==0) return target;
    return [NSIndexPath indexPathForRow:MAX(0,[tableView numberOfRowsInSection:0]-1) inSection:0];
}
- (void)tableView:(UITableView *)tableView moveRowAtIndexPath:(NSIndexPath *)source toIndexPath:(NSIndexPath *)target {
    if (source.section!=0 || target.section!=0 || source.row==target.row) return;
    NSArray *rows=self.sections.firstObject[@"rows"];
    NSMutableArray *order=[DY778CommentToolbarOrder() mutableCopy];
    NSArray *hidden=DY778CommentToolbarHidden();
    NSMutableArray *visible=[order mutableCopy];
    [visible removeObjectsInArray:hidden];
    if (![visible isEqualToArray:[rows valueForKey:@"key"]] || (NSUInteger)source.row>=visible.count || (NSUInteger)target.row>=visible.count) {
        [self refresh];
        return;
    }
    NSString *item=visible[source.row];
    [visible removeObjectAtIndex:source.row];
    [visible insertObject:item atIndex:target.row];
    NSUInteger next=0;
    for (NSUInteger index=0; index<order.count; index++) {
        if (![hidden containsObject:order[index]]) order[index]=visible[next++];
    }
    DY778Set(@"aiComment.toolbarOrder",order);
    [self buildSections];
}
@end

UIViewController *DY778SettingsPageController(NSString *page) {
    if ([page isEqual:@"aiComment.toolbar"]) return [[DY778CommentToolbarEditor alloc] initWithPage:page];
    return [[DY778SettingsViewController alloc] initWithPage:page ?: @"home"];
}

static UIImage *DY778EntryIcon(void) {
    static UIImage *icon; static dispatch_once_t once;
    dispatch_once(&once, ^{
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(24, 24)];
        icon = [[renderer imageWithActions:^(__unused UIGraphicsImageRendererContext *context) {
            [UIColor.blackColor setStroke];
            UIBezierPath *outline = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(2, 2, 20, 20) cornerRadius:5]; outline.lineWidth = 1.6; [outline stroke];
            for (NSUInteger i = 0; i < 3; i++) {
                CGFloat y = 7 + i * 5, x = i == 1 ? 15 : 9;
                UIBezierPath *line = [UIBezierPath bezierPath]; line.lineWidth = 1.5; line.lineCapStyle = kCGLineCapRound;
                [line moveToPoint:CGPointMake(6, y)]; [line addLineToPoint:CGPointMake(x - 2, y)];
                [line moveToPoint:CGPointMake(x + 2, y)]; [line addLineToPoint:CGPointMake(18, y)]; [line stroke];
                UIBezierPath *knob = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(x - 2, y - 2, 4, 4)]; knob.lineWidth = 1.5; [knob stroke];
            }
        }] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }); return icon;
}
static void (*DY778OriginalSettingIconUpdate)(id, SEL);
static void DY778SettingIconUpdate(id cell, SEL selector) {
    DY778OriginalSettingIconUpdate(cell, selector);
    if (![DY778Read(DY778Read(cell, @"itemModel"), @"identifier") isEqual:@"DY778.Settings"]) return;
    UIImageView *view = DY778Read(cell, @"iconImageView");
    if ([view isKindOfClass:UIImageView.class]) {
        view.image = DY778EntryIcon(); view.hidden = NO; view.alpha = 1; view.contentMode = UIViewContentModeScaleAspectFit;
        UILabel *title = DY778Read(cell, @"titleLabel");
        UITraitCollection *traits = [cell traitCollection];
        UIColor *textColor = [title isKindOfClass:UILabel.class] ? [title.textColor resolvedColorWithTraitCollection:traits] : [UIColor.labelColor resolvedColorWithTraitCollection:traits];
        CGFloat r=0,g=0,b=0,a=1; [textColor getRed:&r green:&g blue:&b alpha:&a];
        view.tintColor = r * .2126 + g * .7152 + b * .0722 > .5 ? UIColor.whiteColor : UIColor.blackColor;
    }
}
static IMP DY778OriginalSections;
static id DY778SettingsSections(id owner, SEL selector) {
    id value = ((id (*)(id, SEL))DY778OriginalSections)(owner, selector);
    if (![value isKindOfClass:NSArray.class]) return value;
    BOOL hasAccountSection = NO;
    for (id section in value) {
        if ([DY778Read(section, @"sectionHeaderTitle") isEqual:@"账号"]) hasAccountSection = YES;
        id items = DY778Read(section, @"itemArray"); if (![items isKindOfClass:NSArray.class]) continue;
        for (id item in items) if ([DY778Read(item, @"identifier") isEqual:@"DY778.Settings"]) return DY778StorageSections(owner,value);
    }
    Class settings = NSClassFromString(@"AWESettingsTableViewController");
    id controller = DY778Read(owner, @"controllerDelegate");
    if (!DY778SettingsIsMainPage(hasAccountSection, settings && [controller isKindOfClass:settings],
                                [DY778Read(controller, @"onSearchStatus") boolValue])) return value;
    Class itemClass = NSClassFromString(@"AWESettingItemModel"), sectionClass = NSClassFromString(@"AWESettingSectionModel");
    if (!itemClass || !sectionClass) return value;
    id item = [itemClass new]; __weak id weakOwner = owner;
    BOOL valid = DY778Write(item, @"identifier", @"DY778.Settings");
    valid &= DY778Write(item, @"title", @"DY778");
    DY778Write(item, @"detail", DY778Version);
    valid &= DY778Write(item, @"cellType", @26); valid &= DY778Write(item, @"isEnable", @YES);
    valid &= DY778Write(item, @"cellTappedBlock", ^{
        UIViewController *top = DY778TopController();
        if ([top isKindOfClass:DY778SettingsViewController.class]) return;
        id delegate = DY778Read(weakOwner, @"controllerDelegate");
        UIViewController *source = [delegate isKindOfClass:UIViewController.class] ? delegate : nil;
        if (!source.isViewLoaded || !source.view.window) source = top;
        DY778PresentController(source, DY778SettingsController());
    });
    DY778Write(item, @"type", @0); DY778Write(item, @"colorStyle", @2);
    UIImage *entryIcon = DY778EntryIcon();
    if (entryIcon) { DY778Write(item, @"specificIconImage", entryIcon); DY778Write(item, @"svgIconImageName", nil); }
    id section = [sectionClass new]; valid &= DY778Write(section, @"itemArray", @[item]);
    DY778Write(section, @"sectionHeaderHeight", @16); DY778Write(section, @"type", @0);
    if (!valid) return value;
    NSMutableArray *result = [value mutableCopy]; [result insertObject:section atIndex:0]; return DY778StorageSections(owner,result);
}
void DY778InstallSettingsHook(void) {
    if (!DY778OriginalSettingIconUpdate) {
        Class cell = NSClassFromString(@"AWESettingsTableViewCell"); SEL update = NSSelectorFromString(@"updateSubviews");
        Method method = class_getInstanceMethod(cell, update); char result[8] = {0}; if (method) method_getReturnType(method, result, sizeof(result));
        DY778RecordHook(@"设置页 · 黑白入口图标", method && method_getNumberOfArguments(method) == 2 && result[0] == 'v' && DY778Hook(cell, update, (IMP)DY778SettingIconUpdate, (IMP *)&DY778OriginalSettingIconUpdate));
    }
    static BOOL installed; if (installed) return;
    Class cls = NSClassFromString(@"AWESettingsViewModel"); SEL selector = NSSelectorFromString(@"sectionDataArray");
    Method method = class_getInstanceMethod(cls, selector);
    if (method) {
        NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
        if (signature.numberOfArguments == 2 && signature.methodReturnType[0] == '@')
            installed = DY778Hook(cls, selector, (IMP)DY778SettingsSections, &DY778OriginalSections);
    }
    DY778RecordHook(@"设置页 · DY778入口", installed);
}

#import "Panel.h"
#import "Config.h"
#import "DadaAuth.h"
#import "ThemeManager.h"

@interface ZynexxPanelWindow : UIWindow
@property (nonatomic, weak) UIView *containerView;
@end

@implementation ZynexxPanelWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (!self.containerView || !CGRectContainsPoint(self.containerView.frame, point)) return nil;
    return [super hitTest:point withEvent:event];
}
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (!self.containerView) return NO;
    return CGRectContainsPoint(self.containerView.frame, point);
}
@end

static NSArray<NSString *> *ZYPanelTabs(void) {
    return @[@"Aimbot", @"Visuals", @"Music", @"Settings"];
}

static NSArray<UIColor *> *ZYAccentPalette(void) {
    return @[
        [ThemeManager colorWithHex:@"#FF3B5C"],
        [ThemeManager colorWithHex:@"#00E5FF"],
        [ThemeManager colorWithHex:@"#22FF88"],
        [ThemeManager colorWithHex:@"#8B5CF6"],
        [ThemeManager colorWithHex:@"#FF9500"]
    ];
}

@interface Panel () <UIScrollViewDelegate>
@property (nonatomic, strong) ZynexxPanelWindow *window;
@property (nonatomic, strong) UIView *containerView;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *hideBtn;
@property (nonatomic, strong) UIView *sidebarView;
@property (nonatomic, strong) NSMutableArray<UIButton *> *tabButtons;
@property (nonatomic, strong) UIScrollView *contentScrollView;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *toggleState;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSString *> *swatchColors;
@property (nonatomic, strong) NSMutableArray<UIButton *> *accentCircles;
@property (nonatomic, strong) UILabel *countdownLabel;
@property (nonatomic, strong) UILabel *expiryLabel;
@property (nonatomic, strong) UILabel *licenseKeyLabel;
@property (nonatomic, strong) UIButton *clipboardButton;
@property (nonatomic, strong) UILabel *toastLabel;
@property (nonatomic, strong) NSTimer *countdownTimer;
@property (nonatomic, assign) NSInteger currentTab;
@end

@implementation Panel

+ (instancetype)sharedInstance {
    static Panel *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        inst = [[self alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _currentTab = 0;
        _tabButtons = [NSMutableArray array];
        _accentCircles = [NSMutableArray array];
        _toggleState = [NSMutableDictionary dictionary];
        [self loadToggleState];
        [self loadSwatches];
        [self buildUI];
        [self restoreSavedPosition];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(themeChanged)
                                                     name:ZynexxThemeChangedNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [self.countdownTimer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)loadToggleState {
    NSDictionary *defaults = @{
        @"silentAim": @(gCfg.silentAim), @"autoFire": @(gCfg.autoFire),
        @"coverHack": @(gCfg.coverHack), @"aimKill": @(gCfg.aimKill),
        @"teleport": @(gCfg.teleport), @"enemyEsp": @(gCfg.enemyEsp),
        @"line": @(gCfg.line), @"box": @(gCfg.box), @"health": @(gCfg.health),
        @"nickname": @(gCfg.nickname), @"distance": @(gCfg.distance),
        @"skeleton": @(gCfg.skeleton), @"nearbyCount": @(gCfg.nearbyCount),
        @"locationEsp": @(gCfg.locationEsp), @"wallHack": @(gCfg.wallHack),
        @"musicEnabled": @(gCfg.musicEnabled), @"soundEffects": @(gCfg.soundEffects),
        @"customTrack": @(gCfg.customTrack)
    };
    [self.toggleState addEntriesFromDictionary:defaults];
}

- (void)syncConfig {
    gCfg.silentAim = [self.toggleState[@"silentAim"] boolValue];
    gCfg.autoFire = [self.toggleState[@"autoFire"] boolValue];
    gCfg.coverHack = [self.toggleState[@"coverHack"] boolValue];
    gCfg.aimKill = [self.toggleState[@"aimKill"] boolValue];
    gCfg.teleport = [self.toggleState[@"teleport"] boolValue];
    gCfg.enemyEsp = [self.toggleState[@"enemyEsp"] boolValue];
    gCfg.line = [self.toggleState[@"line"] boolValue];
    gCfg.box = [self.toggleState[@"box"] boolValue];
    gCfg.health = [self.toggleState[@"health"] boolValue];
    gCfg.nickname = [self.toggleState[@"nickname"] boolValue];
    gCfg.distance = [self.toggleState[@"distance"] boolValue];
    gCfg.skeleton = [self.toggleState[@"skeleton"] boolValue];
    gCfg.nearbyCount = [self.toggleState[@"nearbyCount"] boolValue];
    gCfg.locationEsp = [self.toggleState[@"locationEsp"] boolValue];
    gCfg.wallHack = [self.toggleState[@"wallHack"] boolValue];
    gCfg.musicEnabled = [self.toggleState[@"musicEnabled"] boolValue];
    gCfg.soundEffects = [self.toggleState[@"soundEffects"] boolValue];
    gCfg.customTrack = [self.toggleState[@"customTrack"] boolValue];
}

- (void)loadSwatches {
    NSDictionary *saved = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"zynexxSwatches"];
    NSMutableDictionary *sw = [NSMutableDictionary dictionaryWithDictionary:@{
        @"line1": @"#FF3B5C", @"line2": @"#FFFFFF",
        @"box1": @"#FF3B5C", @"box2": @"#FFFFFF",
        @"skeleton1": @"#FF3B5C", @"skeleton2": @"#FFFFFF",
        @"text": @"#FFFFFF"
    }];
    if ([saved isKindOfClass:[NSDictionary class]]) {
        [sw addEntriesFromDictionary:saved];
    }
    self.swatchColors = sw;
}

- (void)saveSwatches {
    [[NSUserDefaults standardUserDefaults] setObject:self.swatchColors forKey:@"zynexxSwatches"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)buildUI {
    ThemeManager *theme = [ThemeManager sharedInstance];
    ZynexxPanelWindow *win = [[ZynexxPanelWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    win.windowLevel = UIWindowLevelAlert + 100;
    win.backgroundColor = [UIColor clearColor];
    win.hidden = YES;
    ZynexxConfigureWindow(win);

    UIView *root = [[UIView alloc] initWithFrame:win.bounds];
    root.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    root.backgroundColor = [UIColor clearColor];
    UIViewController *vc = [[UIViewController alloc] init];
    vc.view = root;
    [win setRootViewController:vc];

    CGFloat screenW = win.bounds.size.width;
    CGFloat screenH = win.bounds.size.height;
    CGFloat cw = MIN(340, screenW - 40);
    CGFloat ch = MIN(420, screenH - 60);

    UIView *container = [[UIView alloc] initWithFrame:CGRectMake((screenW - cw) / 2, (screenH - ch) / 2, cw, ch)];
    container.backgroundColor = theme.bg;
    container.layer.cornerRadius = 14;
    container.layer.borderWidth = 1.0;
    container.layer.borderColor = theme.accent.CGColor;
    container.clipsToBounds = YES;
    container.userInteractionEnabled = YES;
    container.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [root addSubview:container];
    self.containerView = container;
    win.containerView = container;

    // Header (draggable)
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cw, 44)];
    header.backgroundColor = [UIColor colorWithRed:0.055 green:0.055 blue:0.09 alpha:1.0];
    header.userInteractionEnabled = YES;
    [container addSubview:header];
    self.headerView = header;

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, cw - 56, 44)];
    self.titleLabel.text = @"ZYNEXX PREMIUM V3";
    self.titleLabel.textColor = theme.textColor;
    self.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [header addSubview:self.titleLabel];

    self.hideBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.hideBtn.frame = CGRectMake(cw - 44, 0, 40, 44);
    self.hideBtn.tintColor = theme.accent;
    [self.hideBtn setTitle:@"✕" forState:UIControlStateNormal];
    [self.hideBtn setTitleColor:theme.accent forState:UIControlStateNormal];
    self.hideBtn.titleLabel.font = [UIFont boldSystemFontOfSize:18];
    [self.hideBtn addTarget:self action:@selector(hideTapped) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:self.hideBtn];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [header addGestureRecognizer:pan];

    // Sidebar
    UIView *sidebar = [[UIView alloc] initWithFrame:CGRectMake(0, 44, 80, ch - 44)];
    sidebar.backgroundColor = theme.sidebarBg;
    [container addSubview:sidebar];
    self.sidebarView = sidebar;

    NSArray<NSString *> *tabs = ZYPanelTabs();
    for (NSInteger i = 0; i < tabs.count; i++) {
        UIButton *tab = [UIButton buttonWithType:UIButtonTypeSystem];
        tab.frame = CGRectMake(0, i * 52, 80, 52);
        [tab setTitle:tabs[i] forState:UIControlStateNormal];
        tab.titleLabel.font = [UIFont boldSystemFontOfSize:11];
        tab.tag = i;
        [tab addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [sidebar addSubview:tab];
        [self.tabButtons addObject:tab];
    }

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(80, 44, cw - 80, ch - 44)];
    scroll.backgroundColor = [UIColor clearColor];
    scroll.showsVerticalScrollIndicator = YES;
    scroll.alwaysBounceVertical = YES;
    [container addSubview:scroll];
    self.contentScrollView = scroll;

    self.toastLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, ch - 34, cw, 26)];
    self.toastLabel.text = @"";
    self.toastLabel.textColor = [UIColor whiteColor];
    self.toastLabel.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.75];
    self.toastLabel.font = [UIFont boldSystemFontOfSize:12];
    self.toastLabel.textAlignment = NSTextAlignmentCenter;
    self.toastLabel.alpha = 0;
    self.toastLabel.hidden = YES;
    [container addSubview:self.toastLabel];

    self.window = win;
    [self renderTabs];
    [self renderContent];
}

- (void)show {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self restoreSavedPosition];
        ZynexxConfigureWindow(self.window);
        self.window.hidden = NO;
        [self renderContent];
        [self startCountdown];
    });
}

- (void)hide {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.countdownTimer invalidate];
        self.countdownTimer = nil;
        self.window.hidden = YES;
    });
}

- (void)hideTapped {
    self.window.hidden = YES;
}

- (void)tabTapped:(UIButton *)sender {
    self.currentTab = sender.tag;
    [self renderTabs];
    [self renderContent];
}

- (void)renderTabs {
    ThemeManager *theme = [ThemeManager sharedInstance];
    for (UIButton *tab in self.tabButtons) {
        BOOL selected = tab.tag == self.currentTab;
        [tab setBackgroundColor:selected ? [theme.accent colorWithAlphaComponent:0.20] : [UIColor clearColor]];
        [tab setTitleColor:selected ? theme.textColor : theme.secondary forState:UIControlStateNormal];
    }
}

- (void)renderContent {
    UIScrollView *scroll = self.contentScrollView;
    CGFloat offsetY = scroll.contentOffset.y;
    for (UIView *sub in scroll.subviews) [sub removeFromSuperview];

    CGFloat width = scroll.bounds.size.width;
    CGFloat y = 12;
    switch (self.currentTab) {
        case 0: y = [self renderAimbot:width y:y]; break;
        case 1: y = [self renderVisuals:width y:y]; break;
        case 2: y = [self renderMusic:width y:y]; break;
        default: y = [self renderSettings:width y:y]; break;
    }
    scroll.contentSize = CGSizeMake(width, y + 16);
    scroll.contentOffset = CGPointMake(0, MIN(offsetY, MAX(0, scroll.contentSize.height - scroll.bounds.size.height)));
    [self themeChangedChromeOnly];
}

#pragma mark - Row builders

- (UILabel *)sectionLabel:(NSString *)text y:(CGFloat)y width:(CGFloat)width {
    ThemeManager *theme = [ThemeManager sharedInstance];
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(12, y, width - 24, 20)];
    lbl.text = text;
    lbl.textColor = theme.secondary;
    lbl.font = [UIFont boldSystemFontOfSize:10];
    [self.contentScrollView addSubview:lbl];
    return lbl;
}

- (CGFloat)addCheckbox:(NSString *)title key:(NSString *)key y:(CGFloat)y width:(CGFloat)width {
    ThemeManager *theme = [ThemeManager sharedInstance];
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, width, 36)];
    [self.contentScrollView addSubview:row];

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, width - 56, 36)];
    label.text = title;
    label.textColor = theme.textColor;
    label.font = [UIFont systemFontOfSize:12];
    [row addSubview:label];

    BOOL on = [self.toggleState[key] boolValue];
    UIButton *box = [UIButton buttonWithType:UIButtonTypeSystem];
    box.frame = CGRectMake(width - 40, 8, 26, 26);
    box.tintColor = on ? theme.checkOn : theme.checkOff;
    [box setImage:[UIImage systemImageNamed:on ? @"checkmark.square.fill" : @"square"]
         forState:UIControlStateNormal];
    box.accessibilityIdentifier = key;
    [box addTarget:self action:@selector(checkboxTapped:) forControlEvents:UIControlEventTouchUpInside];
    [row addSubview:box];
    return y + 36;
}

- (void)checkboxTapped:(UIButton *)sender {
    NSString *key = sender.accessibilityIdentifier;
    if (key.length == 0) return;
    BOOL next = ![self.toggleState[key] boolValue];
    self.toggleState[key] = @(next);
    [self syncConfig];
    ThemeManager *theme = [ThemeManager sharedInstance];
    [sender setImage:[UIImage systemImageNamed:next ? @"checkmark.square.fill" : @"square"]
            forState:UIControlStateNormal];
    sender.tintColor = next ? theme.checkOn : theme.checkOff;
}

- (CGFloat)addSlider:(NSString *)title
                 key:(NSString *)key
                 min:(float)min
                 max:(float)max
                 def:(float)def
                   y:(CGFloat)y
               width:(CGFloat)width {
    ThemeManager *theme = [ThemeManager sharedInstance];
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, width, 54)];
    [self.contentScrollView addSubview:row];

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(12, 2, width - 80, 18)];
    label.text = title;
    label.textColor = theme.textColor;
    label.font = [UIFont systemFontOfSize:11];
    [row addSubview:label];

    float val = def;
    if ([key isEqualToString:@"aimFov"]) val = gCfg.aimFov;
    else if ([key isEqualToString:@"aimSpeed"]) val = gCfg.aimSpeed;
    else if ([key isEqualToString:@"skeletonThickness"]) val = gCfg.skeletonThickness;
    else if ([key isEqualToString:@"musicVolume"]) val = gCfg.musicVolume;
    else if ([key isEqualToString:@"sfxVolume"]) val = gCfg.sfxVolume;

    UILabel *valLabel = [[UILabel alloc] initWithFrame:CGRectMake(width - 64, 2, 52, 18)];
    valLabel.text = [NSString stringWithFormat:@"%.0f", val];
    valLabel.textColor = theme.accent;
    valLabel.font = [UIFont boldSystemFontOfSize:11];
    valLabel.textAlignment = NSTextAlignmentRight;
    valLabel.tag = 99;
    [row addSubview:valLabel];

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(12, 24, width - 24, 26)];
    slider.minimumValue = min;
    slider.maximumValue = max;
    slider.value = val;
    slider.minimumTrackTintColor = theme.accent;
    slider.maximumTrackTintColor = [ThemeManager colorWithHex:@"#333333"];
    slider.thumbTintColor = theme.accent;
    slider.accessibilityIdentifier = key;
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:slider];
    return y + 54;
}

- (void)sliderChanged:(UISlider *)slider {
    NSString *key = slider.accessibilityIdentifier;
    float v = slider.value;
    if ([key isEqualToString:@"aimFov"]) gCfg.aimFov = v;
    else if ([key isEqualToString:@"aimSpeed"]) gCfg.aimSpeed = v;
    else if ([key isEqualToString:@"skeletonThickness"]) gCfg.skeletonThickness = v;
    else if ([key isEqualToString:@"musicVolume"]) gCfg.musicVolume = v;
    else if ([key isEqualToString:@"sfxVolume"]) gCfg.sfxVolume = v;
    for (UIView *sub in slider.superview.subviews) {
        if ([sub isKindOfClass:[UILabel class]] && sub.tag == 99) {
            ((UILabel *)sub).text = [NSString stringWithFormat:@"%.0f", v];
        }
    }
}

- (CGFloat)swatchRow:(NSString *)title
                key1:(NSString *)key1
                key2:(NSString *)key2
                   y:(CGFloat)y
               width:(CGFloat)width {
    ThemeManager *theme = [ThemeManager sharedInstance];
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, width, 34)];
    [self.contentScrollView addSubview:row];

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, width - 80, 34)];
    label.text = [NSString stringWithFormat:@"%@ +2", title];
    label.textColor = theme.textColor;
    label.font = [UIFont systemFontOfSize:11];
    [row addSubview:label];

    NSArray<NSString *> *keys = key2 ? @[key1, key2] : @[key1];
    for (NSInteger i = 0; i < keys.count; i++) {
        UIButton *dot = [UIButton buttonWithType:UIButtonTypeCustom];
        dot.frame = CGRectMake(width - 62 + i * 24, 9, 20, 20);
        dot.layer.cornerRadius = 10;
        dot.layer.borderWidth = 1.0;
        dot.layer.borderColor = theme.secondary.CGColor;
        dot.backgroundColor = [ThemeManager colorWithHex:self.swatchColors[keys[i]]] ?: theme.accent;
        dot.accessibilityIdentifier = keys[i];
        [dot addTarget:self action:@selector(swatchTapped:) forControlEvents:UIControlEventTouchUpInside];
        [row addSubview:dot];
    }
    return y + 34;
}

- (void)swatchTapped:(UIButton *)sender {
    NSString *key = sender.accessibilityIdentifier;
    if (key.length == 0) return;
    NSArray<NSString *> *presets = @[@"#FF3B5C", @"#00E5FF", @"#22FF88", @"#8B5CF6", @"#FF9500", @"#FFFFFF", @"#000000"];
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Pick Color"
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSString *hex in presets) {
        [sheet addAction:[UIAlertAction actionWithTitle:hex style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            self.swatchColors[key] = hex;
            [self saveSwatches];
            [self renderContent];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = sender;
    sheet.popoverPresentationController.sourceRect = sender.bounds;
    [self.window.rootViewController presentViewController:sheet animated:YES completion:nil];
}

#pragma mark - Tabs

- (CGFloat)renderAimbot:(CGFloat)width y:(CGFloat)y {
    [self sectionLabel:@"AIMBOT" y:y width:width]; y += 24;
    y = [self addCheckbox:@"Silent Aim" key:@"silentAim" y:y width:width];
    y = [self addCheckbox:@"Auto Fire" key:@"autoFire" y:y width:width];
    y = [self addCheckbox:@"Cover Hack" key:@"coverHack" y:y width:width];
    y = [self addCheckbox:@"Aim Kill" key:@"aimKill" y:y width:width];
    y = [self addCheckbox:@"Teleport" key:@"teleport" y:y width:width];
    y += 6;
    y = [self addSlider:@"Aim FOV" key:@"aimFov" min:0 max:180 def:120 y:y width:width];
    y = [self addSlider:@"Aim Speed" key:@"aimSpeed" min:1 max:100 def:50 y:y width:width];
    y += 4;

    ThemeManager *theme = [ThemeManager sharedInstance];
    UILabel *boneLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, y, width - 24, 18)];
    boneLabel.text = @"Aim Bone";
    boneLabel.textColor = theme.textColor;
    boneLabel.font = [UIFont systemFontOfSize:11];
    [self.contentScrollView addSubview:boneLabel];
    y += 22;

    UISegmentedControl *bone = [[UISegmentedControl alloc] initWithItems:@[@"Head", @"Chest", @"Body"]];
    bone.frame = CGRectMake(12, y, width - 24, 30);
    bone.selectedSegmentIndex = gCfg.aimBone;
    bone.tintColor = theme.accent;
    [bone addTarget:self action:@selector(boneChanged:) forControlEvents:UIControlEventValueChanged];
    [self.contentScrollView addSubview:bone];
    y += 40;
    return y;
}

- (void)boneChanged:(UISegmentedControl *)seg {
    gCfg.aimBone = (int)seg.selectedSegmentIndex;
}

- (CGFloat)renderVisuals:(CGFloat)width y:(CGFloat)y {
    [self sectionLabel:@"VISUALS" y:y width:width]; y += 24;
    y = [self addCheckbox:@"Enemy ESP" key:@"enemyEsp" y:y width:width];
    y = [self addCheckbox:@"Line" key:@"line" y:y width:width];
    y = [self swatchRow:@"Line" key1:@"line1" key2:@"line2" y:y width:width];
    y = [self addCheckbox:@"Box" key:@"box" y:y width:width];
    y = [self swatchRow:@"Box" key1:@"box1" key2:@"box2" y:y width:width];
    y = [self addCheckbox:@"Health" key:@"health" y:y width:width];
    y = [self addCheckbox:@"Nickname" key:@"nickname" y:y width:width];
    y = [self addCheckbox:@"Distance" key:@"distance" y:y width:width];
    y = [self addCheckbox:@"Skeleton" key:@"skeleton" y:y width:width];
    y = [self swatchRow:@"Skeleton" key1:@"skeleton1" key2:@"skeleton2" y:y width:width];
    y = [self addCheckbox:@"Nearby enemies count" key:@"nearbyCount" y:y width:width];
    y = [self addCheckbox:@"Location ESP" key:@"locationEsp" y:y width:width];
    y = [self addCheckbox:@"Wall Hack" key:@"wallHack" y:y width:width];
    y = [self addSlider:@"Thickness" key:@"skeletonThickness" min:1 max:5 def:3 y:y width:width];
    y = [self swatchRow:@"Text color" key1:@"text" key2:nil y:y width:width];
    return y;
}

- (CGFloat)renderMusic:(CGFloat)width y:(CGFloat)y {
    [self sectionLabel:@"MUSIC" y:y width:width]; y += 24;
    y = [self addCheckbox:@"Enable Music" key:@"musicEnabled" y:y width:width];
    y = [self addCheckbox:@"Sound Effects" key:@"soundEffects" y:y width:width];
    y = [self addCheckbox:@"Custom Track" key:@"customTrack" y:y width:width];
    y += 6;
    y = [self addSlider:@"Volume" key:@"musicVolume" min:0 max:100 def:80 y:y width:width];
    y = [self addSlider:@"Music Volume" key:@"musicVolume" min:0 max:100 def:80 y:y width:width];
    y = [self addSlider:@"SFX Volume" key:@"sfxVolume" min:0 max:100 def:80 y:y width:width];
    return y;
}

- (CGFloat)renderSettings:(CGFloat)width y:(CGFloat)y {
    ThemeManager *theme = [ThemeManager sharedInstance];

    [self sectionLabel:@"LICENSE KEY" y:y width:width]; y += 20;
    NSString *key = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseKey"] ?: @"NO KEY";
    self.licenseKeyLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, y, width - 78, 20)];
    self.licenseKeyLabel.text = key;
    self.licenseKeyLabel.textColor = theme.textColor;
    self.licenseKeyLabel.font = [UIFont fontWithName:@"Menlo" size:12] ?: [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    self.licenseKeyLabel.adjustsFontSizeToFitWidth = YES;
    [self.contentScrollView addSubview:self.licenseKeyLabel];

    self.clipboardButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.clipboardButton.frame = CGRectMake(width - 64, y - 3, 54, 26);
    [self.clipboardButton setTitle:@"COPY" forState:UIControlStateNormal];
    [self.clipboardButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.clipboardButton.backgroundColor = theme.accent;
    self.clipboardButton.titleLabel.font = [UIFont boldSystemFontOfSize:10];
    self.clipboardButton.layer.cornerRadius = 6;
    [self.clipboardButton addTarget:self action:@selector(copyTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.contentScrollView addSubview:self.clipboardButton];
    y += 30;

    [self sectionLabel:@"EXPIRY" y:y width:width]; y += 20;
    NSString *expiry = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseExpiry"];
    self.expiryLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, y, width - 24, 18)];
    self.expiryLabel.text = expiry.length > 0 ? expiry : @"LIFETIME";
    self.expiryLabel.textColor = theme.secondary;
    self.expiryLabel.font = [UIFont systemFontOfSize:11];
    [self.contentScrollView addSubview:self.expiryLabel];
    y += 22;

    self.countdownLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, y, width - 24, 26)];
    self.countdownLabel.textColor = [UIColor systemGreenColor];
    self.countdownLabel.font = [UIFont fontWithName:@"Menlo-Bold" size:16] ?: [UIFont monospacedSystemFontOfSize:16 weight:UIFontWeightBold];
    [self.contentScrollView addSubview:self.countdownLabel];
    [self updateCountdown];
    y += 34;

    [self sectionLabel:@"PANEL COLOR" y:y width:width]; y += 22;
    [self.accentCircles removeAllObjects];
    NSArray<UIColor *> *palette = ZYAccentPalette();
    NSString *curHex = [[ThemeManager sharedInstance] accentHex].uppercaseString;
    for (NSInteger i = 0; i < palette.count; i++) {
        UIButton *circle = [UIButton buttonWithType:UIButtonTypeCustom];
        circle.frame = CGRectMake(12 + i * 44, y, 30, 30);
        circle.layer.cornerRadius = 15;
        circle.backgroundColor = palette[i];
        NSString *hex = [ThemeManager hexWithColor:palette[i]].uppercaseString;
        circle.layer.borderWidth = [hex isEqualToString:curHex] ? 2.5 : 0.5;
        circle.layer.borderColor = [hex isEqualToString:curHex] ? [UIColor whiteColor].CGColor : [UIColor clearColor].CGColor;
        circle.tag = i;
        [circle addTarget:self action:@selector(colorCircleTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self.contentScrollView addSubview:circle];
        [self.accentCircles addObject:circle];
    }
    y += 44;

    UIButton *logout = [UIButton buttonWithType:UIButtonTypeSystem];
    logout.frame = CGRectMake(12, y + 6, width - 24, 40);
    [logout setTitle:@"LOGOUT" forState:UIControlStateNormal];
    [logout setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    logout.backgroundColor = [ThemeManager colorWithHex:@"#C62840"];
    logout.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    logout.layer.cornerRadius = 8;
    [logout addTarget:self action:@selector(logoutTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.contentScrollView addSubview:logout];
    y += 56;
    return y;
}

- (void)colorCircleTapped:(UIButton *)sender {
    NSArray<UIColor *> *palette = ZYAccentPalette();
    if (sender.tag >= 0 && sender.tag < (NSInteger)palette.count) {
        [[ThemeManager sharedInstance] setAccentColor:palette[sender.tag]];
    }
}

- (void)copyTapped {
    NSString *key = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseKey"] ?: @"";
    [UIPasteboard generalPasteboard].string = key;
    [self.clipboardButton setTitle:@"Copied!" forState:UIControlStateNormal];
    [self showToast:@"Copied!"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self.clipboardButton setTitle:@"COPY" forState:UIControlStateNormal];
    });
}

- (void)showToast:(NSString *)text {
    self.toastLabel.text = text;
    self.toastLabel.hidden = NO;
    self.toastLabel.alpha = 1.0;
    [UIView animateWithDuration:0.3 delay:1.0 options:0 animations:^{
        self.toastLabel.alpha = 0;
    } completion:^(BOOL finished) {
        self.toastLabel.hidden = YES;
    }];
}

- (void)logoutTapped {
    NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
    [defs removeObjectForKey:@"licenseKey"];
    [defs removeObjectForKey:@"licenseExpiry"];
    [defs synchronize];
    [self hide];
    if (self.onLogout) self.onLogout();
}

#pragma mark - Countdown

- (void)startCountdown {
    [self.countdownTimer invalidate];
    self.countdownTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                           target:self
                                                         selector:@selector(updateCountdown)
                                                         userInfo:nil
                                                          repeats:YES];
    [self updateCountdown];
}

- (void)updateCountdown {
    if (!self.countdownLabel) return;
    NSString *expiry = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseExpiry"];
    if (expiry.length == 0 || [expiry.lowercaseString isEqualToString:@"lifetime"]) {
        self.countdownLabel.text = @"LIFETIME";
        self.countdownLabel.textColor = [UIColor systemGreenColor];
        return;
    }
    NSDate *date = [DadaAuth parseDateString:expiry];
    if (!date) {
        self.countdownLabel.text = @"LIFETIME";
        self.countdownLabel.textColor = [UIColor systemGreenColor];
        return;
    }
    NSTimeInterval remaining = [date timeIntervalSinceNow];
    if (remaining <= 0) {
        self.countdownLabel.text = @"EXPIRED";
        self.countdownLabel.textColor = [UIColor systemRedColor];
        return;
    }
    NSInteger total = (NSInteger)ceil(remaining);
    NSInteger days = total / 86400;
    NSInteger hours = (total % 86400) / 3600;
    NSInteger mins = (total % 3600) / 60;
    NSInteger secs = total % 60;
    self.countdownLabel.text = [NSString stringWithFormat:@"%ldd %ldh %ldm %lds",
                                (long)days, (long)hours, (long)mins, (long)secs];
    self.countdownLabel.textColor = [UIColor systemGreenColor];
}

#pragma mark - Drag + position

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    UIView *container = self.containerView;
    UIView *superview = container.superview;
    if (!superview) return;
    CGPoint translation = [gesture translationInView:superview];
    CGPoint center = container.center;
    center.x += translation.x;
    center.y += translation.y;

    CGFloat sw = superview.bounds.size.width;
    CGFloat sh = superview.bounds.size.height;
    CGFloat halfW = container.bounds.size.width / 2;
    CGFloat halfH = container.bounds.size.height / 2;
    center.x = MAX(halfW + 6, MIN(sw - halfW - 6, center.x));
    center.y = MAX(halfH + 6, MIN(sh - halfH - 6, center.y));
    container.center = center;
    [gesture setTranslation:CGPointZero inView:superview];

    if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateCancelled) {
        [self savePosition];
    }
}

- (void)savePosition {
    CGPoint c = self.containerView.center;
    NSString *val = [NSString stringWithFormat:@"%.1f,%.1f", c.x, c.y];
    [[NSUserDefaults standardUserDefaults] setObject:val forKey:@"panelPos"];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)restoreSavedPosition {
    NSString *val = [[NSUserDefaults standardUserDefaults] stringForKey:@"panelPos"];
    if (val.length == 0) return;
    NSArray<NSString *> *parts = [val componentsSeparatedByString:@","];
    if (parts.count < 2) return;
    CGFloat x = [parts[0] doubleValue];
    CGFloat y = [parts[1] doubleValue];
    UIView *superview = self.containerView.superview;
    if (!superview) return;
    CGFloat sw = superview.bounds.size.width;
    CGFloat sh = superview.bounds.size.height;
    CGFloat halfW = self.containerView.bounds.size.width / 2;
    CGFloat halfH = self.containerView.bounds.size.height / 2;
    if (x < halfW + 6 || x > sw - halfW - 6 || y < halfH + 6 || y > sh - halfH - 6) return;
    self.containerView.center = CGPointMake(x, y);
}

#pragma mark - Theme

- (void)themeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self themeChangedChromeOnly];
        [self renderTabs];
        [self renderContent];
    });
}

- (void)themeChangedChromeOnly {
    ThemeManager *theme = [ThemeManager sharedInstance];
    self.window.backgroundColor = [UIColor clearColor];
    self.containerView.backgroundColor = theme.bg;
    self.containerView.layer.borderColor = theme.accent.CGColor;
    self.headerView.backgroundColor = [UIColor colorWithRed:0.055 green:0.055 blue:0.09 alpha:1.0];
    self.titleLabel.textColor = theme.textColor;
    [self.hideBtn setTitleColor:theme.accent forState:UIControlStateNormal];
    self.hideBtn.tintColor = theme.accent;
    self.sidebarView.backgroundColor = theme.sidebarBg;
    for (UIButton *dot in self.accentCircles) {
        NSArray<UIColor *> *palette = ZYAccentPalette();
        if (dot.tag >= 0 && dot.tag < (NSInteger)palette.count) {
            NSString *hex = [ThemeManager hexWithColor:palette[dot.tag]].uppercaseString;
            BOOL sel = [hex isEqualToString:[theme accentHex].uppercaseString];
            dot.layer.borderWidth = sel ? 2.5 : 0.5;
            dot.layer.borderColor = sel ? [UIColor whiteColor].CGColor : [UIColor clearColor].CGColor;
        }
    }
}

@end

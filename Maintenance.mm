#import "Maintenance.h"
#import "ThemeManager.h"

@interface Maintenance ()
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UILabel *versionLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, assign) BOOL visible;
@end

@implementation Maintenance

+ (instancetype)sharedInstance {
    static Maintenance *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        inst = [[self alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [self buildUI];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(themeChanged)
                                                     name:ZynexxThemeChangedNotification
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)buildUI {
    UIWindow *win = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    win.windowLevel = UIWindowLevelAlert + 500;
    win.backgroundColor = [ThemeManager sharedInstance].bg;
    win.hidden = YES;
    ZynexxConfigureWindow(win);

    UIView *root = [[UIView alloc] initWithFrame:win.bounds];
    root.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    root.backgroundColor = [ThemeManager sharedInstance].bg;
    [win setRootViewController:[[UIViewController alloc] init]];
    win.rootViewController.view = root;

    CGFloat w = win.bounds.size.width;
    CGFloat h = win.bounds.size.height;
    ThemeManager *theme = [ThemeManager sharedInstance];

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24, h / 2 - 135, w - 48, 270)];
    card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    card.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.13 alpha:1.0];
    card.layer.cornerRadius = 16;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = theme.accent.CGColor;
    [root addSubview:card];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 36, card.bounds.size.width - 32, 44)];
    self.titleLabel.text = @"UNDER MAINTENANCE";
    self.titleLabel.textColor = theme.accent;
    self.titleLabel.font = [UIFont boldSystemFontOfSize:24];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.adjustsFontSizeToFitWidth = YES;
    [card addSubview:self.titleLabel];

    self.messageLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 92, card.bounds.size.width - 40, 56)];
    self.messageLabel.text = @"Please wait for fix.";
    self.messageLabel.textColor = theme.textColor;
    self.messageLabel.font = [UIFont systemFontOfSize:15];
    self.messageLabel.numberOfLines = 3;
    self.messageLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.messageLabel];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.center = CGPointMake(card.bounds.size.width / 2, 178);
    self.spinner.color = theme.accent;
    [self.spinner startAnimating];
    [card addSubview:self.spinner];

    self.versionLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 218, card.bounds.size.width - 32, 24)];
    self.versionLabel.text = @"ZYNEXX PREMIUM V3 • v1.0";
    self.versionLabel.textColor = theme.secondary;
    self.versionLabel.font = [UIFont systemFontOfSize:11];
    self.versionLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.versionLabel];

    self.window = win;
}

- (void)showWithMessage:(NSString *)msg {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *text = msg.length > 0 ? msg : @"Please wait for fix.";
        self.messageLabel.text = text;
        self.visible = YES;
        ZynexxConfigureWindow(self.window);
        self.window.hidden = NO;
        [self.spinner startAnimating];
    });
}

- (void)hide {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.visible = NO;
        self.window.hidden = YES;
        [self.spinner stopAnimating];
    });
}

- (void)themeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        ThemeManager *theme = [ThemeManager sharedInstance];
        self.window.backgroundColor = theme.bg;
        self.window.rootViewController.view.backgroundColor = theme.bg;
        self.titleLabel.textColor = theme.accent;
        self.messageLabel.textColor = theme.textColor;
        self.versionLabel.textColor = theme.secondary;
        self.spinner.color = theme.accent;
        for (UIView *sub in self.window.rootViewController.view.subviews) {
            if ([sub isKindOfClass:[UIView class]] && sub.layer.cornerRadius > 10) {
                sub.layer.borderColor = theme.accent.CGColor;
            }
        }
    });
}

@end

#import "Login.h"
#import "DadaAuth.h"
#import "Maintenance.h"
#import "ThemeManager.h"

@interface Login () <UITextFieldDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UITextField *keyField;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *maintenanceLabel;
@property (nonatomic, assign) BOOL busy;
@end

@implementation Login

+ (instancetype)sharedInstance {
    static Login *inst = nil;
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
    ThemeManager *theme = [ThemeManager sharedInstance];
    UIWindow *win = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    win.windowLevel = UIWindowLevelAlert + 200;
    win.backgroundColor = theme.bg;
    win.hidden = YES;
    ZynexxConfigureWindow(win);

    UIView *root = [[UIView alloc] initWithFrame:win.bounds];
    root.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    root.backgroundColor = theme.bg;
    UIViewController *vc = [[UIViewController alloc] init];
    vc.view = root;
    [win setRootViewController:vc];

    CGFloat w = win.bounds.size.width;
    CGFloat h = win.bounds.size.height;
    CGFloat cardW = MIN(330, w - 40);
    CGFloat cardX = (w - cardW) / 2;
    CGFloat cardY = h / 2 - 160;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(cardX, cardY, cardW, 320)];
    card.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    card.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.10 alpha:1.0];
    card.layer.cornerRadius = 16;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = theme.accent.CGColor;
    [root addSubview:card];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 30, cardW - 32, 34)];
    self.titleLabel.text = @"ZYNEXX PREMIUM V3";
    self.titleLabel.textColor = theme.accent;
    self.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    self.titleLabel.adjustsFontSizeToFitWidth = YES;
    [card addSubview:self.titleLabel];

    self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 68, cardW - 32, 22)];
    self.subtitleLabel.text = @"v3.0 • OB56 • DadaAuth";
    self.subtitleLabel.textColor = theme.secondary;
    self.subtitleLabel.font = [UIFont systemFontOfSize:12];
    self.subtitleLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.subtitleLabel];

    self.keyField = [[UITextField alloc] initWithFrame:CGRectMake(20, 112, cardW - 40, 46)];
    self.keyField.placeholder = @"Enter license key";
    self.keyField.backgroundColor = [UIColor colorWithRed:0.078 green:0.078 blue:0.118 alpha:1.0];
    self.keyField.textColor = theme.textColor;
    self.keyField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Enter license key"
                                                                          attributes:@{NSForegroundColorAttributeName: theme.secondary}];
    self.keyField.layer.cornerRadius = 10;
    self.keyField.layer.borderWidth = 1.5;
    self.keyField.layer.borderColor = theme.accent.CGColor;
    self.keyField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 10)];
    self.keyField.leftViewMode = UITextFieldViewModeAlways;
    self.keyField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.keyField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.keyField.spellCheckingType = UITextSpellCheckingTypeNo;
    self.keyField.returnKeyType = UIReturnKeyGo;
    self.keyField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.keyField.delegate = self;
    [card addSubview:self.keyField];

    self.loginButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.loginButton.frame = CGRectMake(20, 174, cardW - 40, 46);
    self.loginButton.backgroundColor = theme.accent;
    self.loginButton.tintColor = [UIColor whiteColor];
    self.loginButton.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [self.loginButton setTitle:@"LOGIN" forState:UIControlStateNormal];
    [self.loginButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.loginButton.layer.cornerRadius = 10;
    [self.loginButton addTarget:self action:@selector(loginTapped) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:self.loginButton];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 232, cardW - 32, 38)];
    self.statusLabel.text = @"";
    self.statusLabel.textColor = [UIColor systemYellowColor];
    self.statusLabel.font = [UIFont systemFontOfSize:12];
    self.statusLabel.numberOfLines = 2;
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.statusLabel];

    self.maintenanceLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 276, cardW - 32, 30)];
    self.maintenanceLabel.text = @"Maintenance?";
    self.maintenanceLabel.textColor = theme.secondary;
    self.maintenanceLabel.font = [UIFont systemFontOfSize:11];
    self.maintenanceLabel.numberOfLines = 2;
    self.maintenanceLabel.textAlignment = NSTextAlignmentCenter;
    self.maintenanceLabel.hidden = YES;
    [card addSubview:self.maintenanceLabel];

    self.window = win;
}

- (void)show {
    dispatch_async(dispatch_get_main_queue(), ^{
        ZynexxConfigureWindow(self.window);
        self.window.hidden = NO;
        NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseKey"];
        if (saved.length > 0 && self.keyField.text.length == 0) {
            self.keyField.text = saved;
        }
        [self checkMaintenanceHint];
        [self revalidateIfSavedKey];
    });
}

- (void)hide {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.keyField resignFirstResponder];
        self.window.hidden = YES;
    });
}

- (void)setStatus:(NSString *)text color:(UIColor *)color {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.statusLabel.text = text;
        self.statusLabel.textColor = color;
    });
}

- (void)checkMaintenanceHint {
    [[DadaAuth sharedInstance] checkAppStatusAsync:^(BOOL active, NSString *status, NSString *message, NSString *version) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!active) {
                self.maintenanceLabel.hidden = NO;
                self.maintenanceLabel.text = [NSString stringWithFormat:@"Maintenance? %@", message ?: @"Please wait for fix."];
                self.maintenanceLabel.textColor = [ThemeManager sharedInstance].accent;
            } else {
                self.maintenanceLabel.hidden = YES;
                self.maintenanceLabel.text = @"Maintenance?";
            }
        });
    }];
}

- (void)revalidateIfSavedKey {
    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseKey"];
    if (saved.length == 0) return;
    if (self.busy) return;
    self.busy = YES;
    [self setStatus:@"Validating saved license..." color:[UIColor systemYellowColor]];

    [[DadaAuth sharedInstance] checkAppStatusAsync:^(BOOL active, NSString *status, NSString *message, NSString *version) {
        if (!active) {
            self.busy = NO;
            [[Maintenance sharedInstance] showWithMessage:message];
            [self setStatus:@"Panel under maintenance" color:[UIColor systemRedColor]];
            self.window.hidden = YES;
            return;
        }
        [[DadaAuth sharedInstance] licenseAsync:saved
                                          hwid:[[DadaAuth sharedInstance] hwid]
                                            cb:^(BOOL ok, NSString *msg, NSString *expiry, BOOL maintenance) {
            self.busy = NO;
            if (maintenance) {
                [[Maintenance sharedInstance] showWithMessage:msg];
                [self setStatus:@"Panel under maintenance" color:[UIColor systemRedColor]];
                self.window.hidden = YES;
                return;
            }
            if (ok) {
                [self setStatus:@"License active." color:[UIColor systemGreenColor]];
                [self hide];
                if (self.onSuccess) self.onSuccess();
            } else {
                NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
                [defs removeObjectForKey:@"licenseKey"];
                [defs removeObjectForKey:@"licenseExpiry"];
                [defs synchronize];
                ZynexxConfigureWindow(self.window);
                self.window.hidden = NO;
                [self setStatus:msg ?: @"License invalid" color:[UIColor systemRedColor]];
            }
        }];
    }];
}

- (void)loginTapped {
    if (self.busy) return;
    NSString *key = [self.keyField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (key.length == 0) {
        [self setStatus:@"Enter a license key" color:[UIColor systemRedColor]];
        return;
    }
    [self.keyField resignFirstResponder];
    self.busy = YES;
    [self setStatus:@"Checking server..." color:[UIColor systemYellowColor]];

    [[DadaAuth sharedInstance] checkAppStatusAsync:^(BOOL active, NSString *status, NSString *message, NSString *version) {
        if (!active) {
            self.busy = NO;
            [[Maintenance sharedInstance] showWithMessage:message];
            [self setStatus:@"Panel under maintenance" color:[UIColor systemRedColor]];
            return;
        }
        [[DadaAuth sharedInstance] licenseAsync:key
                                          hwid:[[DadaAuth sharedInstance] hwid]
                                            cb:^(BOOL ok, NSString *msg, NSString *expiry, BOOL maintenance) {
            self.busy = NO;
            if (maintenance) {
                [[Maintenance sharedInstance] showWithMessage:msg];
                [self setStatus:@"Panel under maintenance" color:[UIColor systemRedColor]];
                return;
            }
            if (ok) {
                [self setStatus:msg ?: @"License activated." color:[UIColor systemGreenColor]];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    [self hide];
                    if (self.onSuccess) self.onSuccess();
                });
            } else {
                [self setStatus:msg ?: @"Invalid license key." color:[UIColor systemRedColor]];
            }
        }];
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self loginTapped];
    return YES;
}

- (void)themeChanged {
    dispatch_async(dispatch_get_main_queue(), ^{
        ThemeManager *theme = [ThemeManager sharedInstance];
        self.window.backgroundColor = theme.bg;
        self.window.rootViewController.view.backgroundColor = theme.bg;
        self.titleLabel.textColor = theme.accent;
        self.subtitleLabel.textColor = theme.secondary;
        self.keyField.backgroundColor = [UIColor colorWithRed:0.078 green:0.078 blue:0.118 alpha:1.0];
        self.keyField.textColor = theme.textColor;
        self.keyField.layer.borderColor = theme.accent.CGColor;
        self.keyField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Enter license key"
                                                                              attributes:@{NSForegroundColorAttributeName: theme.secondary}];
        self.loginButton.backgroundColor = theme.accent;
        if (!self.maintenanceLabel.hidden) self.maintenanceLabel.textColor = theme.accent;
        for (UIView *sub in self.window.rootViewController.view.subviews) {
            if ([sub isKindOfClass:[UIView class]] && sub.layer.cornerRadius > 12) {
                sub.layer.borderColor = theme.accent.CGColor;
            }
        }
    });
}

@end

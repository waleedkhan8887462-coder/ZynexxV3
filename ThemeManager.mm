#import "ThemeManager.h"

NSString *const ZynexxThemeChangedNotification = @"ThemeChanged";

static UIColor *ZYColor(NSString *hex) {
    return [ThemeManager colorWithHex:hex];
}

UIWindowScene * ZynexxActiveWindowScene(void) {
    if (@available(iOS 13.0, *)) {
        NSArray<UIScene *> *scenes = [UIApplication sharedApplication].connectedScenes.allObjects;
        for (UIScene *scene in scenes) {
            if ([scene isKindOfClass:[UIWindowScene class]] &&
                scene.activationState == UISceneActivationStateForegroundActive) {
                return (UIWindowScene *)scene;
            }
        }
        for (UIScene *scene in scenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                return (UIWindowScene *)scene;
            }
        }
    }
    return nil;
}

void ZynexxConfigureWindow(UIWindow *window) {
    UIWindowScene *scene = ZynexxActiveWindowScene();
    if (scene) {
        window.windowScene = scene;
        window.frame = scene.coordinateSpace.bounds;
    } else {
        window.frame = [UIScreen mainScreen].bounds;
    }
}

@implementation ThemeManager

+ (instancetype)sharedInstance {
    static ThemeManager *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        inst = [[self alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _accent = ZYColor(@"#FF3B5C");
        _bg = ZYColor(@"#0A0A12");
        _sidebarBg = ZYColor(@"#101018");
        _checkOff = ZYColor(@"#2A2A3A");
        _textColor = ZYColor(@"#FFFFFF");
        _secondary = ZYColor(@"#9A9AB0");
        _checkOn = _accent;

        NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"themeColor"];
        if (saved.length > 0) {
            UIColor *c = [ThemeManager colorWithHex:saved];
            if (c) _accent = c;
        }
        _checkOn = _accent;
    }
    return self;
}

- (NSString *)accentHex {
    return [ThemeManager hexWithColor:self.accent];
}

- (void)setAccentColor:(UIColor *)color {
    if (!color) return;
    _accent = color;
    _checkOn = color;
    [[NSUserDefaults standardUserDefaults] setObject:[ThemeManager hexWithColor:color] forKey:@"themeColor"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:ZynexxThemeChangedNotification object:nil];
    });
}

+ (UIColor *)colorWithHex:(NSString *)hex {
    if (!hex || hex.length == 0) return nil;
    NSString *clean = [hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([clean hasPrefix:@"#"]) clean = [clean substringFromIndex:1];
    if (clean.length == 6) {
        unsigned int rgb = 0;
        if ([[NSScanner scannerWithString:clean] scanHexInt:&rgb]) {
            return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                                   green:((rgb >> 8) & 0xFF) / 255.0
                                    blue:(rgb & 0xFF) / 255.0
                                   alpha:1.0];
        }
    } else if (clean.length == 8) {
        unsigned int rgba = 0;
        if ([[NSScanner scannerWithString:clean] scanHexInt:&rgba]) {
            return [UIColor colorWithRed:((rgba >> 24) & 0xFF) / 255.0
                                   green:((rgba >> 16) & 0xFF) / 255.0
                                    blue:((rgba >> 8) & 0xFF) / 255.0
                                   alpha:(rgba & 0xFF) / 255.0];
        }
    }
    return nil;
}

+ (NSString *)hexWithColor:(UIColor *)color {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) return @"#FF3B5C";
    return [NSString stringWithFormat:@"#%02X%02X%02X",
            (unsigned)(round(r * 255)), (unsigned)(round(g * 255)), (unsigned)(round(b * 255))];
}

@end

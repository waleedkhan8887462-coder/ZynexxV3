#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const ZynexxThemeChangedNotification;

UIWindowScene * _Nullable ZynexxActiveWindowScene(void);
void ZynexxConfigureWindow(UIWindow *window);

@interface ThemeManager : NSObject

@property (nonatomic, strong) UIColor *accent;
@property (nonatomic, strong) UIColor *bg;
@property (nonatomic, strong) UIColor *sidebarBg;
@property (nonatomic, strong) UIColor *checkOn;
@property (nonatomic, strong) UIColor *checkOff;
@property (nonatomic, strong) UIColor *textColor;
@property (nonatomic, strong) UIColor *secondary;

+ (instancetype)sharedInstance;
- (void)setAccentColor:(UIColor *)color;
- (NSString *)accentHex;

+ (UIColor *)colorWithHex:(NSString *)hex;
+ (NSString *)hexWithColor:(UIColor *)color;

@end

NS_ASSUME_NONNULL_END

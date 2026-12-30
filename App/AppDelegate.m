#import "AppDelegate.h"

extern void ZynexxStartUI(void);

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    UIWindow *win = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    win.backgroundColor = [UIColor blackColor];

    UIViewController *root = [[UIViewController alloc] init];
    root.view.backgroundColor = [UIColor blackColor];
    win.rootViewController = root;
    [win makeKeyAndVisible];

    self.window = win;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        ZynexxStartUI();
    });
    return YES;
}

@end

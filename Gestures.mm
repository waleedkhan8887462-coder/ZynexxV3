#import "Gestures.h"
#import "ThemeManager.h"

@interface ZynexxGestureWindow : UIWindow
@end

@implementation ZynexxGestureWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    // Let all touches fall through to the game windows underneath.
    return nil;
}
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return NO;
}
@end

@interface Gestures ()
@property (nonatomic, strong) ZynexxGestureWindow *window;
@property (nonatomic, strong) NSMutableSet<UIWindow *> *attachedWindows;
- (UITapGestureRecognizer *)makeTap;
@end

@implementation Gestures

+ (instancetype)sharedInstance {
    static Gestures *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        inst = [[self alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _attachedWindows = [NSMutableSet set];
        ZynexxGestureWindow *win = [[ZynexxGestureWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        win.windowLevel = UIWindowLevelAlert + 300;
        win.backgroundColor = [UIColor clearColor];
        win.userInteractionEnabled = YES;
        win.hidden = YES;
        ZynexxConfigureWindow(win);
        _window = win;

        [self.window addGestureRecognizer:[self makeTap]];
    }
    return self;
}

- (UITapGestureRecognizer *)makeTap {
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    tap.numberOfTouchesRequired = 3;
    tap.numberOfTapsRequired = 2;
    tap.cancelsTouchesInView = NO;
    tap.delaysTouchesBegan = NO;
    tap.delaysTouchesEnded = NO;
    return tap;
}

- (void)install {
    dispatch_async(dispatch_get_main_queue(), ^{
        ZynexxConfigureWindow(self.window);
        self.window.hidden = NO;
        [self syncWindowGestures];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(syncWindowGestures)
                                                     name:UIWindowDidBecomeVisibleNotification
                                                   object:nil];
    });
}

- (void)syncWindowGestures {
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIWindow *win in [UIApplication sharedApplication].windows) {
            if ([self.attachedWindows containsObject:win]) continue;
            [win addGestureRecognizer:[self makeTap]];
            [self.attachedWindows addObject:win];
        }
    });
}

- (void)handleTap:(UITapGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateEnded) {
        if (self.toggleBlock) self.toggleBlock();
    }
}

@end

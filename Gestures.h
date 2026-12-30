#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface Gestures : NSObject

@property (nonatomic, strong, readonly) UIWindow *window;
@property (nonatomic, copy, nullable) void (^toggleBlock)(void);

+ (instancetype)sharedInstance;
- (void)install;
- (void)syncWindowGestures;

@end

NS_ASSUME_NONNULL_END

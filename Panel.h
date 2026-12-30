#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface Panel : NSObject

@property (nonatomic, strong, readonly) UIWindow *window;
@property (nonatomic, copy, nullable) void (^onLogout)(void);

+ (instancetype)sharedInstance;
- (void)show;
- (void)hide;
- (void)restoreSavedPosition;
- (void)savePosition;

@end

NS_ASSUME_NONNULL_END

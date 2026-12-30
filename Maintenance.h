#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface Maintenance : NSObject

@property (nonatomic, strong, readonly) UIWindow *window;
@property (nonatomic, assign, readonly) BOOL visible;

+ (instancetype)sharedInstance;
- (void)showWithMessage:(NSString *)msg;
- (void)hide;

@end

NS_ASSUME_NONNULL_END

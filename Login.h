#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface Login : NSObject

@property (nonatomic, strong, readonly) UIWindow *window;
@property (nonatomic, copy, nullable) void (^onSuccess)(void);

+ (instancetype)sharedInstance;
- (void)show;
- (void)hide;
- (void)revalidateIfSavedKey;
- (void)checkMaintenanceHint;

@end

NS_ASSUME_NONNULL_END

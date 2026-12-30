#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const ZYNEXX_AUTH_ENDPOINT;
extern NSString *const ZYNEXX_APP_NAME;
extern NSString *const ZYNEXX_OWNER_ID;
extern NSString *const ZYNEXX_APP_SECRET;
extern NSString *const ZYNEXX_APP_VERSION;

typedef void (^DadaAuthInitCallback)(BOOL ok, NSString * _Nullable message, BOOL maintenance);
typedef void (^DadaAuthStatusCallback)(BOOL active, NSString * _Nullable status,
                                       NSString * _Nullable message, NSString * _Nullable version);
typedef void (^DadaAuthLicenseCallback)(BOOL ok, NSString * _Nullable message,
                                        NSString * _Nullable expiry, BOOL maintenance);

@interface DadaAuth : NSObject

@property (nonatomic, assign) NSInteger appIndex;
@property (nonatomic, copy, nullable) NSString *lastStatus;
@property (nonatomic, copy, nullable) NSString *lastMaintenanceMessage;
@property (nonatomic, copy, nullable) NSString *lastVersion;
@property (nonatomic, copy, readonly) NSString *hwid;

+ (instancetype)sharedInstance;

- (void)initAsync:(DadaAuthInitCallback)cb;
- (void)checkAppStatusAsync:(DadaAuthStatusCallback)cb;
- (void)licenseAsync:(NSString *)key hwid:(NSString *)hwid cb:(DadaAuthLicenseCallback)cb;
- (void)fetchJSON:(NSString *)urlString completion:(void (^)(id _Nullable json, NSError * _Nullable error))completion;

+ (nullable NSDate *)parseDateString:(NSString *)string;

@end

NS_ASSUME_NONNULL_END

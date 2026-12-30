#import "DadaAuth.h"
#import <UIKit/UIKit.h>

NSString *const ZYNEXX_AUTH_ENDPOINT = @"https://dadaauthcloud-default-rtdb.asia-southeast1.firebasedatabase.app";
NSString *const ZYNEXX_APP_NAME = @"Zynexx_Cheats";
NSString *const ZYNEXX_OWNER_ID = @"OWNER-626379";
NSString *const ZYNEXX_APP_SECRET = @"45f09c6e39ecd42b96910e1b9fd2259a";
NSString *const ZYNEXX_APP_VERSION = @"1.0";

static NSString *ZYString(id obj) {
    if (!obj || obj == [NSNull null]) return @"";
    if ([obj isKindOfClass:[NSString class]]) return obj;
    if ([obj isKindOfClass:[NSNumber class]]) return [obj stringValue];
    return [obj description];
}

static BOOL ZYBool(id obj) {
    if (!obj || obj == [NSNull null]) return NO;
    if ([obj isKindOfClass:[NSNumber class]]) return [obj boolValue];
    if ([obj isKindOfClass:[NSString class]]) {
        NSString *s = [[obj lowercaseString] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        return [s isEqualToString:@"true"] || [s isEqualToString:@"1"] || [s isEqualToString:@"yes"];
    }
    return NO;
}

static void ZYMain(dispatch_block_t block) {
    if ([NSThread isMainThread]) block();
    else dispatch_async(dispatch_get_main_queue(), block);
}

@interface DadaAuth ()
@property (nonatomic, strong) NSURLSession *session;
@end

@implementation DadaAuth

+ (instancetype)sharedInstance {
    static DadaAuth *inst = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        inst = [[self alloc] init];
    });
    return inst;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _appIndex = -1;
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 15.0;
        cfg.timeoutIntervalForResource = 30.0;
        cfg.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        _session = [NSURLSession sessionWithConfiguration:cfg];
    }
    return self;
}

- (NSString *)hwid {
    NSString *vendor = [[UIDevice currentDevice].identifierForVendor UUIDString];
    if (vendor.length == 0) vendor = @"UNKNOWN";
    return [@"IOS-" stringByAppendingString:vendor];
}

- (void)fetchJSON:(NSString *)urlString completion:(void (^)(id _Nullable, NSError * _Nullable))completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        completion(nil, [NSError errorWithDomain:@"ZynexxAuth" code:-1 userInfo:@{NSLocalizedDescriptionKey: @"Bad URL"}]);
        return;
    }
    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url
                                                       cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                   timeoutInterval:15.0];
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:req
                                                 completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
        if (error || !data) {
            completion(nil, error ?: [NSError errorWithDomain:@"ZynexxAuth" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"No data"}]);
            return;
        }
        NSError *jsonErr = nil;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonErr];
        completion(json, jsonErr);
    }];
    [task resume];
}

- (NSArray *)extractAppsFromJSON:(id)json {
    if ([json isKindOfClass:[NSArray class]]) return (NSArray *)json;
    if ([json isKindOfClass:[NSDictionary class]]) {
        NSDictionary *dict = (NSDictionary *)json;
        id apps = dict[@"apps"];
        if ([apps isKindOfClass:[NSArray class]]) return (NSArray *)apps;
        id nested = dict[@"dada_auth"];
        if ([nested isKindOfClass:[NSDictionary class]] && [nested[@"apps"] isKindOfClass:[NSArray class]]) {
            return (NSArray *)nested[@"apps"];
        }
    }
    return @[];
}

- (NSDictionary *)findAppInApps:(NSArray *)apps {
    for (id candidate in apps) {
        if (![candidate isKindOfClass:[NSDictionary class]]) continue;
        NSDictionary *app = (NSDictionary *)candidate;
        NSString *name = [ZYString(app[@"name"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *owner = [ZYString(app[@"ownerId"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *secret = [ZYString(app[@"secret"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *appSecret = [ZYString(app[@"appSecret"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        BOOL nameOK = [name caseInsensitiveCompare:ZYNEXX_APP_NAME] == NSOrderedSame;
        BOOL ownerOK = [owner caseInsensitiveCompare:ZYNEXX_OWNER_ID] == NSOrderedSame;
        BOOL secretOK = [secret caseInsensitiveCompare:ZYNEXX_APP_SECRET] == NSOrderedSame ||
                        [appSecret caseInsensitiveCompare:ZYNEXX_APP_SECRET] == NSOrderedSame;
        if (nameOK && ownerOK && secretOK) return app;
    }
    return nil;
}

- (NSDictionary *)currentAppFromApps:(NSArray *)apps {
    if (self.appIndex >= 0 && self.appIndex < (NSInteger)apps.count) {
        id obj = apps[self.appIndex];
        if ([obj isKindOfClass:[NSDictionary class]]) return (NSDictionary *)obj;
    }
    NSDictionary *found = [self findAppInApps:apps];
    if (found) {
        self.appIndex = [apps indexOfObject:found];
    }
    return found;
}

- (NSString *)maintenanceMessageFromApp:(NSDictionary *)app {
    NSString *msg = ZYString(app[@"maintenanceMsg"]);
    if (msg.length == 0) msg = ZYString(app[@"maintenanceMessage"]);
    if (msg.length == 0) msg = ZYString(app[@"message"]);
    msg = [msg stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return msg.length > 0 ? msg : @"Please wait for fix.";
}

- (void)initAsync:(DadaAuthInitCallback)cb {
    NSString *url = [NSString stringWithFormat:@"%@/dada_auth.json", ZYNEXX_AUTH_ENDPOINT];
    [self fetchJSON:url completion:^(id json, NSError *error) {
        if (error || !json) {
            ZYMain(^{ cb(NO, @"Cannot reach DadaAuth server.", NO); });
            return;
        }
        NSArray *apps = [self extractAppsFromJSON:json];
        NSDictionary *app = [self findAppInApps:apps];
        if (!app) {
            ZYMain(^{ cb(NO, @"Application not found.", NO); });
            return;
        }

        NSString *version = [ZYString(app[@"version"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *status = [[ZYString(app[@"status"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
        self.lastVersion = version;
        self.lastStatus = status;
        self.lastMaintenanceMessage = [self maintenanceMessageFromApp:app];

        if (version.length > 0 && [version caseInsensitiveCompare:ZYNEXX_APP_VERSION] != NSOrderedSame) {
            ZYMain(^{ cb(NO, @"Version mismatch! Update client.", NO); });
            return;
        }
        if (![status isEqualToString:@"ACTIVE"]) {
            ZYMain(^{ cb(NO, @"Application is PAUSED.", YES); });
            return;
        }
        self.appIndex = [apps indexOfObject:app];
        ZYMain(^{ cb(YES, @"OK", NO); });
    }];
}

- (void)checkAppStatusAsync:(DadaAuthStatusCallback)cb {
    NSString *url = [NSString stringWithFormat:@"%@/dada_auth.json", ZYNEXX_AUTH_ENDPOINT];
    [self fetchJSON:url completion:^(id json, NSError *error) {
        if (error || !json) {
            ZYMain(^{ cb(NO, self.lastStatus ?: @"UNKNOWN", self.lastMaintenanceMessage ?: @"Please wait for fix.", self.lastVersion ?: ZYNEXX_APP_VERSION); });
            return;
        }
        NSArray *apps = [self extractAppsFromJSON:json];
        NSDictionary *app = [self currentAppFromApps:apps];
        if (!app) {
            ZYMain(^{ cb(NO, @"NOT_FOUND", @"Please wait for fix.", ZYNEXX_APP_VERSION); });
            return;
        }
        NSString *status = [[ZYString(app[@"status"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
        NSString *version = [ZYString(app[@"version"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        NSString *msg = [self maintenanceMessageFromApp:app];
        BOOL active = [status isEqualToString:@"ACTIVE"];
        self.lastStatus = status;
        self.lastVersion = version;
        self.lastMaintenanceMessage = msg;
        ZYMain(^{ cb(active, status, msg, version); });
    }];
}

- (void)licenseAsync:(NSString *)key hwid:(NSString *)hwid cb:(DadaAuthLicenseCallback)cb {
    NSString *trimmed = [key stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        ZYMain(^{ cb(NO, @"Enter a license key", nil, NO); });
        return;
    }
    NSString *currentHWID = hwid.length > 0 ? hwid : [self hwid];

    DadaAuthInitCallback afterInit = ^(BOOL initOK, NSString *initMsg, BOOL initMaint) {
        if (!initOK) {
            ZYMain(^{ cb(NO, initMsg, nil, initMaint); });
            return;
        }

        NSString *url = [NSString stringWithFormat:@"%@/dada_auth.json", ZYNEXX_AUTH_ENDPOINT];
        [self fetchJSON:url completion:^(id json, NSError *error) {
            if (error || !json) {
                ZYMain(^{ cb(NO, @"Cannot reach DadaAuth server.", nil, NO); });
                return;
            }
            NSArray *apps = [self extractAppsFromJSON:json];
            NSDictionary *app = [self currentAppFromApps:apps];
            if (!app) {
                ZYMain(^{ cb(NO, @"Application not found.", nil, NO); });
                return;
            }

            NSString *status = [[ZYString(app[@"status"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
            NSString *version = [ZYString(app[@"version"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            self.lastStatus = status;
            self.lastVersion = version;
            self.lastMaintenanceMessage = [self maintenanceMessageFromApp:app];

            if (![status isEqualToString:@"ACTIVE"]) {
                ZYMain(^{ cb(NO, @"Application is PAUSED.", nil, YES); });
                return;
            }
            if (version.length > 0 && [version caseInsensitiveCompare:ZYNEXX_APP_VERSION] != NSOrderedSame) {
                ZYMain(^{ cb(NO, @"Version mismatch! Update client.", nil, NO); });
                return;
            }

            BOOL hwidLock = ZYBool(app[@"hwidLock"]);
            id rawLicenses = app[@"licenses"];
            NSMutableArray<NSDictionary *> *licenses = [NSMutableArray array];
            NSMutableArray<NSString *> *licensePaths = [NSMutableArray array];

            if ([rawLicenses isKindOfClass:[NSArray class]]) {
                [((NSArray *)rawLicenses) enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
                    if ([obj isKindOfClass:[NSDictionary class]]) {
                        [licenses addObject:(NSDictionary *)obj];
                        [licensePaths addObject:[NSString stringWithFormat:@"%lu", (unsigned long)idx]];
                    }
                }];
            } else if ([rawLicenses isKindOfClass:[NSDictionary class]]) {
                [((NSDictionary *)rawLicenses) enumerateKeysAndObjectsUsingBlock:^(id k, id obj, BOOL *stop) {
                    if ([obj isKindOfClass:[NSDictionary class]]) {
                        [licenses addObject:(NSDictionary *)obj];
                        [licensePaths addObject:[k description]];
                    }
                }];
            }
            // Fallback: DadaAuth panels that store keys under "tokens".
            if (licenses.count == 0 && [app[@"tokens"] isKindOfClass:[NSArray class]]) {
                [((NSArray *)app[@"tokens"]) enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
                    if ([obj isKindOfClass:[NSDictionary class]]) {
                        [licenses addObject:(NSDictionary *)obj];
                        [licensePaths addObject:[NSString stringWithFormat:@"%lu", (unsigned long)idx]];
                    }
                }];
            }

            for (NSUInteger i = 0; i < licenses.count; i++) {
                NSDictionary *lic = licenses[i];
                NSString *licKey = ZYString(lic[@"key"]);
                if (licKey.length == 0) licKey = ZYString(lic[@"licenseKey"]);
                if (licKey.length == 0) licKey = ZYString(lic[@"code"]);
                if (licKey.length == 0) licKey = ZYString(lic[@"token"]);
                if (![licKey isEqualToString:trimmed]) continue;

                NSString *licStatus = [[ZYString(lic[@"status"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
                if ([licStatus containsString:@"banned"]) {
                    ZYMain(^{ cb(NO, @"License is BANNED.", nil, NO); });
                    return;
                }
                if ([licStatus containsString:@"paused"]) {
                    ZYMain(^{ cb(NO, @"License is PAUSED.", nil, NO); });
                    return;
                }
                if ([licStatus containsString:@"invalid"]) {
                    ZYMain(^{ cb(NO, @"License is INVALID.", nil, NO); });
                    return;
                }

                NSString *boundHWID = [ZYString(lic[@"hwid"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (boundHWID.length == 0) boundHWID = [ZYString(lic[@"HWID"]) stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                if (hwidLock && boundHWID.length > 0 && ![boundHWID isEqualToString:currentHWID]) {
                    ZYMain(^{ cb(NO, @"HWID mismatch!", nil, NO); });
                    return;
                }

                NSString *expiryStr = ZYString(lic[@"expiry"]);
                if (expiryStr.length == 0) expiryStr = ZYString(lic[@"expires"]);
                if (expiryStr.length == 0) expiryStr = ZYString(lic[@"expiresAt"]);
                expiryStr = [expiryStr stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

                BOOL lifetime = YES;
                if (expiryStr.length > 0 &&
                    ![expiryStr.lowercaseString isEqualToString:@"null"] &&
                    ![expiryStr.lowercaseString isEqualToString:@"none"] &&
                    ![expiryStr.lowercaseString isEqualToString:@"lifetime"] &&
                    ![expiryStr.lowercaseString isEqualToString:@"never"]) {
                    NSDate *expiryDate = [DadaAuth parseDateString:expiryStr];
                    if (expiryDate && [expiryDate compare:[NSDate date]] != NSOrderedDescending) {
                        ZYMain(^{ cb(NO, @"License EXPIRED.", expiryStr, NO); });
                        return;
                    }
                    if (expiryDate) lifetime = NO;
                }

                NSString *lIdx = licensePaths[i];
                NSString *patchURL = [NSString stringWithFormat:@"%@/dada_auth/apps/%ld/licenses/%@.json",
                                      ZYNEXX_AUTH_ENDPOINT, (long)self.appIndex, lIdx];

                void (^finishAuth)(NSString * _Nullable ip) = ^(NSString * _Nullable ip) {
                    NSDateFormatter *iso = [[NSDateFormatter alloc] init];
                    iso.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
                    iso.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss'Z'";
                    iso.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
                    NSString *nowISO = [iso stringFromDate:[NSDate date]];

                    NSDictionary *body = @{
                        @"used": @YES,
                        @"status": @"Used",
                        @"hwid": currentHWID,
                        @"ip": ip ?: @"",
                        @"usedOn": nowISO
                    };
                    NSError *bodyErr = nil;
                    NSData *bodyData = [NSJSONSerialization dataWithJSONObject:body options:0 error:&bodyErr];
                    if (bodyData && !bodyErr) {
                        NSMutableURLRequest *patchReq = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:patchURL]
                                                                               cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                                           timeoutInterval:12.0];
                        patchReq.HTTPMethod = @"PATCH";
                        [patchReq setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
                        patchReq.HTTPBody = bodyData;
                        NSURLSessionDataTask *patchTask = [self.session dataTaskWithRequest:patchReq
                                                                         completionHandler:^(NSData * _Nullable d, NSURLResponse * _Nullable r, NSError * _Nullable e) {
                            NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
                            [defs setObject:trimmed forKey:@"licenseKey"];
                            [defs setObject:currentHWID forKey:@"hwid"];
                            if (!lifetime && expiryStr.length > 0) {
                                [defs setObject:expiryStr forKey:@"licenseExpiry"];
                            } else {
                                [defs removeObjectForKey:@"licenseExpiry"];
                            }
                            [defs synchronize];
                            ZYMain(^{ cb(YES, @"License activated.", lifetime ? nil : expiryStr, NO); });
                        }];
                        [patchTask resume];
                    } else {
                        NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
                        [defs setObject:trimmed forKey:@"licenseKey"];
                        [defs setObject:currentHWID forKey:@"hwid"];
                        if (!lifetime && expiryStr.length > 0) [defs setObject:expiryStr forKey:@"licenseExpiry"];
                        else [defs removeObjectForKey:@"licenseExpiry"];
                        [defs synchronize];
                        ZYMain(^{ cb(YES, @"License activated.", lifetime ? nil : expiryStr, NO); });
                    }
                };

                NSURL *ipURL = [NSURL URLWithString:@"https://api.ipify.org"];
                NSMutableURLRequest *ipReq = [NSMutableURLRequest requestWithURL:ipURL
                                                                    cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                                timeoutInterval:6.0];
                NSURLSessionDataTask *ipTask = [self.session dataTaskWithRequest:ipReq
                                                               completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable resp, NSError * _Nullable err) {
                    NSString *ip = nil;
                    if (data && !err) {
                        ip = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
                        ip = [ip stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
                    }
                    finishAuth(ip);
                }];
                [ipTask resume];
                return;
            }

            ZYMain(^{ cb(NO, @"Invalid license key.", nil, NO); });
        }];
    };

    if (self.appIndex < 0) {
        [self initAsync:afterInit];
    } else {
        afterInit(YES, @"OK", NO);
    }
}

+ (nullable NSDate *)parseDateString:(NSString *)string {
    if (!string || string.length == 0) return nil;
    NSString *s = [string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (s.length == 0) return nil;

    NSISO8601DateFormatter *iso = [[NSISO8601DateFormatter alloc] init];
    iso.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
    NSDate *d = [iso dateFromString:s];
    if (d) return d;

    iso.formatOptions = NSISO8601DateFormatWithInternetDateTime;
    d = [iso dateFromString:s];
    if (d) return d;

    NSArray<NSString *> *formats = @[
        @"yyyy-MM-dd'T'HH:mm:ss",
        @"yyyy-MM-dd HH:mm:ss",
        @"yyyy-MM-dd HH:mm",
        @"yyyy/MM/dd HH:mm:ss",
        @"yyyy-MM-dd",
        @"yyyy/MM/dd",
        @"MM/dd/yyyy"
    ];
    BOOL dateOnly = YES;
    for (NSString *fmt in formats) {
        NSDateFormatter *f = [[NSDateFormatter alloc] init];
        f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        f.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
        f.dateFormat = fmt;
        d = [f dateFromString:s];
        if (d) {
            if (dateOnly && [fmt isEqualToString:@"yyyy-MM-dd"]) {
                // Make date-only expiry valid through the end of that day (UTC).
                d = [d dateByAddingTimeInterval:24 * 3600 - 1];
            }
            return d;
        }
        if (![fmt isEqualToString:@"yyyy-MM-dd"] && ![fmt isEqualToString:@"yyyy/MM/dd"] && ![fmt isEqualToString:@"MM/dd/yyyy"]) {
            dateOnly = NO;
        }
    }
    return nil;
}

@end

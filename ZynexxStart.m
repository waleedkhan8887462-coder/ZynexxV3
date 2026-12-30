#import <UIKit/UIKit.h>
#import "Config.h"
#import "DadaAuth.h"
#import "Gestures.h"
#import "Login.h"
#import "Maintenance.h"
#import "Panel.h"
#import "ThemeManager.h"

ZynexxConfig gCfg = {0};

static BOOL zyBlockingMaintenance = NO;
static BOOL zyPanelWasVisibleBeforeMaintenance = NO;

void ZynexxStartUI(void) {
    gCfg.aimFov = 120;
    gCfg.aimSpeed = 50;
    gCfg.skeletonThickness = 3;
    gCfg.musicVolume = 80;
    gCfg.sfxVolume = 80;
    gCfg.aimBone = 0;

    [[ThemeManager sharedInstance] accentHex];
    Panel *panel = [Panel sharedInstance];
    [panel restoreSavedPosition];
    Login *login = [Login sharedInstance];
    Maintenance *maintenance = [Maintenance sharedInstance];
    Gestures *gestures = [Gestures sharedInstance];

    login.onSuccess = ^{
        if (![maintenance visible]) {
            [panel show];
        }
    };
    panel.onLogout = ^{
        NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
        [defs removeObjectForKey:@"licenseKey"];
        [defs removeObjectForKey:@"licenseExpiry"];
        [defs synchronize];
        [login show];
    };
    gestures.toggleBlock = ^{
        if ([maintenance visible] || !panel.window) return;
        panel.window.hidden = !panel.window.hidden;
    };
    [gestures install];

    void (^statusCheck)(void) = ^{
        [[DadaAuth sharedInstance] checkAppStatusAsync:^(BOOL active, NSString *status, NSString *message, NSString *version) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!active) {
                    if (![maintenance visible]) {
                        zyPanelWasVisibleBeforeMaintenance = (panel.window && !panel.window.hidden);
                    }
                    zyBlockingMaintenance = YES;
                    [maintenance showWithMessage:message.length > 0 ? message : @"Please wait for fix."];
                    panel.window.hidden = YES;
                    login.window.hidden = YES;
                } else {
                    if (zyBlockingMaintenance) {
                        zyBlockingMaintenance = NO;
                        [maintenance hide];
                        if (zyPanelWasVisibleBeforeMaintenance) {
                            zyPanelWasVisibleBeforeMaintenance = NO;
                            [panel show];
                        } else if ([[NSUserDefaults standardUserDefaults] stringForKey:@"licenseKey"].length > 0) {
                            [login revalidateIfSavedKey];
                        } else {
                            [login show];
                        }
                    }
                }
                [gestures syncWindowGestures];
            });
        }];
    };

    statusCheck();
    [NSTimer scheduledTimerWithTimeInterval:5.0
                                    repeats:YES
                                      block:^(NSTimer *timer) {
        statusCheck();
    }];

    NSString *savedKey = [[NSUserDefaults standardUserDefaults] stringForKey:@"licenseKey"];
    if (savedKey.length > 0) {
        [login revalidateIfSavedKey];
    } else {
        [login show];
    }
}

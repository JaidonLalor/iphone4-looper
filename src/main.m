#import <UIKit/UIKit.h>
#import "LoopPlayer.h"
#import "MenuController.h"

// Stays first responder, so play/pause on the lock screen or headphones arrives here
// whatever is on screen.
@interface Window : UIWindow
@end

@implementation Window

- (BOOL)canBecomeFirstResponder { return YES; }

- (void)remoteControlReceivedWithEvent:(UIEvent *)event {
    LoopPlayer *player = [LoopPlayer shared];
    NSLog(@"Looper: remote control %d", (int)event.subtype);
    switch (event.subtype) {
        case UIEventSubtypeRemoteControlTogglePlayPause: [player toggle]; break;
        case UIEventSubtypeRemoteControlPlay: if (!player.playing) [player toggle]; break;
        case UIEventSubtypeRemoteControlPause:
        case UIEventSubtypeRemoteControlStop: if (player.playing) [player toggle]; break;
        default: break;
    }
}

@end

@interface AppDelegate : NSObject <UIApplicationDelegate> {
    UIWindow *_window;
    UINavigationController *_nav;
    MenuController *_menu;
}
@end

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    _menu = [[MenuController alloc] init];
    _nav = [[UINavigationController alloc] initWithRootViewController:_menu];
    _nav.navigationBarHidden = YES;
    _window = [[Window alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    [_window addSubview:_nav.view];
    [_window makeKeyAndVisible];
    [application beginReceivingRemoteControlEvents];
    NSLog(@"Looper: remote control %@", [_window becomeFirstResponder] ? @"ready" : @"UNAVAILABLE");
    return YES;
}

// looper:          show the menu
// looper:<title>   open that loop
// looper:play      press Play or Stop
- (BOOL)application:(UIApplication *)application openURL:(NSURL *)url sourceApplication:(NSString *)source annotation:(id)annotation {
    [_menu openLoopNamed:[[url resourceSpecifier] stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding]];
    return YES;
}

@end

int main(int argc, char *argv[]) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    int result = UIApplicationMain(argc, argv, nil, @"AppDelegate");
    [pool release];
    return result;
}

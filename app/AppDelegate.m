#import "AppDelegate.h"
#import "A8OSViewController.h"

@implementation AppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.rootViewController = [A8OSViewController new];
    [self.window makeKeyAndVisible];
    return YES;
}
@end

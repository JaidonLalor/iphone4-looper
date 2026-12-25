#import <UIKit/UIKit.h>

@interface MenuController : UIViewController <UITableViewDataSource, UITableViewDelegate>
- (void)openLoopNamed:(NSString *)title; // nil shows just the menu
@end

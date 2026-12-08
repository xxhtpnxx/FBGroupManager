#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSInteger const kGMButtonTag = 0x46424735;
static BOOL gInstalling = NO;

static BOOL FBGMContains(NSString *s, NSArray<NSString *> *terms) {
    if (!s.length) return NO;
    NSString *v = s.lowercaseString;
    for (NSString *t in terms) if ([v containsString:t]) return YES;
    return NO;
}

static BOOL FBGMViewHasText(UIView *v, NSArray<NSString *> *terms, NSUInteger depth) {
    if (!v || depth > 14) return NO;
    if (FBGMContains(v.accessibilityLabel, terms) ||
        FBGMContains(v.accessibilityIdentifier, terms) ||
        FBGMContains(v.accessibilityValue, terms)) return YES;
    if ([v isKindOfClass:UILabel.class] &&
        FBGMContains(((UILabel *)v).text, terms)) return YES;
    if ([v isKindOfClass:UIButton.class] &&
        FBGMContains([((UIButton *)v) titleForState:UIControlStateNormal], terms)) return YES;
    for (UIView *child in v.subviews)
        if (FBGMViewHasText(child, terms, depth + 1)) return YES;
    return NO;
}

static BOOL FBGMControllerContainsComposer(UIViewController *vc, NSUInteger depth) {
    if (!vc || depth > 12) return NO;
    NSString *name = NSStringFromClass(vc.class).lowercaseString;
    if ([name containsString:@"composer"]) return YES;
    if (FBGMViewHasText(vc.view, @[@"composer-view", @"chế độ xem người biên soạn"], 0)) return YES;
    if (FBGMControllerContainsComposer(vc.presentedViewController, depth + 1)) return YES;
    if ([vc isKindOfClass:UINavigationController.class])
        for (UIViewController *c in ((UINavigationController *)vc).viewControllers)
            if (FBGMControllerContainsComposer(c, depth + 1)) return YES;
    for (UIViewController *c in vc.childViewControllers)
        if (FBGMControllerContainsComposer(c, depth + 1)) return YES;
    return NO;
}

static NSString *FBGMDescribe(UIView *v) {
    NSMutableString *line = [NSMutableString stringWithFormat:@"%@ frame=%@ hidden=%d alpha=%.2f",
        NSStringFromClass(v.class), NSStringFromCGRect(v.frame), v.hidden, v.alpha];
    if (v.accessibilityIdentifier.length) [line appendFormat:@" id=%@", v.accessibilityIdentifier];
    if (v.accessibilityLabel.length) [line appendFormat:@" label=%@", v.accessibilityLabel];
    if (v.accessibilityValue.length) [line appendFormat:@" value=%@", v.accessibilityValue];
    if ([v isKindOfClass:UILabel.class] && ((UILabel *)v).text.length)
        [line appendFormat:@" text=%@", ((UILabel *)v).text];
    if ([v isKindOfClass:UIButton.class]) {
        UIButton *b=(UIButton *)v;
        NSString *t=[b titleForState:UIControlStateNormal];
        if (t.length) [line appendFormat:@" button=%@",t];
        [line appendFormat:@" selected=%d enabled=%d",b.selected,b.enabled];
    }
    if ([v isKindOfClass:UICollectionView.class]) {
        UICollectionView *cv=(UICollectionView *)v;
        [line appendFormat:@" collectionView sections=%ld visibleCells=%lu contentSize=%@",
         (long)cv.numberOfSections,(unsigned long)cv.visibleCells.count,NSStringFromCGSize(cv.contentSize)];
        for (UICollectionViewCell *cell in cv.visibleCells)
            [line appendFormat:@" cell=%@ indexPath=%@ selected=%d",
             NSStringFromClass(cell.class),[cv indexPathForCell:cell],cell.selected];
    }
    return line;
}

static void FBGMWalk(NSMutableString *out, UIView *v, NSUInteger depth, NSUInteger *budget) {
    if (!v || !*budget || depth > 15) return;
    --(*budget);
    NSString *pad=[@"" stringByPaddingToLength:depth*2 withString:@" " startingAtIndex:0];
    [out appendFormat:@"%@%@\n",pad,FBGMDescribe(v)];
    for (UIView *child in v.subviews) FBGMWalk(out,child,depth+1,budget);
}

static void FBGMRunReport(UIWindow *window) {
    NSMutableString *report=[NSMutableString stringWithString:
      @"FBGroupManager 0.5 WINDOW-LEVEL report\n"];
    [report appendFormat:@"Window: %@ frame=%@\n",NSStringFromClass(window.class),NSStringFromCGRect(window.frame)];
    UIViewController *root=window.rootViewController;
    [report appendFormat:@"Root controller: %@\n",
      root ? NSStringFromClass(root.class) : @"(nil)"];
    [report appendFormat:@"Picker text detected: %d\n",
      FBGMViewHasText(window,@[@"thêm nhóm",@"add groups",@"add group",@"chọn nhóm",@"groups to post"],0)];
    NSUInteger budget=1000;
    FBGMWalk(report,window,0,&budget);
    [report appendFormat:@"\nRemaining node budget: %lu",(unsigned long)budget];
    UIPasteboard.generalPasteboard.string=report;
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"FB Group Manager 0.5"
      message:@"Đã sao chép report toàn bộ UIWindow. Hãy gửi nội dung clipboard. Bản này chỉ chẩn đoán, không tự chọn nhóm, không bấm Lưu và không đăng bài."
      preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    UIViewController *presenter=root;
    while (presenter.presentedViewController && !presenter.presentedViewController.isBeingDismissed)
        presenter=presenter.presentedViewController;
    if (presenter && !presenter.presentedViewController) [presenter presentViewController:alert animated:YES completion:nil];
}

static void FBGMInstallOnWindow(UIWindow *window) {
    if (!window || window.hidden || window.alpha < 0.01 || [window viewWithTag:kGMButtonTag]) return;
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    b.tag=kGMButtonTag;
    b.frame=CGRectMake(14,105,54,48);
    b.layer.cornerRadius=14;
    b.backgroundColor=[UIColor colorWithRed:0.10 green:0.38 blue:0.92 alpha:0.97];
    [b setTitle:@"GM" forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont boldSystemFontOfSize:16];
    b.accessibilityLabel=@"FB Group Manager";
    __weak UIWindow *weakWindow=window;
    [b addAction:[UIAction actionWithHandler:^(__kindof UIAction *action) {
        UIWindow *w=weakWindow;
        if (w) FBGMRunReport(w);
    }] forControlEvents:UIControlEventTouchUpInside];
    [window addSubview:b];
}

%hook UIWindow
- (void)layoutSubviews {
    %orig;
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
    if (gInstalling) return;
    UIViewController *root=self.rootViewController;
    if (!FBGMControllerContainsComposer(root,0)) return;
    gInstalling=YES;
    FBGMInstallOnWindow(self);
    UIView *button=[self viewWithTag:kGMButtonTag];
    if (button) [self bringSubviewToFront:button];
    gInstalling=NO;
}
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
        NSLog(@"[FBGroupManager 0.5] loaded; window-level composer overlay enabled");
    }
}

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static const void *kButtonKey = &kButtonKey;
static NSString * const kPrefix = @"[FBGroupManager 0.3]";
static BOOL FBGMTextMatches(NSString *s) {
    if (![s isKindOfClass:NSString.class] || s.length == 0) return NO;
    NSString *v = s.lowercaseString;
    NSArray *terms = @[@"thêm nhóm", @"add groups", @"add group",
                       @"groups to post", @"share to groups",
                       @"chọn nhóm", @"group picker"];
    for (NSString *term in terms) if ([v containsString:term]) return YES;
    return NO;
}
static BOOL FBGMViewHasPickerText(UIView *v, NSUInteger depth) {
    if (!v || depth > 9) return NO;
    if (FBGMTextMatches(v.accessibilityLabel) ||
        FBGMTextMatches(v.accessibilityIdentifier) ||
        FBGMTextMatches(v.accessibilityValue)) return YES;
    if ([v isKindOfClass:UILabel.class] && FBGMTextMatches(((UILabel *)v).text)) return YES;
    if ([v isKindOfClass:UIButton.class] &&
        FBGMTextMatches([(UIButton *)v titleForState:UIControlStateNormal])) return YES;
    for (UIView *child in v.subviews)
        if (FBGMViewHasPickerText(child, depth + 1)) return YES;
    return NO;
}
static BOOL FBGMIsPicker(UIViewController *vc) {
    NSString *n = NSStringFromClass(vc.class).lowercaseString;
    if ([n containsString:@"group"] &&
        ([n containsString:@"picker"] || [n containsString:@"crosspost"] ||
         [n containsString:@"shareto"])) return YES;
    if (FBGMTextMatches(vc.title)) return YES;
    return FBGMViewHasPickerText(vc.view, 0);
}
static void FBGMAppendView(NSMutableString *s, UIView *v, NSUInteger depth, NSUInteger *budget) {
    if (!v || !*budget || depth > 8) return;
    --(*budget);
    NSString *pad = [@"" stringByPaddingToLength:depth*2 withString:@" " startingAtIndex:0];
    [s appendFormat:@"%@%@ frame=%@ hidden=%d", pad, NSStringFromClass(v.class),
     NSStringFromCGRect(v.frame), v.hidden];
    if (v.accessibilityIdentifier.length) [s appendFormat:@" id=%@", v.accessibilityIdentifier];
    if (v.accessibilityLabel.length) [s appendFormat:@" label=%@", v.accessibilityLabel];
    if (v.accessibilityValue.length) [s appendFormat:@" value=%@", v.accessibilityValue];
    if ([v isKindOfClass:UILabel.class] && ((UILabel *)v).text.length)
        [s appendFormat:@" text=%@", ((UILabel *)v).text];
    if ([v isKindOfClass:UIButton.class]) {
        NSString *t=[(UIButton *)v titleForState:UIControlStateNormal];
        if (t.length) [s appendFormat:@" button=%@",t];
        [s appendFormat:@" selected=%d",((UIButton *)v).selected];
    }
    [s appendString:@"\n"];
    for (UIView *c in v.subviews) FBGMAppendView(s,c,depth+1,budget);
}
static NSString *FBGMReport(UIViewController *vc) {
    NSMutableString *s=[NSMutableString stringWithFormat:@"FBGM 0.3 runtime report\nController: %@\nTitle: %@\n",
                        NSStringFromClass(vc.class),vc.title ?: @"(nil)"];
    NSUInteger budget=260;
    FBGMAppendView(s,vc.view,0,&budget);
    [s appendFormat:@"\nRemaining node budget: %lu",(unsigned long)budget];
    return s;
}
static void FBGMShow(UIViewController *vc) {
    NSString *report=FBGMReport(vc);
    UIPasteboard.generalPasteboard.string=report;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"FB Group Manager 0.3"
      message:@"Đã sao chép báo cáo giao diện vào clipboard. Gửi nội dung này cho ChatGPT để xác định chính xác control và callback chọn nhóm.\n\nBản này là bản chẩn đoán; chưa tự tích nhóm." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    if (vc.presentedViewController == nil) [vc presentViewController:a animated:YES completion:nil];
}
%hook UIViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
    if (!FBGMIsPicker(self)) return;
    if ([objc_getAssociatedObject(self,kButtonKey) boolValue]) return;
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    b.frame=CGRectMake(14,105,54,48);
    b.layer.cornerRadius=14;
    b.backgroundColor=[UIColor colorWithRed:0.10 green:0.38 blue:0.92 alpha:0.96];
    [b setTitle:@"GM" forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont boldSystemFontOfSize:16];
    b.accessibilityLabel=@"FB Group Manager";
    __weak UIViewController *weakVC=self;
    [b addAction:[UIAction actionWithHandler:^(__kindof UIAction *action) {
        UIViewController *strongVC=weakVC;
        if (strongVC) FBGMShow(strongVC);
    }] forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    objc_setAssociatedObject(self,kButtonKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSLog(@"%@ picker detected: %@",kPrefix,NSStringFromClass(self.class));
}
%end
%ctor {
 @autoreleasepool {
  if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
  NSLog(@"%@ loaded",kPrefix);
 }
}

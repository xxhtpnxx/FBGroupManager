#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static NSString * const kSetsKey = @"FBGM_GroupSets_v1";
static NSString * const kLastScanKey = @"FBGM_LastPickerScan_v1";

static BOOL FBGMContainsPickerName(UIViewController *vc) {
    NSString *n = NSStringFromClass(vc.class);
    return [n containsString:@"FBComposerGroupsCrosspostingPickerController"] ||
           [n containsString:@"FBShareToGroupsSearchController"] ||
           [n containsString:@"ShareToGroups"];
}

static NSString *FBGMDescribeView(UIView *v, NSUInteger depth, NSUInteger *budget) {
    if (!v || *budget == 0 || depth > 7) return @"";
    (*budget)--;
    NSMutableString *s = [NSMutableString string];
    NSString *pad = [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0];
    [s appendFormat:@"%@%@ frame=%@ hidden=%d alpha=%.2f",
      pad, NSStringFromClass(v.class), NSStringFromCGRect(v.frame), v.hidden, v.alpha];

    if (v.accessibilityIdentifier.length) [s appendFormat:@" a11yID=%@", v.accessibilityIdentifier];
    if (v.accessibilityLabel.length) [s appendFormat:@" a11yLabel=%@", v.accessibilityLabel];
    if (v.accessibilityValue.length) [s appendFormat:@" a11yValue=%@", v.accessibilityValue];

    if ([v isKindOfClass:UILabel.class]) {
        NSString *t = ((UILabel *)v).text;
        if (t.length) [s appendFormat:@" text=%@", [t stringByReplacingOccurrencesOfString:@"\\n" withString:@" "]];
    } else if ([v isKindOfClass:UIButton.class]) {
        NSString *t = [(UIButton *)v titleForState:UIControlStateNormal];
        if (t.length) [s appendFormat:@" buttonTitle=%@", t];
        [s appendFormat:@" enabled=%d selected=%d", ((UIButton *)v).enabled, ((UIButton *)v).selected];
    } else if ([v isKindOfClass:UIControl.class]) {
        UIControl *c = (UIControl *)v;
        [s appendFormat:@" controlEnabled=%d selected=%d", c.enabled, c.selected];
    }
    [s appendString:@"\n"];
    for (UIView *child in v.subviews) [s appendString:FBGMDescribeView(child, depth + 1, budget)];
    return s;
}

static NSString *FBGMScan(UIViewController *vc) {
    NSMutableString *out = [NSMutableString stringWithFormat:
      @"FB Group Manager runtime scan\nController: %@\nTitle: %@\n",
      NSStringFromClass(vc.class), vc.title ?: @"(nil)"];
    NSUInteger budget = 450;
    [out appendString:FBGMDescribeView(vc.view, 0, &budget)];
    [out appendFormat:@"\n[truncated if node budget exhausted; remaining=%lu]\n", (unsigned long)budget];
    return out;
}

static void FBGMShow(UIViewController *host) {
    NSArray *sets = [[NSUserDefaults standardUserDefaults] objectForKey:kSetsKey] ?: @[];
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"FB Group Manager 0.2"
      message:[NSString stringWithFormat:@"Đã lưu %lu bộ nhóm.\nChọn Quét màn hình để lấy class/label/accessibility của danh sách nhóm. Bản này chưa tự tích nhóm.", (unsigned long)sets.count]
      preferredStyle:UIAlertControllerStyleActionSheet];

    [a addAction:[UIAlertAction actionWithTitle:@"Quét màn hình nhóm" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *act) {
        NSString *report = FBGMScan(host);
        [[NSUserDefaults standardUserDefaults] setObject:report forKey:kLastScanKey];
        NSLog(@"[FBGroupManager][SCAN]\n%@", report);
        UIAlertController *r = [UIAlertController alertControllerWithTitle:@"Đã quét giao diện"
          message:[NSString stringWithFormat:@"Đã ghi thông tin runtime vào log.\nController: %@\nMở log thiết bị để gửi nội dung [FBGroupManager][SCAN].", NSStringFromClass(host.class)]
          preferredStyle:UIAlertControllerStyleAlert];
        [r addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [host presentViewController:r animated:YES completion:nil];
    }]];

    [a addAction:[UIAlertAction actionWithTitle:@"Tạo bộ 8 nhóm mẫu" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *act) {
        NSMutableArray *all = [sets mutableCopy];
        NSMutableArray *rows = [NSMutableArray array];
        for (NSUInteger i=1; i<=8; i++) {
            [rows addObject:@{@"name":[NSString stringWithFormat:@"Nhóm %lu",(unsigned long)i],
                              @"groupID":@"", @"enabled":@YES}];
        }
        [all addObject:@{@"id":NSUUID.UUID.UUIDString,
                         @"name":[NSString stringWithFormat:@"Bộ %lu",(unsigned long)all.count+1],
                         @"groups":rows}];
        [[NSUserDefaults standardUserDefaults] setObject:all forKey:kSetsKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        UIAlertController *r = [UIAlertController alertControllerWithTitle:@"Đã tạo bộ mẫu"
          message:@"Bộ mẫu chỉ là khung dữ liệu. Cần điền group ID thật trước khi bật tự chọn."
          preferredStyle:UIAlertControllerStyleAlert];
        [r addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [host presentViewController:r animated:YES completion:nil];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    a.popoverPresentationController.sourceView = host.view;
    a.popoverPresentationController.sourceRect = CGRectMake(host.view.bounds.size.width/2, host.view.bounds.size.height/2, 1, 1);
    [host presentViewController:a animated:YES completion:nil];
}

%hook UIViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (!FBGMContainsPickerName(self)) return;
    if ([objc_getAssociatedObject(self, @selector(FBGM_button)) boolValue]) return;
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(14, 105, 52, 52);
    b.layer.cornerRadius = 26;
    b.backgroundColor = [UIColor colorWithRed:0.12 green:0.40 blue:0.94 alpha:0.96];
    [b setTitle:@"GM" forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    b.accessibilityLabel = @"FB Group Manager";
    [b addTarget:self action:@selector(FBGM_open:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    objc_setAssociatedObject(self, @selector(FBGM_button), @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
%new
- (void)FBGM_open:(id)sender { FBGMShow(self); }
%end

%ctor {
  @autoreleasepool {
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
    NSLog(@"[FBGroupManager] 0.2 loaded");
  }
}

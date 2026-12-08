#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static const void *kButtonKey = &kButtonKey;
static NSString * const kPrefix = @"[FBGroupManager 0.4]";
static NSInteger const kGMButtonTag = 0x4642474D;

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
    if (!v || depth > 12) return NO;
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

static NSString *FBGMSafeString(id value) {
    if ([value isKindOfClass:NSString.class]) return (NSString *)value;
    if ([value respondsToSelector:@selector(stringValue)]) return [value stringValue];
    return nil;
}

static void FBGMAppendAccessibilityElement(NSMutableString *s, id element,
                                             NSUInteger depth, NSUInteger *budget,
                                             NSHashTable *seen) {
    if (!element || !*budget || depth > 12 || [seen containsObject:element]) return;
    [seen addObject:element];
    --(*budget);

    NSString *pad = [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0];
    NSString *label = nil, *value = nil, *identifier = nil;
    CGRect frame = CGRectZero;

    @try {
        if ([element respondsToSelector:@selector(accessibilityLabel)])
            label = FBGMSafeString([element accessibilityLabel]);
        if ([element respondsToSelector:@selector(accessibilityValue)])
            value = FBGMSafeString([element accessibilityValue]);
        if ([element respondsToSelector:@selector(accessibilityIdentifier)])
            identifier = FBGMSafeString([element accessibilityIdentifier]);
        if ([element respondsToSelector:@selector(accessibilityFrame)])
            frame = [element accessibilityFrame];
    } @catch (__unused NSException *e) {}

    [s appendFormat:@"%@AX %@ frame=%@", pad, NSStringFromClass([element class]),
                    NSStringFromCGRect(frame)];
    if (identifier.length) [s appendFormat:@" id=%@", identifier];
    if (label.length) [s appendFormat:@" label=%@", label];
    if (value.length) [s appendFormat:@" value=%@", value];
    [s appendString:@"\n"];

    // UIKit accessibility containers expose their accessibility children through
    // public UIAccessibilityContainer methods. This also probes ComponentKit hosts.
    @try {
        if ([element respondsToSelector:@selector(accessibilityElementCount)] &&
            [element respondsToSelector:@selector(accessibilityElementAtIndex)]) {
            NSInteger count = [element accessibilityElementCount];
            if (count > 0) {
                NSInteger limit = MIN(count, 120);
                [s appendFormat:@"%@  accessibilityChildren=%ld\n", pad, (long)count];
                for (NSInteger i = 0; i < limit && *budget; i++) {
                    id child = [element accessibilityElementAtIndex:i];
                    FBGMAppendAccessibilityElement(s, child, depth + 1, budget, seen);
                }
            }
        }
    } @catch (__unused NSException *e) {}
}

static void FBGMAppendView(NSMutableString *s, UIView *v, NSUInteger depth,
                           NSUInteger *budget, NSHashTable *seenViews,
                           NSHashTable *seenAX) {
    if (!v || !*budget || depth > 12 || [seenViews containsObject:v]) return;
    [seenViews addObject:v];
    --(*budget);

    NSString *pad = [@"" stringByPaddingToLength:depth * 2 withString:@" " startingAtIndex:0];
    [s appendFormat:@"%@%@ frame=%@ hidden=%d alpha=%.2f",
     pad, NSStringFromClass(v.class), NSStringFromCGRect(v.frame), v.hidden, v.alpha];
    if (v.accessibilityIdentifier.length) [s appendFormat:@" id=%@", v.accessibilityIdentifier];
    if (v.accessibilityLabel.length) [s appendFormat:@" label=%@", v.accessibilityLabel];
    if (v.accessibilityValue.length) [s appendFormat:@" value=%@", v.accessibilityValue];
    if ([v isKindOfClass:UILabel.class] && ((UILabel *)v).text.length)
        [s appendFormat:@" text=%@", ((UILabel *)v).text];
    if ([v isKindOfClass:UIButton.class]) {
        NSString *t = [(UIButton *)v titleForState:UIControlStateNormal];
        if (t.length) [s appendFormat:@" button=%@", t];
        [s appendFormat:@" selected=%d enabled=%d",
         ((UIButton *)v).selected, ((UIButton *)v).enabled];
    }
    if ([v isKindOfClass:UICollectionView.class]) {
        UICollectionView *cv = (UICollectionView *)v;
        [s appendFormat:@" collectionView items=%ld sections=%ld visibleCells=%lu contentSize=%@",
         (long)(cv.numberOfSections > 0 ? [cv numberOfItemsInSection:0] : 0), (long)cv.numberOfSections,
         (unsigned long)cv.visibleCells.count, NSStringFromCGSize(cv.contentSize)];
        for (UICollectionViewCell *cell in cv.visibleCells) {
            [s appendFormat:@"\n%@  visibleCell=%@ indexPath=%@ selected=%d",
             pad, NSStringFromClass(cell.class), [cv indexPathForCell:cell], cell.selected];
        }
    }
    [s appendString:@"\n"];

    // Include custom accessibility children that are not represented as UIView subviews.
    if (v.isAccessibilityElement) {
        FBGMAppendAccessibilityElement(s, v, depth + 1, budget, seenAX);
    } else {
        FBGMAppendAccessibilityElement(s, v, depth + 1, budget, seenAX);
    }
    for (UIView *child in v.subviews)
        FBGMAppendView(s, child, depth + 1, budget, seenViews, seenAX);
}

static NSString *FBGMReport(UIViewController *vc) {
    NSMutableString *s = [NSMutableString stringWithFormat:
      @"FBGroupManager 0.4 ComponentKit + Accessibility report\nController: %@\nTitle: %@\n",
      NSStringFromClass(vc.class), vc.title ?: @"(nil)"];
    NSUInteger budget = 520;
    NSHashTable *seenViews = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
    NSHashTable *seenAX = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
    FBGMAppendView(s, vc.view, 0, &budget, seenViews, seenAX);
    [s appendFormat:@"\nRemaining node budget: %lu", (unsigned long)budget];
    return s;
}

static void FBGMShow(UIViewController *vc) {
    NSString *report = FBGMReport(vc);
    UIPasteboard.generalPasteboard.string = report;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"FB Group Manager 0.4"
      message:@"Đã sao chép báo cáo ComponentKit và Accessibility vào clipboard. Gửi toàn bộ nội dung cho ChatGPT. Bản này chỉ quét dữ liệu hiển thị, không tự tích nhóm và không bấm Lưu."
      preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    if (vc.presentedViewController == nil) [vc presentViewController:a animated:YES completion:nil];
}

%hook UIViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (![[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
    if (!FBGMIsPicker(self)) return;
    if ([objc_getAssociatedObject(self, kButtonKey) boolValue]) return;

    UIWindow *window = self.view.window;
    if (window && [window viewWithTag:kGMButtonTag]) return;

    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.tag = kGMButtonTag;
    b.frame = CGRectMake(14, 105, 54, 48);
    b.layer.cornerRadius = 14;
    b.backgroundColor = [UIColor colorWithRed:0.10 green:0.38 blue:0.92 alpha:0.96];
    [b setTitle:@"GM" forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    b.accessibilityLabel = @"FB Group Manager";
    __weak UIViewController *weakVC = self;
    [b addAction:[UIAction actionWithHandler:^(__kindof UIAction *action) {
        UIViewController *strongVC = weakVC;
        if (strongVC) FBGMShow(strongVC);
    }] forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    objc_setAssociatedObject(self, kButtonKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSLog(@"%@ picker detected: %@", kPrefix, NSStringFromClass(self.class));
}
%end

%ctor {
    @autoreleasepool {
        if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.facebook.Facebook"]) return;
        NSLog(@"%@ loaded", kPrefix);
    }
}

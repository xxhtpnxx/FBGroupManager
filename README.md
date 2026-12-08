# FB Group Manager 0.2.0 — runtime diagnostic build

Target:
- Facebook 564.0.0 / build 985438427
- iOS 16.5, Dopamine Rootless, ElleKit
- Theos + Logos, arm64/arm64e

## Findings from static IPA inspection
The supplied Mach-O contains these relevant strings/types:
- `FBComposerGroupsCrosspostingPickerController`
- `FBShareToGroupsSearchController`
- `FBGroupCrosspostingListItemFragment`
- `FBGroupPickerItemFragment`
- `FBGroupPickerSelectionResult`
- `FBGroupCrosspostingManager`
- A C++ props layout string for `FBGroupCrosspostingManagerProps` containing:
  `title`, `groupID`, `session`, `updateHandler`, `compositionID`,
  `showSelectedSection`, `showInBottomSheet`, `isEditComposer`.

These are static binary strings/type metadata, not proof of callable Objective-C selectors or a supported way to mutate selection.

## 0.2 functionality
- Adds GM floating button on likely group-picker controller screens.
- "Quét màn hình nhóm" recursively records visible UIKit view classes,
  frames, accessibility identifiers/labels/values, UILabel text, UIButton
  titles and selected/enabled states.
- Writes the report to unified device log with prefix `[FBGroupManager][SCAN]`.
- Creates a sample 8-entry set in NSUserDefaults.

## Build
```sh
make clean package
```
Install the generated rootless package with Sileo/Zebra. Restart Facebook.

## Test / collect diagnostics
1. Open the Facebook cross-post group picker.
2. Tap GM -> Quét màn hình nhóm.
3. Collect the device log entries containing `[FBGroupManager][SCAN]`.
4. Send the log text back for selector/model mapping.

This build intentionally does NOT auto-select groups, tap checkboxes, press Save,
call GraphQL mutations, or publish. Implementing that safely requires confirmed
runtime model identifiers and the actual selection callback/action from this build.


## GitHub Actions build (không cần Mac/Linux riêng)

1. Tạo repository GitHub mới, ví dụ `FBGroupManager`.
2. Upload toàn bộ nội dung thư mục này lên repository, giữ nguyên thư mục `.github/workflows/build.yml`.
3. Mở tab **Actions** và bật workflow nếu GitHub yêu cầu.
4. Chọn **Build FB Group Manager (Rootless)** → **Run workflow**.
5. Khi chạy xong, mở lần chạy đó và tải Artifact `FBGroupManager-rootless-deb`.
6. Giải nén Artifact để lấy file `.deb`, sau đó chuyển sang iPhone và cài bằng Sileo/Zebra.

Workflow dùng runner macOS của GitHub để cài Theos + SDK rồi chạy `make clean package`.
Nếu build thất bại, mở log job và gửi phần lỗi màu đỏ/đoạn cuối log để xử lý.

Lưu ý: build thành công chỉ xác nhận tạo được gói cài; không chứng minh tweak đã hoạt động trên Facebook. Bản 0.2.0 vẫn chỉ quét giao diện và ghi log, chưa tự tích nhóm.

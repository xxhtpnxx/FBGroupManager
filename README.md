# FB Group Manager 0.3.0 — picker detection diagnostic

Target configuration: Facebook 564.0.0, iOS 16.5, Dopamine Rootless / ElleKit.

## What changed from 0.2.0
- Broader picker detection: controller class, controller title, visible UILabel text, UIButton title and accessibility fields.
- The GM button appears only when picker-like text/class is detected.
- Tapping GM copies a bounded UIKit hierarchy report to the clipboard and displays a confirmation.
- This build does **not** auto-select groups yet. We need the real runtime hierarchy and the Facebook selection callback/model identifier before implementing that safely.

## Build
GitHub Actions: run `Build FB Group Manager` and download artifact `FBGroupManager-deb`.

Manual:
```sh
make clean package FINALPACKAGE=1
```

## Test
1. Install 0.3.0 and restart Facebook.
2. Open the exact “Thêm nhóm” picker.
3. If GM appears, tap it; the report is copied.
4. Paste the report into ChatGPT.
5. If GM still does not appear, send a screenshot and we will adjust detection from the actual controller evidence.

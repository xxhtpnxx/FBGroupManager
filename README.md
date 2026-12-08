# FBGroupManager 0.5.0 — Window-level diagnostic overlay

Target: Facebook iOS app (`com.facebook.Facebook`), Theos rootless / ElleKit.

## Why 0.5.0
The group picker is presented as a modal inside the composer. Previous builds attached the GM button to a detected view controller, so it could be absent or attached to the wrong layer. This build hooks `UIWindow layoutSubviews`, detects a composer in the root/presented controller hierarchy, and places one GM button directly on the app window. It brings the button to the front after window layout, so it remains reachable over the picker sheet.

## GM action
Copies a bounded report of the active `UIWindow` view hierarchy, including visible UIKit labels, accessibility metadata, buttons, and collection-view visible cell/index metadata.

## Safety / limitations
- Diagnostic only. Does not select groups, invoke Facebook private APIs, press Save, or publish.
- Uses public UIKit APIs. Facebook's ComponentKit may not expose group IDs or checkbox state through UIKit/accessibility; if not exposed, report will show the visible host structure only.
- The overlay is enabled only while a composer controller is present in the Facebook controller hierarchy.
- Device testing is still pending.

## Build
Run `Build FB Group Manager` in GitHub Actions and download the `FBGroupManager-deb` artifact. Manual: `make clean package FINALPACKAGE=1`.

# FB Group Manager 0.4.0 — ComponentKit / Accessibility diagnostic

Target configuration: Facebook 564.0.0, iOS 16.5, Dopamine Rootless / ElleKit.

## Changes from 0.3.0
- Expands the runtime report budget and traversal depth.
- Traverses UIKit subviews and public `UIAccessibilityContainer` children.
- Captures accessibility labels, values, identifiers, frames, and visible `UICollectionView` cell/index metadata when present.
- Adds visible collection-view section/item counts and content size.
- Prevents adding a second GM button to the same visible window.
- Keeps the tool diagnostic only: it does not select groups, press Save, or publish.

## Important limitation
Facebook's `CKCollectionView` is a ComponentKit view. The report can only expose data made available through its public UIKit view and accessibility interfaces. It does not inspect private ComponentKit internals, infer hidden group IDs, or invoke Facebook's private selection callbacks. If group rows are not exposed through accessibility, a further runtime capture from the actual row interaction will be needed.

## Build
GitHub Actions: run `Build FB Group Manager` and download artifact `FBGroupManager-deb`.

Manual:
```sh
make clean package FINALPACKAGE=1
```

## Test
1. Install 0.4.0 and restart Facebook.
2. Open the exact “Thêm nhóm” picker.
3. Tap GM once and paste the complete report into ChatGPT.
4. Include the lines beginning `AX`, any group names, and the `Remaining node budget` line.

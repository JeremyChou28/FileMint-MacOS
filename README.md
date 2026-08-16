# FileMint

FileMint is a native macOS utility that adds a Finder right-click menu for creating new files in the current folder.

## What it includes

- SwiftUI macOS app for managing file templates.
- Finder Sync extension for Finder contextual menus.
- Built-in templates for txt, md, py, html, js, css, json, docx, pptx, and xlsx.
- Custom file extensions from the app and from the Finder menu.
- Valid blank Office Open XML generation for Word, PowerPoint, and Excel.
- App Sandbox, security-scoped folder bookmarks, cross-process settings sync, and privacy manifests.
- A SwiftPM core module plus a validator executable for non-Xcode verification.

## Project layout

- `FileMint.xcodeproj`: App Store-oriented Xcode project.
- `FileMintApp`: Main SwiftUI macOS app.
- `FileMintFinderExtension`: Finder Sync app extension.
- `Sources/FileMintCore`: Shared creation, settings, templates, bookmarks, and Office document logic.
- `Tools/FileMintValidator`: Command-line validation for core behavior.
- `Tools/IconGenerator`: App icon generation script.

## Build in Xcode

1. Open `FileMint.xcodeproj`.
2. Select the `FileMint` project and set your Apple Developer Team for both targets.
3. Replace bundle identifiers if needed:
   - `com.jianpingzhou.FileMint`
   - `com.jianpingzhou.FileMint.FinderExtension`
4. Build and run the `FileMint` scheme.
5. In FileMint, click `Manage Extension` and enable the Finder extension in System Settings.
6. On first launch, grant your Home folder when prompted. This lets FileMint create files anywhere under your user account, including Desktop, Documents, and Downloads.

## Verify without full Xcode

```sh
swift build
swift run FileMintValidator
swiftc -module-cache-path /tmp/FileMintModuleCache -typecheck Sources/FileMintCore/*.swift FileMintApp/*.swift FileMintApp/Views/*.swift
swiftc -application-extension -module-cache-path /tmp/FileMintModuleCache -typecheck Sources/FileMintCore/*.swift FileMintFinderExtension/FinderSync.swift
```

## macOS permission model

FileMint shows its Finder menu globally by default. File creation still follows macOS sandboxing, TCC, and protected system location rules. For broad coverage, grant access to a parent folder such as your Home folder or a drive. After that single grant, FileMint can create files in folders underneath that parent without asking again.

For a clean install, the recommended setup is:

1. Open FileMint once.
2. Choose `Grant Home Folder` in the setup prompt.
3. Select `/Users/<your-user-name>` in the folder picker.
4. Enable the Finder extension if macOS has not enabled it yet.

## App Store notes

The app ships with:

- App Sandbox entitlements.
- User-selected read-write file access.
- App-scoped security scoped bookmarks.
- `PrivacyInfo.xcprivacy` in both executable bundles.

Before upload, run an Archive build with your own Developer Team. The app and extension deliberately keep separate UserDefaults stores and synchronize configuration with distributed notifications, avoiding App Group container access and its additional privacy authorization on macOS 15 and later. The privacy manifest declares UserDefaults usage with reason `1C8F.1`.

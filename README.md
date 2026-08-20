<p align="center">
  <img src="FileMintApp/Resources/Assets.xcassets/AppIcon.appiconset/FileMintIcon-128.png" width="112" height="112" alt="FileMint app icon">
</p>

<h1 align="center">FileMint</h1>

<p align="center">
  Create text, code, and real Office files from the Finder context menu on macOS.
</p>

<p align="center">
  <a href="README_CN.md">简体中文</a> ·
  <a href="https://github.com/JeremyChou28/FileMint-MacOS/issues/new/choose">Report a bug</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

<p align="center">
  <a href="https://github.com/JeremyChou28/FileMint-MacOS/actions/workflows/ci.yml"><img src="https://github.com/JeremyChou28/FileMint-MacOS/actions/workflows/ci.yml/badge.svg" alt="CI status"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-111111?logo=apple" alt="macOS 13 or later">
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white" alt="Swift 5.9 or later">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea44f" alt="MIT license"></a>
</p>

![FileMint template settings](docs/images/filemint-settings.png)

<p align="center">
  <img src="docs/images/filemint-create-dialog.png" width="640" alt="FileMint create file dialog">
</p>

## Why FileMint?

Finder can create folders, but it does not provide a general-purpose **New File** action. FileMint adds one where it belongs: the right-click menu of the folder you are already working in.

- Create files directly on the Desktop or in any Finder folder.
- Use built-in templates for `txt`, `md`, `py`, `html`, `js`, `css`, and `json`.
- Generate valid blank `docx`, `pptx`, and `xlsx` Office Open XML documents.
- Add any valid custom extension, such as `toml`, `yaml`, `go`, or `rs`.
- Customize text templates with `{{name}}` and `{{date}}` placeholders.
- Keep existing files safe with automatic numbered names on conflicts.
- Open Terminal at the current Finder location.
- Configure everything in the main app; normal file creation only shows a compact filename dialog.

## Project Status

FileMint is functional and under active development. The repository currently distributes **source code only**; there is no official signed and notarized binary release yet. Until one is published on the [Releases page](https://github.com/JeremyChou28/FileMint-MacOS/releases), install FileMint by building it with your own Apple development signing identity.

## Requirements

| Requirement | Version |
| --- | --- |
| macOS | 13 Ventura or later |
| Xcode | 16 or a compatible newer version |
| Swift | 5.9 or later |
| Apple account | Required for a signed local build and Finder extension testing |

The app supports both Apple silicon and Intel Macs when built with the appropriate Xcode destination.

## Install From Source

### 1. Clone and open the project

```sh
git clone https://github.com/JeremyChou28/FileMint-MacOS.git
cd FileMint-MacOS
open FileMint.xcodeproj
```

### 2. Configure signing

In Xcode, open **Signing & Capabilities** for both targets:

- `FileMint`
- `FileMintFinderExtension`

Select your Apple Development Team and keep **Automatically manage signing** enabled. If Xcode reports that the identifiers are unavailable, replace them with unique values owned by your team, for example:

```text
com.yourname.FileMint
com.yourname.FileMint.FinderExtension
```

The extension identifier should remain a child of the app identifier.

### 3. Build and run

Select the `FileMint` scheme, choose **My Mac**, and press **Run**. For a stable local installation, build the Release configuration, locate `FileMint.app` in Xcode's Products folder, and place it in `/Applications`.

Do not move only the Finder extension: it must remain embedded inside `FileMint.app`.

### 4. Complete first-run setup

1. Open FileMint once.
2. Grant access to your Home folder, or add only the folders where FileMint should create files.
3. Click **Manage Extension** and enable the FileMint Finder extension in System Settings.
4. Restart Finder if the context menu does not appear immediately.
5. Right-click an empty area in Finder and choose **New File with FileMint**.

## Development

Run the full local verification suite from the repository root:

```sh
make verify
```

The individual commands are:

```sh
make test       # SwiftPM unit tests
make validate   # file creation and Office archive validation
make build      # unsigned Debug compilation of the app and extension
```

`make build` proves that both macOS targets compile, but it intentionally disables code signing. Use Xcode with your own Team for end-to-end Finder extension testing.

## Supported File Types

| Template | Extension | Output |
| --- | --- | --- |
| Text File | `.txt` | Empty text file |
| Markdown | `.md` | Markdown document with a filename heading |
| Python | `.py` | Script with a Python shebang |
| HTML | `.html` | Minimal HTML5 page |
| JavaScript | `.js` | JavaScript starter file |
| CSS | `.css` | CSS starter file |
| JSON | `.json` | JSON object starter file |
| Word Document | `.docx` | Valid blank Word document |
| PowerPoint | `.pptx` | Valid blank PowerPoint presentation |
| Excel Workbook | `.xlsx` | Valid workbook with one worksheet |

Custom templates can use any extension accepted by FileMint's extension validator.

## How It Works

```mermaid
flowchart LR
    A["Finder context menu"] --> B["Finder Sync extension"]
    B --> C["filemint:// request"]
    C --> D["Compact filename dialog"]
    D --> E["FileMintCore"]
    E --> F["New file in target folder"]
```

| Component | Responsibility |
| --- | --- |
| `FileMintApp` | SwiftUI settings UI, folder permissions, and the quick-create window |
| `FileMintFinderExtension` | Finder Sync context menu and target folder discovery |
| `Sources/FileMintCore` | Templates, filename validation, file creation, bookmarks, and Office generation |
| `Tests/FileMintCoreTests` | Core behavior and Office package tests |
| `Tools/FileMintValidator` | Standalone validation of generated files and conflict handling |

The app and extension use separate `UserDefaults` stores and synchronize configuration with distributed notifications. This avoids an App Group dependency and its additional data-access prompt on recent macOS versions.

## Permissions and Privacy

FileMint is sandboxed. It can show its Finder menu broadly, but it can only write to folders that macOS permits it to access. Granting a parent folder allows FileMint to work in its child folders through a security-scoped bookmark.

FileMint does not collect analytics, track users, connect to a server, or upload filenames, templates, or file contents. Privacy manifests are included in both executable bundles.

## Troubleshooting

### The Finder menu is missing

- Open FileMint and confirm that **Finder extension on** is displayed.
- Use **Manage Extension** to enable it in System Settings.
- Restart Finder with `killall Finder`, or sign out and back in.
- Make sure only one development copy of FileMint is registered.

### The filename dialog does not open

- Keep the complete app bundle in `/Applications/FileMint.app` for stable local testing.
- Open FileMint once so Launch Services can register the `filemint://` URL handler.
- Rebuild both targets after changing either bundle identifier.

### A file cannot be created in a folder

- Add that folder, or a parent folder, under **Finder Access** in FileMint.
- Protected system locations may remain unavailable even when the Finder menu is visible.
- Check that the destination is writable by your macOS user.

More setup details are available in the [Chinese guide](README_CN.md). App Store maintainers should also read [AppStoreSubmission.md](AppStoreSubmission.md).

## Contributing

Bug reports, feature proposals, documentation improvements, and pull requests are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md), and use the repository's issue forms so reports include the macOS and installation details needed to reproduce them.

Please report security-sensitive issues through the private process in [SECURITY.md](SECURITY.md).

## License

FileMint is available under the [MIT License](LICENSE).

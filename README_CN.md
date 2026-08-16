# FileMint

FileMint 是一款原生 macOS 文件创建工具。安装并启用 Finder 扩展后，可以在桌面或任意 Finder 文件夹中通过右键菜单创建常用文本文件、Office 文档或自定义后缀文件。

## 项目路径

本机源码位于：

```text
/Users/jianpingzhou/Documents/Playground/FileMint
```

当前安装的 App 位于：

```text
/Applications/FileMint.app
```

## 核心功能

- 在桌面和 Finder 文件夹中提供 `New File with FileMint` 右键菜单。
- 支持输入文件名后按回车直接创建文件。
- 右键创建结束后自动关闭输入窗口，不额外打开主 App 设置窗口。
- 内置 `txt`、`md`、`py`、`html`、`js`、`css`、`json` 模板。
- 支持创建有效的 `docx`、`pptx` 和 `xlsx` Office Open XML 文档。
- 支持用户添加任意合法文件后缀，例如 `toml`、`yaml`、`go` 或 `rs`。
- 支持自定义文本模板，并可使用 `{{name}}` 和 `{{date}}` 占位符。
- 文件重名时自动创建带编号的新文件，避免覆盖已有内容。
- 主 App 用于管理模板、文件夹权限和通用设置，日常右键创建时无需保持打开。

## 使用方法

1. 在桌面空白区域或 Finder 文件夹中单击鼠标右键。
2. 选择 `New File with FileMint`。
3. 选择需要创建的文件类型，或选择自定义后缀。
4. 在弹出的输入窗口中填写文件名。
5. 按回车创建文件，窗口随后自动关闭。

如未看到右键菜单，请打开 FileMint 主 App，通过扩展管理入口确认 Finder 扩展已经启用。也可以前往 macOS“系统设置”中的扩展管理页面检查 Finder 扩展状态。

## 内置文件类型

| 类型 | 后缀 | 说明 |
| --- | --- | --- |
| Text File | `.txt` | 空白文本文件 |
| Markdown | `.md` | 包含文件名标题的 Markdown 文件 |
| Python | `.py` | 包含 Python shebang 的脚本 |
| HTML | `.html` | 基础 HTML5 页面 |
| JavaScript | `.js` | 基础 JavaScript 文件 |
| CSS | `.css` | 基础样式文件 |
| JSON | `.json` | 基础 JSON 文件 |
| Word Document | `.docx` | 有效的空白 Word 文档 |
| PowerPoint | `.pptx` | 有效的空白 PowerPoint 演示文稿 |
| Excel Workbook | `.xlsx` | 包含一个工作表的 Excel 工作簿 |

## 技术架构

- Swift 与 SwiftUI 构建的原生 macOS App。
- Finder Sync Extension 提供 Finder 右键菜单。
- AppKit 独立输入窗口负责快速创建流程。
- `FileMintCore` 共享文件名校验、模板、文件创建和 Office Open XML 生成逻辑。
- App 与 Finder 扩展使用独立的 `UserDefaults`，通过分布式通知同步模板和设置。
- 不依赖 App Group，避免 macOS 15 及更高版本出现额外的“其他 App 数据”隐私授权提示。
- App Store 构建使用 App Sandbox、安全作用域书签和隐私清单。

## 项目结构

```text
FileMint/
├── FileMint.xcodeproj/             # Xcode 工程
├── FileMintApp/                    # 主 App、设置界面和快速创建窗口
├── FileMintFinderExtension/        # Finder Sync 右键扩展
├── Sources/FileMintCore/           # 核心业务逻辑与 Office 文档生成器
├── Tests/FileMintCoreTests/        # SwiftPM 单元测试
├── Tools/FileMintValidator/        # 核心功能命令行验证器
├── Tools/IconGenerator/            # App 图标生成工具
├── AppStoreSubmission.md           # App Store 提交检查清单
├── README.md                       # 英文说明
└── README_CN.md                    # 中文说明
```

## 开发环境

- macOS 13 或更高版本。
- Xcode 16 或兼容版本。
- Swift 5.9 或更高版本。
- 如需发布到 App Store，需要有效的 Apple Developer Team。

## 使用 Xcode 构建

1. 在终端进入项目目录：

   ```sh
   cd /Users/jianpingzhou/Documents/Playground/FileMint
   ```

2. 打开工程：

   ```sh
   open FileMint.xcodeproj
   ```

3. 在 Xcode 中为 `FileMint` 和 `FileMintFinderExtension` 两个 Target 选择 Apple Developer Team。

4. 如需使用自己的标识符，请同步修改：

   ```text
   com.jianpingzhou.FileMint
   com.jianpingzhou.FileMint.FinderExtension
   ```

5. 选择 `FileMint` Scheme 和 `My Mac`，然后运行工程。

6. 首次运行后启用 Finder 扩展，并按提示授予需要创建文件的文件夹权限。

## 命令行构建与验证

使用完整 Xcode 工具链构建：

```sh
cd /Users/jianpingzhou/Documents/Playground/FileMint
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project FileMint.xcodeproj \
  -scheme FileMint \
  -configuration Debug \
  build
```

运行核心验证器：

```sh
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift \
  run --disable-sandbox FileMintValidator
```

运行 SwiftPM 测试：

```sh
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift \
  test --disable-sandbox
```

验证器会检查文件重名处理、Office 文件 ZIP 完整性，以及 PowerPoint 主题、母版和幻灯片尺寸等关键 PresentationML 结构。

## macOS 权限模型

Finder 右键菜单可以在所有普通 Finder 位置显示，但文件创建仍受 macOS 沙盒、TCC 和受保护目录规则限制。

对于 App Store 沙盒版本，建议首次打开 FileMint 时授予用户主目录或常用父目录。授予父目录后，其下的桌面、文稿、下载和项目子目录通常无需重复授权。

FileMint 不收集用户数据、不进行跟踪，也不上传创建的文件、文件名或模板内容。主 App 与 Finder 扩展均包含 `PrivacyInfo.xcprivacy`。

## Office 文件兼容性

`docx`、`pptx` 和 `xlsx` 不是简单的空文件，而是由 FileMint 生成的 Office Open XML 压缩包。

PowerPoint 生成器包含有效的演示文稿关系、幻灯片、版式、母版、主题和文本样式。旧版本 FileMint 曾生成带非法 `type="wide"` 属性的 PPTX；该问题已经修复。旧文件不会自动更新，需要在 PowerPoint 中修复后保存，或使用新版 FileMint 重新创建。

## App Store 发布

发布前请阅读 [AppStoreSubmission.md](AppStoreSubmission.md)，完成签名、沙盒权限、Finder 扩展、隐私清单和手动 QA 检查。

正式归档时：

1. 为两个 Target 配置正确的 Developer Team 和 Bundle ID。
2. 选择 `Any Mac` 或通用 macOS 目标。
3. 执行 `Product > Archive`。
4. 在 Organizer 中验证归档。
5. 上传到 App Store Connect。

## 常见问题

### Finder 中没有 FileMint 右键菜单

确认 Finder 扩展已经启用，然后重启 Finder 或重新登录 macOS。

### 右键创建后没有出现输入窗口

确认 `/Applications/FileMint.app` 存在，并检查 Finder 扩展是否仍指向当前安装版本。重新运行主 App 通常可以让 Launch Services 注册 URL 路由。

### 无法在某个文件夹创建文件

该目录可能受 macOS 保护，或 App Store 沙盒版本尚未获得对应父目录的访问权限。请在 FileMint 设置中授予该文件夹或更高层级目录。

### 新建的旧版 PPTX 提示需要修复

确认已经使用最新安装版 FileMint 创建文件。此前生成的 PPTX 可以在 PowerPoint 中选择“修复”并重新保存。

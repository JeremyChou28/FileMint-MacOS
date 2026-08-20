<p align="center">
  <img src="FileMintApp/Resources/Assets.xcassets/AppIcon.appiconset/FileMintIcon-128.png" width="112" height="112" alt="FileMint 应用图标">
</p>

<h1 align="center">FileMint</h1>

<p align="center">
  在 macOS Finder 右键菜单中直接创建文本、代码与真正可用的 Office 文件。
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="https://github.com/JeremyChou28/FileMint-MacOS/issues/new/choose">反馈问题</a> ·
  <a href="CONTRIBUTING.md">参与贡献</a>
</p>

<p align="center">
  <a href="https://github.com/JeremyChou28/FileMint-MacOS/actions/workflows/ci.yml"><img src="https://github.com/JeremyChou28/FileMint-MacOS/actions/workflows/ci.yml/badge.svg" alt="CI 状态"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-111111?logo=apple" alt="支持 macOS 13 及以上版本">
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?logo=swift&logoColor=white" alt="Swift 5.9 及以上版本">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2ea44f" alt="MIT 开源许可证"></a>
</p>

![FileMint 模板设置界面](docs/images/filemint-settings.png)

<p align="center">
  <img src="docs/images/filemint-create-dialog.png" width="640" alt="FileMint 新建文件窗口">
</p>

## 为什么需要 FileMint？

Finder 可以新建文件夹，却没有通用的“新建文件”功能。FileMint 把这个能力放到最自然的位置：当前文件夹的右键菜单中。

- 在桌面或任意 Finder 文件夹中直接新建文件。
- 内置 `txt`、`md`、`py`、`html`、`js`、`css` 和 `json` 模板。
- 生成真正有效的 `docx`、`pptx` 和 `xlsx` Office Open XML 文档。
- 支持 `toml`、`yaml`、`go`、`rs` 等任意合法自定义后缀。
- 支持通过 `{{name}}` 和 `{{date}}` 占位符定制文本模板。
- 文件重名时自动追加编号，不覆盖已有文件。
- 可以从 Finder 直接在当前目录打开终端。
- 主 App 只负责设置；日常创建文件时仅显示简洁的文件名输入窗口。

## 项目状态

FileMint 的核心功能已经可以使用，目前仍在持续开发。仓库现阶段只分发**源代码**，尚未发布经过开发者签名与 Apple 公证的官方安装包。在 [Releases 页面](https://github.com/JeremyChou28/FileMint-MacOS/releases)提供正式版本之前，需要使用自己的 Apple 开发签名从源码安装。

## 环境要求

| 项目 | 要求 |
| --- | --- |
| macOS | 13 Ventura 或更高版本 |
| Xcode | 16 或兼容的新版本 |
| Swift | 5.9 或更高版本 |
| Apple 账户 | 本机签名和测试 Finder 扩展时需要 |

使用 Xcode 选择对应目标后，可以为 Apple 芯片和 Intel Mac 构建。

## 从源码安装

### 1. 克隆并打开工程

```sh
git clone https://github.com/JeremyChou28/FileMint-MacOS.git
cd FileMint-MacOS
open FileMint.xcodeproj
```

### 2. 配置代码签名

在 Xcode 中分别打开下面两个 Target 的 **Signing & Capabilities**：

- `FileMint`
- `FileMintFinderExtension`

为两个 Target 选择自己的 Apple Development Team，并保持 **Automatically manage signing** 开启。如果 Xcode 提示标识符不可用，请改成属于你自己的唯一 Bundle ID，例如：

```text
com.yourname.FileMint
com.yourname.FileMint.FinderExtension
```

Finder 扩展的 Bundle ID 应继续以主 App 的 Bundle ID 为前缀。

### 3. 构建并运行

选择 `FileMint` Scheme 和 **My Mac**，然后点击 **Run**。需要稳定安装到本机时，请构建 Release 配置，在 Xcode 的 Products 目录中找到 `FileMint.app`，再将完整 App 放入 `/Applications`。

不要单独移动 Finder 扩展；它必须保留在 `FileMint.app` 内部。

### 4. 完成首次设置

1. 首次打开 FileMint。
2. 授予用户主目录权限，或只添加希望允许 FileMint 写入的文件夹。
3. 点击 **Manage Extension**，在系统设置中启用 FileMint Finder 扩展。
4. 如果右键菜单没有立即出现，请重新启动 Finder。
5. 在 Finder 文件夹空白处右键，选择 **New File with FileMint**。

## 开发与复现

在仓库根目录运行完整验证：

```sh
make verify
```

也可以分别执行：

```sh
make test       # SwiftPM 单元测试
make validate   # 文件创建及 Office 压缩包结构验证
make build      # 无签名编译主 App 与 Finder 扩展
```

`make build` 用来确认两个 macOS Target 可以正常编译，因此会主动关闭代码签名。需要测试真实 Finder 扩展流程时，请在 Xcode 中配置自己的 Team 后运行。

## 支持的文件类型

| 模板 | 后缀 | 生成内容 |
| --- | --- | --- |
| Text File | `.txt` | 空白文本文件 |
| Markdown | `.md` | 带文件名标题的 Markdown 文档 |
| Python | `.py` | 包含 Python shebang 的脚本 |
| HTML | `.html` | 最小可用的 HTML5 页面 |
| JavaScript | `.js` | JavaScript 初始文件 |
| CSS | `.css` | CSS 初始文件 |
| JSON | `.json` | JSON 对象初始文件 |
| Word Document | `.docx` | 有效的空白 Word 文档 |
| PowerPoint | `.pptx` | 有效的空白 PowerPoint 演示文稿 |
| Excel Workbook | `.xlsx` | 包含一个工作表的有效工作簿 |

自定义模板可以使用 FileMint 后缀校验规则允许的任意扩展名。

## 工作原理

```mermaid
flowchart LR
    A["Finder 右键菜单"] --> B["Finder Sync 扩展"]
    B --> C["filemint:// 请求"]
    C --> D["文件名输入窗口"]
    D --> E["FileMintCore"]
    E --> F["在目标目录创建文件"]
```

| 组件 | 职责 |
| --- | --- |
| `FileMintApp` | SwiftUI 设置界面、文件夹权限与快速创建窗口 |
| `FileMintFinderExtension` | Finder Sync 右键菜单与目标目录识别 |
| `Sources/FileMintCore` | 模板、文件名校验、文件创建、书签和 Office 文档生成 |
| `Tests/FileMintCoreTests` | 核心行为与 Office 文件结构测试 |
| `Tools/FileMintValidator` | 独立验证生成文件及重名处理逻辑 |

主 App 与 Finder 扩展分别使用独立的 `UserDefaults`，并通过分布式通知同步配置。项目不依赖 App Group，从而避免新版 macOS 上额外的数据访问提示。

## 权限与隐私

FileMint 运行在 App Sandbox 中。右键菜单可以广泛显示，但只有经过 macOS 授权的目录才能写入。授予一个父目录后，FileMint 会使用安全作用域书签访问其子目录。

FileMint 不收集统计数据、不跟踪用户、不连接服务器，也不会上传文件名、模板或文件内容。主 App 与 Finder 扩展都包含隐私清单。

## 常见问题

### Finder 中没有右键菜单

- 打开 FileMint，确认左下角显示 **Finder extension on**。
- 点击 **Manage Extension**，在系统设置中启用扩展。
- 执行 `killall Finder` 重启 Finder，或退出并重新登录系统。
- 确认系统中没有同时注册多个开发版本的 FileMint。

### 选择文件类型后没有出现文件名窗口

- 为了稳定测试，请将完整 App 放在 `/Applications/FileMint.app`。
- 至少打开一次 FileMint，让 Launch Services 注册 `filemint://` URL。
- 修改 Bundle ID 后，必须同时重新构建主 App 与 Finder 扩展。

### 无法在某个目录创建文件

- 在 FileMint 的 **Finder Access** 中添加该目录或它的父目录。
- 即使右键菜单可见，部分受保护的系统位置仍可能不可写。
- 检查当前 macOS 用户是否对目标目录具有写权限。

准备 App Store 版本时，请继续阅读 [AppStoreSubmission.md](AppStoreSubmission.md)。

## 参与贡献

欢迎提交 Bug、功能建议、文档改进和 Pull Request。开始开发前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)，提交问题时请使用仓库的 Issue 表单，以便提供 macOS 版本和安装方式等必要信息。

涉及安全的问题请按照 [SECURITY.md](SECURITY.md) 中的私密渠道报告。

## 开源许可

FileMint 使用 [MIT License](LICENSE) 开源。

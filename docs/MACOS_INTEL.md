# c001apk Intel Mac 开发与版本迭代

2026-12-03 · 文档 v1.0 · 增加 Intel Mac 构建、验收和 Git 分支说明。

- [本地构建](#本地构建)
- [验收](#验收)
- [分支与版本](#分支与版本)

## 本地构建

使用 macOS Tahoe 26、Xcode 26.5 Universal 和 Flutter 3.47.7 Intel SDK。通过 Flutter 检查 Mac 工具链。若构建提示本地插件需要 CocoaPods，确保 `pod` 在 `PATH` 中。

从 Git 工作目录执行。脚本使用 `PATH` 中的 Flutter，或从 `FLUTTER_BIN` 读取其绝对路径。若 Xcode 安装在其他位置，可在当前命令设置 `DEVELOPER_DIR`。

```sh
cd apps/flutter
./tool/build_macos_intel.sh 0.1.0 1
```

产物位于 `apps/flutter/build/macos/Build/Products/Release/c001apk.app`。脚本检查应用内 Mach-O 文件的 Intel 架构和本地签名。用 Finder 直接打开这个本机构建包。

## 验收

1. 新安装首次启动时，外框应为 **440 × 956 pt**（包含标题栏）。如果屏幕工作区较短，窗口应完整可见。移动和缩放后重新启动，检查恢复的位置和尺寸。
2. 在小窗浏览推荐、搜索、打开帖子和看评论。将窗口拉宽再缩窄，确认同一篇帖子和滚动位置保留。返回后，信息流停留在之前的位置。
3. 验证底部导航、点赞、评论、收藏和分享的点按，检查登录提示、评论编辑器和菜单是否会被工具栏挡住。分别检查浅色、深色和系统减少透明度。
4. 用游客验收真实浏览和退出；用测试数据验证互动。单独记录网页登录、导出、HDR 和实况图的本机结果。

## 分支与版本

```mermaid
flowchart LR
    A[选择 upstream 发布版本] --> B[更新 macos-intel]
    B --> C[构建并在 Intel Mac 验收]
    C --> D[打 Mac 版标签]
    D --> E[推送分支与标签到 origin]
```

- `origin` 为 `Bllinger/c001apk`，本地 `main` 跟踪 `origin/main`。`upstream` 为 `TG-Twilight/c001apk`。
- `macos-intel` 从上游 `1.5.6-release` 创建，首次使用 `git push -u origin macos-intel` 建立跟踪。后续选定新的上游发布版本后，将它合入 `macos-intel`，完成验收后推送。
- 首版验收通过后，在对应提交打带说明的 `macos-v0.1.0` 标签。说明记录上游基线、改动和实测结果，并把标签和提交推到 `origin`。后续修复提升补丁号，增加功能提升次版本号。用同一提交和版本号构建对应的本机 `.app`。
- Mac 版可以在设置或关于页打开 fork 的标签页查看版本记录。

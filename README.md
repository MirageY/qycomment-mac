# Q音增评助手 macOS 版 v1.0.2

原生 Swift + AppKit + WKWebView 实现（支持 Apple Silicon M 芯片与 Intel Mac 双架构通用），深海蓝白双栏工作台排版，仅支持周深曲目，默认目标歌曲《Edge of the Knife》。

## 使用 GitHub Actions 免费云端编译（无需 Mac）

1. 在你的 GitHub 账号新建一个仓库（**Public 公开仓库完全免费无限时长**，Private 仓库每月也有免费额度）。
2. 把本目录里的所有文件（**注意包含隐藏文件夹 `.github/workflows/build-mac.yml`**）上传或 `git push` 到仓库的 `main` 分支。
3. 打开仓库顶部的 **Actions** 页面 → 点进 **Build macOS Universal DMG** 运行记录（或点右侧 **Run workflow** 手动触发）。
4. 等待约 **30~60 秒** 绿勾完成后，在页面底部的 **Artifacts** 区域点击 **`qycomment-mac-1.0.2-dmg`** 即可下载成品 `qycomment-mac-1.0.2.dmg`！

## 首次在 Mac 上打开说明

因为是本地自签版本（无付费 Apple 开发者公证），若 macOS 提示“无法验证开发者”或“已损坏”：
- 将 `Q音增评助手.app` 拖入「应用程序」后，在 Mac 终端执行一行：
  ```bash
  xattr -cr /Applications/Q音增评助手.app
  ```
- 然后即可正常双击打开。

开发：尼卡

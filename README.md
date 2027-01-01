<p align="center"><img src="docs/icon.png" width="108" alt="HiScale"></p>
<h1 align="center">HiScale</h1>
<p align="center">在 Mac 菜单栏切换 HiDPI 分辨率，调整屏幕亮度。</p>
<p align="center"><a href="https://github.com/iur33/HiScale/releases/latest">下载 macOS 版</a> · <a href="docs/README.en.md">English</a> · <a href="LICENSE">MIT</a></p>

![HiScale 主窗口，选中 1600 × 900 HiDPI、120 Hz](docs/main.png)

## 安装

在 [Releases](https://github.com/iur33/HiScale/releases/latest) 下载文件名含 `arm64` 的 ZIP，解压后将 HiScale.app 放进「应用程序」。界面语言为简体中文。

- 支持目标为 Apple 芯片 Mac，macOS 26.0 及以上。已在 M3、macOS 27.3.1 上测试，其他版本尚未实测。
- 下载包使用本地临时签名，未经 Apple 公证，macOS 可能阻止首次打开。也可以按下文从源码构建。
- 同一发布页提供 SHA256SUMS。若需检查下载是否完整，在两个文件所在目录运行 `shasum -a 256 -c SHA256SUMS`，看到文件名后显示 OK 即为匹配。

## 选择合适的显示模式

<img src="docs/menu.png" width="284" align="right" alt="菜单栏中的缩放与亮度滑块">

HiDPI 会用更多像素绘制文字和图标。例如，截图中 1600 × 900 的桌面以 3200 × 1800 渲染。实际清晰度还取决于面板分辨率和缩放比例。

1. 在主窗口选中显示器，按宽高、刷新率或收藏筛选。镜像时，在镜像主屏调整分辨率。
2. 点击模式试用。15 秒内未确认会尝试恢复。保留的模式持续到应用退出。
3. 菜单栏滑块只列出与当前模式比例和刷新率相同的 HiDPI 档位。向左文字变大，向右桌面空间变多。

**轻负载** 按渲染像素数乘以刷新率估算，不测量实际功耗。主窗口按当前模式筛选，菜单栏在超过启动或接入时的基准前询问。

HiScale 使用 macOS 已提供的模式。如果没有合适的 HiDPI 档位，应用不会创建新模式或改写显示器参数。

<br clear="right">

## 亮度与退出

- 软件亮度用半透明黑色图层调暗画面，镜像屏会一起变暗。100% 表示没有遮罩。外接屏的硬件背光不变。
- 内屏背光使用非公开的 DisplayServices 接口。自动亮度、其他工具和系统更新可能影响读数和写入。0% 可能使内屏变黑，可用键盘调亮键恢复。退出后背光设置可能保留。
- 关闭主窗口后仍可用菜单栏图标打开。点击面板右下角的电源按钮退出。应用在前台时，⌘⌥↑ / ↓ 调整软件亮度，⌘⌥0 恢复软件亮度。

## 从源码构建

安装完整 Xcode 并选中其开发工具。开发环境使用 Xcode 27.3，图标由 Xcode 的 actool 编译。没有第三方包依赖。

```bash
git clone https://github.com/iur33/HiScale.git
cd HiScale
bash build.sh
open HiScale.app
```

`bash check.sh` 需要已登录的图形桌面和在线显示器。它读取模式、模拟背光边界、渲染界面至 .build 并检查显示配置未变。额外传入 `--dim` 才会短暂测试 99% 软件亮度。

欢迎[反馈问题](https://github.com/iur33/HiScale/issues)。请附系统版本、连接方式、镜像状态和复现步骤，移除序列号和其他个人信息。

[MIT 许可证](LICENSE) · 使用 OpenAI Codex 辅助开发，图标原图由 AI 生成。

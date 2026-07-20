<p align="center">
  <img src="assets/icon/app_icon.png" alt="IPTV 应用图标" width="128" />
</p>

# IPTV

一款使用 Flutter 构建的 IPTV 播放器。应用通过网络获取 M3U 播放列表加载频道，提供沉浸式横屏播放、频道切换、播放控制和画面参数调节，并采用 Cupertino 与液态玻璃风格界面。

> [!IMPORTANT]
> 本项目仅提供播放器实现与示例播放列表。请仅使用你拥有合法访问权限的播放源；频道内容及其版权归相应权利人所有。

## 界面预览

<div align="center">
  <img src="screenshots/screenshot_5.webp" width="49%" />
  <img src="screenshots/screenshot_1.webp" width="49%" />
  <img src="screenshots/screenshot_2.webp" width="49%" />
  <img src="screenshots/screenshot_3.webp" width="49%" />
  <img src="screenshots/screenshot_4.webp" width="49%" />
</div>

## 功能

- 通过网络获取 M3U 频道列表
- 记住上次播放的频道
- 横屏视频播放与缓冲状态提示
- 播放、暂停、音量调节及前后频道切换
- 可滚动的频道列表与当前频道高亮
- 画面比例、视频轨、音频轨与硬件/软件解码选择
- 红、绿、蓝、灰度与亮度画面调节
- Cupertino 风格的液态玻璃控制界面

## 快速开始

### 环境要求

- Flutter SDK（包含 Dart 3.12.2 或更高版本）
- 对应目标平台的 Flutter 开发环境
- 可访问所配置播放源的网络连接

### 获取并运行

```bash
# 克隆仓库
git clone https://github.com/halifox/iptv.git
cd iptv

# 安装依赖
flutter pub get

# 运行应用
flutter run
```

### 配置频道

在网络服务器上维护标准 M3U 格式的频道列表，并将其地址配置到 `lib/features/channels/application/channel_providers.dart` 的 `playlistUrl` 常量中。应用下次加载时会获取最新列表。

## 技术栈

- **UI 框架** — Flutter / Cupertino / liquid_glass_widgets
- **状态管理** — Riverpod / Flutter Hooks
- **媒体播放** — media_kit / media_kit_video
- **本地存储** — shared_preferences
- **频道列表** — M3U

## 贡献

欢迎提交 Issue 和 Pull Request。提交代码前，请遵循仓库中的 [AGENTS.md](AGENTS.md) 协作约束。

## 许可证

本项目遵循 [GPL-3.0 License](LICENSE)。

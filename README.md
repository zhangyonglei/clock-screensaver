# 翻页时钟 · Flip Clock Screensaver

一款 Fliqlo 风格的 macOS 翻页时钟屏保。纯黑背景、深灰翻页卡片、白色数字，原生 AppKit + Core Animation 实现，无第三方依赖。

<p align="center"><img src="docs/icon.png" width="128" alt="翻页时钟图标"></p>

![预览](docs/preview.png)

## 功能

- **翻页动画**：上下半页依次翻落，带透视与缓动。
- **时间格式**：`HH:MM` 或 `HH:MM:SS`。
- **制式**：24 小时制 / 12 小时制，12 小时制可显示 `AM / PM`。
- **动画开关**：可关闭翻页动画，只保留静态切换。
- **系统集成**：安装后出现在 系统设置 → 屏幕保护程序，选中即可预览，通过「选项…」配置。
- **低占用**：数字半页位图按需生成并缓存，只在数字变化时绘制；无网络、无后台进程。
- **包体**：arm64 构建约 250 KB（含图标）。

## 系统要求

- macOS 13 或更高版本。
- 默认构建 arm64；需要 Intel 机器时运行 `make universal` 生成通用二进制。
- 本机自行构建的 `.saver` 使用 ad-hoc 签名，未做 Apple 公证；若拷贝到其他机器被 Gatekeeper 拦截，可执行：

```sh
xattr -dr com.apple.quarantine ~/Library/Screen\ Savers/FlipClock.saver
```

## 安装

```sh
make install
```

安装到：

```text
~/Library/Screen Savers/FlipClock.saver
```

然后打开 **系统设置 → 屏幕保护程序**，在列表中选择「翻页时钟」。

卸载：

```sh
rm -rf ~/Library/Screen\ Savers/FlipClock.saver
```

## 配置

在 系统设置 → 屏幕保护程序 → 翻页时钟 → **选项…** 中设置：

| 选项 | 说明 |
| --- | --- |
| 时间格式 | `HH:MM` / `HH:MM:SS` |
| 24 小时制 | 关闭后使用 12 小时制 |
| 显示 AM / PM | 仅 12 小时制可用，显示在小时组下方 |
| 翻页动画 | 关闭后数字直接切换 |

偏好保存在 `com.zhangyonglei.FlipClockSaver` 的 ScreenSaverDefaults 域中，修改会立即应用到当前预览。

## 版本管理

- 版本号保存在根目录的 [`VERSION`](VERSION)，格式为语义化版本 `MAJOR.MINOR.PATCH`。
- **每次发布递增最后一位（小版本号）**：`1.0.0 → 1.0.1 → 1.0.2`。
- 当前状态：已发布 `1.0.3`；`VERSION` 已递增到 `1.0.4`，供下一次发布使用。
- 发布命令：

```sh
make release
```

该命令先安装当前版本，再把 `VERSION` 的最后一位加一，供下一次发布使用，例如：

```text
✓ 已安装 ...（版本 1.0.1）
✓ 已发布版本 1.0.1；VERSION 已更新为 1.0.2（下次发布使用）
```

- 构建时会自动把 `VERSION` 注入 `Info.plist` 的 `CFBundleShortVersionString` 与 `CFBundleVersion`，配置面板左下角也会显示当前版本。
- 每次发布请同步更新 [`CHANGELOG.md`](CHANGELOG.md)。

## 开发

```sh
make            # 构建 build/FlipClock.saver（arm64）
make universal  # 构建 arm64 + x86_64 通用包
make install    # 构建并安装到 ~/Library/Screen Savers
make check      # 加载 .saver，验证主类、渲染图层与配置面板
make preview    # 打开一个实时预览窗口（显示秒，便于观察翻页）
make snapshot   # 离屏渲染排版快照到 build/snapshots
make icon       # 重新生成 Resources/AppIcon.icns
make clean
```

### 资源占用设计

- 屏幕保护程序宿主通过 `ScreenSaverView` 每秒回调一次；只有格式化后的数字发生变化时才更新图层。
- `HH:MM` 模式每分钟最多绘制一次；`HH:MM:SS` 模式每秒最多绘制一次。
- 每个数字的上下半页由 Core Graphics 预渲染为位图并按需缓存，翻页动画只做图层变换与合成。
- 翻页动画时长 0.52 秒，仅在动画期间以 60 fps 定时器推进，其余时间没有高频定时器。
- 数字位图在尺寸或屏幕缩放变化时才会重新生成。

## 目录结构

```text
Sources/
  ClockPreferences.swift   偏好读写、时间格式化
  FlipClockView.swift      卡片渲染、布局、翻页动画
  FlipClockSaverView.swift ScreenSaverView 子类与生命周期
  ConfigSheet.swift        系统设置里的配置面板
Resources/
  Info.plist               屏保包描述
  AppIcon.icns             应用图标
Tools/
  Snapshot/                排版离屏快照
  Preview/                 实时预览窗口
  Icon/                    图标生成器
  CheckBundle/             .saver 加载自检
scripts/
  bump-version.sh          发布时递增小版本号
  optimize-icon.py         压缩图标 PNG
Makefile
VERSION
```

## 声明

作者：Zhang Yonglei
Copyright © 2026 Zhang Yonglei
最后编辑：2026-12-02 21:42

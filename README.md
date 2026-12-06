# MaiLang · 麦浪

山脊上俯瞰风吹麦浪的实时动画场景。Godot 4 项目，Windows 单文件可执行。

## 演示视频

[![MiniMax M4 + godot 制作的麦浪模拟器](https://i1.hdslb.com/bfs/archive/25545770bfd809e7a4fe8d594055ffed5877fd02.jpg)](https://www.bilibili.com/video/BV1wnCAzBEFJ/)

▶ [在 B 站观看：MiniMax M4 + godot 制作的麦浪模拟器](https://www.bilibili.com/video/BV1wnCAzBEFJ/)

> GitHub 的 README 不渲染 `iframe`，这里用封面图 + 链接的方式指向 B 站视频。

## 下载运行

[![Release](https://img.shields.io/github/v/release/alanthinker/MaiLang)](https://github.com/alanthinker/MaiLang/releases/latest) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

- 到 [Releases](https://github.com/alanthinker/MaiLang/releases) 下载 `MaiLang-windows-x86_64.zip`，解压后双击 `MaiLang.exe`。
- 单文件导出：资源包已内嵌在 exe 末尾，无需安装运行库，不需要额外数据目录，可放在任意文件夹运行。
- exe 未做代码签名，首次运行如遇 Windows SmartScreen 提示，选「更多信息」→「仍要运行」。
- 默认以 1920×1080 全屏启动（`F` 或 `F11` 切换窗口/全屏）。

## 操作

| 按键 | 作用 |
| --- | --- |
| `H` | 显示 / 隐藏设置界面 |
| `1`–`5` | 切换镜头：山脊漫步 / 跟随 / 麦田低机位 / 全景 / 自由视角 |
| `T` | 自动巡演 |
| `空格` | 暂停 / 恢复风 |
| `G` | 切换青麦 / 金黄 |
| `F` / `F11` | 全屏 ↔ 窗口 |
| `Esc` | 仅释放锁定的鼠标（退出请用界面右上角「退出」按钮） |

自动巡航关闭时，镜头改为手动：点击画面锁定鼠标转向（类似 FPS），`W`/`A`/`S`/`D` 或方向键移动，`E`/`Q` 升降，`Shift` 加速（约 6 → 30 m/s）。自由视角下按住鼠标右键拖动转向。

## 界面内可调参数

- 画质预设，以及麦田阴影、环境光遮蔽、泛光、云影、行走的人物、风声等开关
- 风向：360° 圆盘，按住拖拽旋转（0° 为画面上方，顺时针增大）
- 风力 0–1.5 · 麦浪密度 0.6–3.0 · 麦秆回弹 0.5–3.0 · 麦丛距离 8–120 m
- 太阳高度 8–50° · 麦色（青→金黄）0–100% · 脚下沙沙声增益 0–1.5
- 镜头模式与「自动巡航」开关；镜头位置与视角会随会话存档恢复

## 实现要点

- 风浪由全局着色器参数驱动（`g_wind_dir`、`g_wind_strength`、`g_wind_gear`、`g_wind_recover`、`g_wind_time` 等），麦秆按实例渲染，超出「麦丛距离」的范围改用冠层色块，保证大范围场景的帧率。
- 近场沙沙声按镜头 15 m 内最活跃采样点触发，响度随距离加权。
- 光照与云影同样走全局参数（`g_sun_dir`、`g_cloud`、`g_ripe`），随太阳高度调整色温。
- 工程规模：13 个 GDScript、7 个着色器与 2 个着色器 include、2 段循环音频；引擎 Godot 4.6（Forward Plus），MSAA 2×、4096 阴影贴图、各向异性 3 级。

## 许可

MIT，2026 © alanthinker。代码、着色器、场景与程序化生成的音频素材一并按 MIT 授权，可自由使用、修改、分发，包括用于商业目的，只需保留版权与许可声明。完整条款见 [LICENSE](LICENSE)。

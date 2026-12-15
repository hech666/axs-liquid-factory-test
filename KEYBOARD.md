# rh20 键盘功能范围

按用户 2026-12-15 的明确要求，键盘不提供图片/视频背景；选择器、媒体目录、AVFoundation 播放器、静音循环和相关设置均已从 rh20 工程移除。

保留目标：原版键盘宿主挂接、液态玻璃 mesh/CA backdrop、键盘玻璃子开关、圆角 0–100 默认 30、force-dark 独立开关、配置变化/键盘重建/应用回前台时的刷新，以及失效时恢复原生键盘材质。

实现文件：`Sources/Keyboard/AxsHomeBackdropGlassTestKeyboard{Backdrop,GlassView,Hooks}.m`；app 进程独立注入由 `Sources/AxsHomeBackdropGlassTestUIKitEntry.m` 启动。图片视频原版只读审计留在工程根 `KEYBOARD-ORIGINAL-AUDIT.md`，不代表该功能仍在当前包内。

状态：Objective-C arm64e/iOS 16.5 SDK 语法检查通过；云编/链接与真机视觉尚未验证。功能等价是目标，不主张私有实现逐指令相同。

# rh21：以 rh15 实时玻璃工厂新增三路功能

状态：**源码候选；未由设备验收。** 此文不构成已修复/功能完整等价声明。

## 范围与实现原则

冻结基线：`/var/minis/shared/liquidify/rh15-notification-device-pass-20261214/source`。
新树：`/var/minis/workspace/axs-liquid-factory/rh21-rh15-liquid-additions/source`。
候选版本：`0.1.21+rh21-rh15-live-additions`。

按用户最新要求，研究 Liquidify 的宿主/背景/插层/恢复原理后，用 rh15 的实际 CA/backdrop/mesh 工厂写三个独立适配模块。**不加载原插件 dylib，不直接依赖原插件 ObjC 类，不带原授权逻辑；不再编译 rh20 的 KeyboardGlassView、VolumeKeyboardRenderer 或自建 TabBarView。** 键盘图片/视频明确排除。

SpringBoard 继续使用原 rh15 NativeView。UIKit 目标将同一 rh15 renderer 仅做命名空间隔离为 UIKitNativeView，避免 SpringBoard 同时注入两个目标时的 ObjC 类/全局符号碰撞；没有重新拼接另一套渲染算法。

## rh20 的已证实代码缺陷

- HUD 普通路径没有 TabBar 专用 source/material 层，ready adapter 却强制要求它们，导致正常普通路径被隐藏。
- TabBar 视图创建六个指定装饰层，而错误检查要求至少七个，导致常规创建路径被拒绝。
- 键盘 ready 只接受 mesh 身份/`isEqual:`，没有 rh15 的结构匹配；OS 若读回合法副本，rh20 会移除玻璃。另有把 selector 字符串当作方法能力检查、将 nil mesh 记成有效缓存的问题。

前两项为代码内必然失败条件；第三项触发与否依赖 OS。以上不等同设备现场根因已经观测到。用户已确认所有新增开关、master 均开，并做过 respring 和重开 App，不能再以这些事项解释本次失败。

## 音量 HUD

原理证据：原版 `25a4c → 1e198 → 1e474` 从 slider 根向下收集 material；`1db08` 是从 material 向上找 wrapper，而不是从 slider 向上找 wrapper。`1f224/2178c` 处理玻璃与选定 material 的同父插层。

新模块：`Sources/Volume/AxsHomeBackdropGlassTestRh15Volume.{h,m}`。

- 只在原音量 slider 范围内选择 material/wrapper，避免全 HUD 叠层或控制中心误接管。
- 将 NativeView 放在选定 material 上方的同父层，前景/系统手势保留。
- 布局更新 geometry、圆角、traits、滤镜和 mesh，按需同步同父几何动画。
- 仅真实 NativeReady 后抑制 stock 背景；失败/禁用/移除必须恢复已保存值。
- 配置使用 rh15 Settings 快照，不在高频 layout 读写 defaults。
- 状态函数报告实际 hook、match、ready、failure，而不是固定成功。

## 键盘

新模块：`Sources/Keyboard/AxsHomeBackdropGlassTestRh15Keyboard.{h,m}`。

- `UIKBInputBackdropView` 负责背景玻璃，`UIInputSetHostView` 同步外形，`UIKBBackdropView` 只处理确定的原生背景层。
- 玻璃在背景宿主内 index 0；使用 renderer 本身作为 update host，style 1、实时 source:nil。
- stock 必须有同祖先、已挂接且有效的替代玻璃才允许隐藏；失效恢复 stock。
- 圆角 0–100、默认 30；暗色是独立子功能。原生候选栏、按键与文本输入不替换。
- 主队列、已验证 typed Hook、NSBundle-load 补安装；重入仅合并一次补检，无定时器。

## 应用 TabBar

新模块：`Sources/TabBar/AxsHomeBackdropGlassTestRh15TabBar.{h,m}`。

- 标准 `UITabBarController`、2–5 项。保留系统 items/buttons/badges 和系统触控，玻璃仅作为不接收触控的背景胶囊。
- NativeReady 后才隐藏原 `_UIBarBackground`、透明化 bar 背景；有精确 journal，禁用/失败恢复。
- 同步 safe area、尺寸、traits、screen scale 与配置。
- 原版排除项 `com.tencent.xin`、`com.xingin.discover` 及子 bundle 保留；不对自绘非 UITabBar 硬接管。
- **不是原版 Metal capture/lifted-content/lens 重建的逐像素移植；此候选没有声称完整复刻原版新手势或抬升内容渲染。**

## 设置与旧功能边界

仍使用 `com.axs.home-backdrop-glass-test`，不覆盖旧值。master 默认开；三个新增功能默认关，保留 rh20 同名已保存键。

UIKit 读取同域快照，缺键可从同用户 CFPreferences 补读；不会借用原插件域，不向所有被注入进程写默认值。Darwin 变更与 App 恢复前台均会重新读配置。

rh15 NativeOverlay、OriginalRoutes、Native renderer/mesh/config、Folder/Widget/Aperture 保持原字节。变化仅限构建、设置、入口集成与新文件。隔离验证见 `RH15-BASELINE-CHECK.json`。

## 验证与限制

可运行 `python3 ci/verify_package.py --source-only` 与工作树外的 `syntax_check.py`。所有结果只证明静态源码/编译边界，不证明设备视觉/性能。

发布前还需要实际云链接/打包、双 dylib/filter/arm64e 负载检查、真实设备加载与三路可见性/关闭恢复/转场/触控验证。未达到时不要标注“修好”或“功能全部完成”。

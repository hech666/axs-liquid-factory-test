# rh27 一键导出灵动岛诊断

这是基于 rh26 的临时诊断版。针对 rh26 只看到 CAPackage Hook 安装、没有回调命中的情况，rh27 还会从正在发生的 `SBSystemApertureContainerView` / Curtain 布局事件启动一次有界只读扫描，并记录这些回调是否安装及命中。新增扫描会记录一段普通 UIView 层级与背景元数据，并扫描容器根 CALayer；如果找到 CAPackage view，会在同一个 24 节点预算内继续记录其图层/mask 子树。**不读取像素，不写入任何诊断扫描的 UIView/CALayer 属性。** rh24 原有 CAPackage 清理仍启用，照常运行。

## 无终端导出

1. 安装 rh27 并注销设备。
2. 打开“设置 → Home Backdrop Glass Test”，确认“启用液态背景”和“灵动岛液态”开启。
3. 回到桌面，保持当前图片中的小岛活动状态（两侧图标都显示）数秒；再收起并重新打开一次。至少等 2 秒。
4. 回到设置页底部“诊断”部分，点“导出灵动岛诊断日志”。
5. 在 iOS 分享面板点“存储到‘文件’”，或直接分享到本聊天（如果 Minis 可选），然后把 `.log` 附件发来。

请确认新导出的日志里出现 `[RH27-SESSION]`。关键记录会是 `APERTURE_HOOK_INSTALL`、`APERTURE_HOOK_HIT`、`APERTURE_SCAN`、`APERTURE_VIEW`、`APERTURE_PACKAGE` 以及 layer 行。如果仍只有旧 RH25 安装记录或没有 `[RH27-SESSION]`，可能导出的是旧日志缓存；先明确告知，不必继续重复导出。

## 界限与含义

- 每个 SpringBoard 进程最多 8 次容器扫描；每个候选容器遍历最多 48 个 UIView、最多 256 个 view 访问以找 CAPackage（深度 10），每次图层/mask 输出最多 24 个节点（深度 5）。
- 每 host 的 CAPackage 取样每秒最多一次，进程内总计最多 8 个候选样本。
- 持久日志最大 96 Ki 个 UTF-16 字符，超出后从旧行开始裁剪。
- 记录类名、截断至 80 字符的 layer 名、frame/bounds、hidden/alpha/opacity、背景色分量、contents 对象类名、mask、视图/图层层级和同进程对象地址；不记录文字内容、截图或图像像素。
- Hook 命中不等于已证明该对象是可见黑块的绘制者；需结合几何与稳定态视频判断。

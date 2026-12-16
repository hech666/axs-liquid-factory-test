# RH28 灵动岛 Glow / 边缘候选检查点

更新时间：2026-12-16 13:29 +08:00。本地会话轮数未知；这是任务存档，不代表原生压缩或限制重置。

## 用户要求
给灵动岛添加 Liquidify 原版黑色渐变，修正已确认的边缘实现差异，继续查侧边稳定硬黑块，原版无此问题。不隐藏活动内容容器，不盲目扩大清黑，不修改其他已验收路线。

## 状态
- 候选目录 `/var/minis/workspace/axs-liquid-factory/rh28-aperture-glow-edge`，分支同名，基于本地 rh27 commit `2f889dc`。当前全部为未提交源码改动；尚未 push、云编、生成新 deb 或真机测试。
- 基线 `/var/minis/workspace/axs-liquid-factory/rh27-aperture-fallback-scan` 未改。
- 版本元数据 `0.1.28+rh28-aperture-glow-edge`。这是灵动岛专线，不合并另一路 Volume/Search/TabBar/Keyboard 候选。

## 已实施
1. 新 `AxsHomeBackdropGlassTestApertureGlow.{h,m}`：原版 `AMSignedDistance`、RGB=0 的 per-pixel alpha falloff，不是普通 CAGradient/模糊罩。默认 width240、height72、spread120、power1.55、alpha.92。共享图片缓存，容器关联 UIImageView，无触摸、无新增 hook/timer。
2. 偏好 `dynamicIslandGlowEnabled` 缺键 YES、显式 NO 保留；`dynamicIslandGlowAlpha` 缺键 .92，有限0..1。两份设置 plist 新增“灵动岛黑色渐变”开关、“渐变浓度”既有自定义滑条。
3. Aperture 将 Glow 放 host index0、glass紧接其上；detach/disable/host-change 移除自有 Glow。
4. 原版 host clipsToBounds/masksToBounds YES；边框 inactive0、active.8，白色 dark alpha.24/light.34。新增 host appearance journal，基线重定位与按 ownership 恢复。只在 Aperture 专用 facade 隐藏私有 foreground.hiddenYES/alpha0；通用renderer、corner token、ready/update/rebuild不改。
5. 黑块诊断：沿现有 hook 加五个 GainMap安装状态、init黑底写入前后、layout、transition-shadow只读快照。总几何32条、去重事件限量；Aperture成功应用后 COMPOSITION 最多24条；写既有96Ki日志缓冲、单消息2048字符。原版已有黑底写入和shadow隐藏策略不变。

## 验证（本地静态，不是视觉验收）
- `python3 ci/verify_package.py --source-only` PASS：新增TU/设置/分层/边缘/诊断合同与26个冻结基线文件。
- `python3 ci/verify_rh28.py` PASS：26个文件未改，除Aperture专用facade外NativeView前后字节冻结；12 TU arm64e iOS15、SDK16.5、-Wall -Wextra -Werror 的 fsyntax-only 全通过。
- 抽取原版/当前 signed-distance C函数，scale1/2/3共300000样本逐double一致；不是UIKit像素或屏幕验证。
- `git diff --check` PASS。前期未使用参数、未接通诊断助手、旧rh27冻结边界误报均已收尾。
- 最终结果 `validation-rh28/verification.json`。旧 `validation-rh28/check.log` 曾含编译失败，应以新运行结果为准，不作为最终成功证据。

## 黑块结论与原版证据
- 真正独立黑渐变是 `LiquidifyApertureMediaSupportRecovery.m` 的 `AMRenderGlow`/`2c7dc`，不是 tabbar `nativeEdgeDarkening`；此前三份PNG字节相同不能证明岛渐变已移植。原版 EdgeAlpha 参数只参与缓存、不参与该renderer像素。
- `LiquidifyApertureOrchestrationRecovery.m:85-105/522-564` 有 foreground隐藏、host裁切、白边；原机器码 `original.s.txt` 的2bf20/2bf3c、2c0d8/2c0e4支持。
- `_SBGainMapView` 的 black背景原版2ab5c也设，故不是当前版本独有原因，不能凭一行black宣称owner已找到。
- RH27日志8次packageViews=0削弱CAPackage方向但非全局排除；玻璃background `0:[0,0]` 是透明值。
- 日志263/266有host128.67x38、glass168x39.33；扫描在apply前，这只是瞬态差，不是裁切失效证明。新增COMPOSITION为apply后证伪。
- ScenePresenter/AccessoryPortal/SceneLayerHost是活动内容托管，不能隐藏。原版filter额外MediaRemoteUI/chronod/WidgetRenderer/ClockAngel/InCallService为全产品范围差异，未证明黑块来自它们；当前不扩大注入。
- 中央摄像头实体黑孔不动。

原版根 `/var/minis/shared/liquidify/1.4.0-direct-reverse-20261204/parent-verified-46tu-candidate-20261209/reconstructed/Core/`。
设备日志 `/var/minis/attachments/uploads/shared-A7400B48_axs-rh27-diagnostic-e00fb40f.log`。

## 下一步
本地候选已可进入独立review/云编，但远程push/dispatch尚未获本轮明确批准。确认用户同意后再发布窄改commit和云编；必须核对新deb版本/arm64e/包结构，再让用户分别开关Glow测试黑边和硬黑块并导出新日志。不能把云编成功说成设备修好。
所有代理已结束或取消，无后台任务需等待。不要再恢复其长循环；父级已接手修完其半成品。

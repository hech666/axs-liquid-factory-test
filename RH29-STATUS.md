# RH29 GainMap 原版对齐候选

时间：2026-12-16。候选分支 `rh29-aperture-gainmap-earlyhook`，工作树 `/var/minis/workspace/axs-liquid-factory/rh29-aperture-gainmap-earlyhook`，基线 commit `bbf568321195a38461e0b5855d940f0dd169cd48`（RH28 专线）。包元数据版本 `0.1.29+rh29-aperture-gainmap-earlyhook`。没有修改原 RH28 工作树或其他 Volume/Search/TabBar/Keyboard 路线。

## 本次按原版对齐

- 原版 `_SBGainMapView +layerClass` 普通路径返回 `FakeGainMapLayer`。RH28 的源码虽已有替换，设备实例仍为 `CAGainMapLayer`，而其类方法 Hook 只在构造器派发主队列后安装，疑似太晚。RH29 在 dylib 构造阶段同步、只安装这个类方法 Hook，早于普通路由的 `dispatch_async(main)`；不读设置、不触碰 UIView、不造 timer。如果私有类在构造器时尚未注册，原有主线程启动/激活 Hook 安装流程仍会重试。实际 layerClass 回调依据动态岛设置返回 Fake 或系统类，其他私有方法仍按现有偏好门控。
- 保留与原版一致的 GainMap init 黑底、首次直接挂接对象 `transform.d=1.01`、两条 transition-shadow 原方法之后隐藏目标 view、host clips/masks 及 Glow/Glass 形状与绘制。未盲目隐藏活动内容容器、ContentView、GainMap 全局实例或中央摄像头实体孔。
- 诊断补强：记录实际 `layerClass` 返回值；GainMap/transition view 增加自身 hidden/alpha、layer hidden/opacity/zPosition、直接 parent sibling index/count。新输出使用 RH29 标签。原先 96Ki 有界持久日志仍然会循环裁头，需导出前后尽早取日志。

## 原版路径的边界

没有把原版 `CADisplayLink` 硬套到 Glow。恢复源码显示该 driver 用于选中的自定义 media/background view 在拖动时扩展 model/presentation 几何并在稳定后收敛；它并不直接逐帧更新玻璃或 GainMap。RH28 没有此 media-view option。因此只因存在这个原版 driver，不足以证明给 glow 添 timer 就是“照原版修黑边”。圆角动画复制、host clipping、Glow 轮廓已与恢复实现相符。

## 验证

- `python3 ci/verify_package.py --source-only`：PASS（源码合同，不是最终 deb 包验证）。
- `python3 ci/verify_rh28.py`：PASS_STATIC_NOT_DEVICE；12 个 Objective-C TU、arm64e/iOS15、`-Wall -Wextra -Werror -fsyntax-only`；Glow signed-distance 原版对照300,000样本精确一致；RH29 Hook 顺序与诊断合同通过。
- `python3 ci/verify_aperture_stability.py`：PASS，RH27 基线24项冻结，通用 renderer/Facade 未变。
- `git diff --check`：PASS。

没有完成 Theos/deb 全包构建，没有推远端、云编、安装或设备复验。故不能宣称黑边/黑块已修好；设备还需确认早期 Hook 的 `GAINMAP_EARLY_INSTALL`、`GAINMAP_LAYERCLASS returned=...` 与实际新建 view 的 `actualLayerClass`，再验证拖动边缘及稳定黑块。

对应补丁：`/var/minis/workspace/axs-liquid-factory/rh28-feedback-20261216/rh29-aperture-gainmap-earlyhook.patch`，基于上述基线 commit；SHA-256 `72580f71c7a28ceaf4736cbf877b86c2ccf5873647b17b04aac9cdde8f415801`。

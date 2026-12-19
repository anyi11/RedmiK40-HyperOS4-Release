# Redmi K40 (`alioth`) 澎湃 OS 4 (`OS4.0.8.0.XPCCNXM`) 完整适配线刷包

基于小米 17 官方正式版 **HyperOS `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37）** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 完整重制，内置全硬件与端侧 AI 适配及高通 OMX VPP 硬件动态画面补偿（MEMC）。

> **下载请直接前往本仓库右侧 [Releases](../../releases) 页面！**

---

## 核心适配特性（Build 3）

- **系统底座**：官方正式版 `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37），`SELinux Enforcing` 强制模式正常开启，无任何第三方弹窗/验证限制。
- **动态画面补偿（MEMC 视频补帧）**：系统原生修复视频工具箱「画质提升 / 动态画面补偿」并默认开启高通 OMX VPP 硬件补帧（B站、YouTube、爱奇艺、腾讯视频、VLC、相册开箱即用，无需 Root）。
- **红外遥控**：修复 K40 红外 HAL 频段返回异常，完整支持 30 / 33 / 36 / 38 / 40 / 56 kHz 全频段。
- **NFC 门禁 / 公交卡**：完整桥接 Android 17 NFC AIDL 接口与 `IMiNfcAdapter`，零崩溃。
- **GPS / GNSS**：修复高通 HIDL GNSS 2.1 空指针崩溃循环。
- **音频 / 杜比 / 小爱**：开启杜比全景声（`DAP_offload`）、24-bit 录音、通话/会议录音、双麦与小爱语音唤醒。
- **相机与相册**：8 镜头完整适配，开启本地 OCR、AI 相册分析、HDR 增强与视频压缩。
- **太乙端侧 AI**：内置 23 项 SM8250 CPU 兼容的太乙端侧 AI 模型与配置。
- **配套内核**：4.19.325 EROFS + OverlayFS 内核（支持 ReSukiSU / KernelSU）。

---

## 刷前要求

1. **仅限 Redmi K40（代号 `alioth`）**，必须**已解锁 Bootloader（BL）**。
2. **底包要求**：建议先在官方 **澎湃 OS 1（`V816.0.6.0.TKHCNXM`）** 或基于该底包的澎湃移植版上刷入（本包保留原机 `vendor` / `odm` / 基带，不破坏串号与指纹校准）。
3. 请提前备份个人重要数据，并准备最新版 Google 官方 `platform-tools`（需支持 FastbootD）。

---

## 下载与解压（分卷合并说明）

由于 GitHub Release 单文件限制 2 GB，完整线刷包分为 3 个分卷：
- `RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip.001`
- `RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip.002`
- `RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip.003`

将以上 3 个文件下载到**同一个文件夹**中：
- **Windows**：
  - 使用 **7-Zip / Bandizip / WinRAR** 右键 `.zip.001` 直接选择「解压到当前文件夹」即可自动合并解压；
  - 或在 CMD 中合并后再用系统自带解压：`copy /b RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip.00* RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip`
- **macOS / Linux**：
  ```bash
  cat RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip.00* > RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip
  shasum -a 256 -c SHA256SUMS.txt
  unzip RedmiK40_HyperOS4_OS4.0.8.0_FastbootD.zip
  ```

---

## 一键刷入步骤

- **Windows**：
  1. 解压到纯英文路径（例如 `D:\K40_OS408\`），若未配置全局 `fastboot`，将 `platform-tools` 文件夹放到解压后的根目录内。
  2. 手机关机后按住 **音量下 + 电源键** 进入橙色 `FASTBOOT` 界面并连接电脑。
  3. **首次刷入（推荐）**：双击 `flash_windows_wipe_data.bat`（会清除数据），输入 `YES` 回车。
  4. **同系 HyperOS 4 移植版覆盖升级（保留数据）**：双击 `flash_windows_keep_data.bat`，输入 `YES` 回车。
- **macOS / Linux**：
  ```bash
  cd RedmiK40_HyperOS4_OS4.0.8.0_FastbootD
  chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh
  ```

脚本均自动校验 `product=alioth`、自动识别 A/B 活动槽位、自动重启进入 FastbootD 并释放副槽 `super` 空间后完成刷写；首次开机约需 2~4 分钟。

---

## 可选模块：`HyperOS4_MEMC_AllInOne_v2.0.zip`

Release 页面及线刷包 `extras/` 目录均附带了该模块（支持 ReSukiSU / KernelSU / APatch / Magisk）：
- 为 **抖音、TikTok、快手、小红书、Twitch、网盘、浏览器** 等 **61 个主流视频 App** 解锁视频工具箱动态画面补偿白名单；
- 在模块页点击 **「操作」** 按钮可查看实时补帧状态，并在 **OMX 硬件补帧模式（`rank=0`）** 与 **C2 动图兼容模式（`rank=512`）** 之间一键切换。

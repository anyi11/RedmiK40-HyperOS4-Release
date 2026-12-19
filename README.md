# Redmi K40 (`alioth`) 澎湃 OS 4 (`OS4.0.8.0.XPCCNXM`) 完整适配线刷包

基于小米 17 官方正式版 **HyperOS `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37）** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 完整重制，原生内置全硬件、端侧 AI、小米 17 特性（含碰一碰小米互传、AI 动态锁屏壁纸、晕车舒缓）、高通 OMX VPP 硬件动态画面补偿（MEMC）及底层性能修复。

> **下载请直接前往本仓库右侧 [Releases](../../releases) 页面获取最新 Build 4！**

---

## 核心适配特性（OS4.0.8.0 Build 4）

- **系统底座**：官方正式版 `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37），`SELinux Enforcing` 强制模式正常开启，无任何第三方弹窗/验证限制。
- **小米 17 特性全适配（免 Root 开箱即用）**：
  - **碰一碰小米互传（MiTouch / OneHopShare）** + 新版 NFC 融合设置页；
  - **AI 动态锁屏壁纸**（`MIUIAod.apk` 保留 V2 签名补入 `alioth`/`aliothin` 白名单）；
  - **乘车晕车舒缓模式（防晕车小圆点）**、全彩息屏 AOD 与局域息屏亮度自适应、杜比视界提亮、超级省电、蓝牙音频共享 UI、Watch HFP 切换。
- **底层 Bug 修复与性能优化（免 Root 开箱即用）**：
  - 修补 `libdolphin.so` 彻底消除 `SurfaceFlinger` 每秒轮询 AIDL `perf2` 空转；
  - 修复 `vendor.atfwd` 每 5 秒 SIGSYS 崩溃循环；
  - 合入 20+ 条通过原生 Android 17 `secilc -c 31` 校验的跨版本 SELinux 规则（清零 `TcmReceiver` 拒绝、`HyperOSCustFeatureResolve` 启动 NPE、`PerfHAL` `AdaptLaunch`、`artd`、GPU 时钟与 `SurfaceFlinger` 模糊拒绝）；
  - 补齐 SM8250 `dexpreload` 核拓扑、HWUI 缓存（128/64 MB）、进程预热与滚动优化。
- **动态画面补偿（MEMC 视频补帧）**：系统原生修复视频工具箱「画质提升 / 动态画面补偿」并默认开启高通 OMX VPP 硬件补帧（B站、YouTube、爱奇艺、腾讯视频、VLC、相册开箱即用，无需 Root）。
- **全硬件与端侧 AI**：红外 30–56 kHz 全频段、NFC AIDL + `IMiNfcAdapter` 桥接、GPS HIDL 2.1 修复、杜比全景声（`DAP_offload`）、双麦与小爱、8 镜头相机与本地 OCR、23 项 SM8250 CPU 端侧太乙 AI 模型、4.19.325 EROFS + OverlayFS 内核（支持 ReSukiSU / KernelSU）。

---

## 刷前要求

1. **仅限 Redmi K40（代号 `alioth`）**，必须**已解锁 Bootloader（BL）**。
2. **底包要求**：建议在官方 **澎湃 OS 1（`V816.0.6.0.TKHCNXM`）** 或同系澎湃移植版上刷入（本包保留原机 `vendor` / `odm` / 基带，不破坏串号与指纹校准）。
3. 请提前备份个人重要数据，并准备最新版 Google 官方 `platform-tools`（需支持 FastbootD）。

---

## 下载与解压（分卷合并说明）

由于 GitHub Release 单文件限制 2 GB，完整线刷包分为 3 个分卷：
- `RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip.001`
- `RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip.002`
- `RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip.003`

将以上 3 个文件下载到**同一个文件夹**中：
- **Windows**：
  - 使用 **7-Zip / Bandizip / WinRAR** 右键 `.zip.001` 选择「解压到当前文件夹」自动合并解压；
  - 或在 CMD 中合并：`copy /b RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip.00* RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip`
- **macOS / Linux**：
  ```bash
  cat RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip.00* > RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip
  shasum -a 256 -c SHA256SUMS.txt
  unzip RedmiK40_HyperOS4_OS4.0.8.0_Build4_FastbootD.zip
  ```

---

## 一键刷入步骤

- **Windows**：
  1. 解压后（若未全局配置 `fastboot`，请将 `platform-tools` 文件夹放到解压根目录内），手机关机按住 **音量下 + 电源键** 进入 `FASTBOOT` 界面连接电脑。
  2. **首次刷入（推荐）**：双击 `flash_windows_wipe_data.bat`（自动校验全部 9 个镜像 SHA256，输入 `YES` 回车）。
  3. **从 Build 3 / 同系 HyperOS 4 无损升级（保留数据）**：双击 `flash_windows_keep_data.bat`，输入 `YES` 回车。
- **macOS / Linux**：
  ```bash
  cd RedmiK40_HyperOS4_OS4.0.8.0_FastbootD
  chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh
  ```

脚本自动校验 `product=alioth`、自动识别 A/B 槽位、最长 30 秒轮询等待 FastbootD、整理 `super` 动态分区并补建 `mi_ext`（完整保留原厂 `vendor` / `odm`），刷完后自动重启（首次开机约 2~4 分钟）。

---

## 可选 Root 增强模块（Release 页面与 `extras/` 目录均已附带）

支持 ReSukiSU / KernelSU / APatch / Magisk：
1. **`HyperOS4_MEMC_AllInOne_v2.1.zip`**：修复 Android 17 下自动写入白名单问题，为 **抖音、TikTok、快手、小红书、Twitch、网盘、浏览器** 等 **61 个主流视频 App** 解锁视频工具箱动态画面补偿，并支持模块页「操作」一键切换 **OMX 硬件补帧（`rank=0`）** / **C2 动图兼容（`rank=512`）**。
2. **`K40_HyperOS4_PerfOpt_v1.3.zip`（强烈推荐）**：**彻底根治 K40 原厂 `displayfeature.default.so` 开机竞态导致的息屏唤醒黑屏死锁** + 停用小米 17 残留 `loc_sys_service` 消除每秒 `ILocAidlGnss` 刷屏 + SM8250 120Hz 深度流畅度调优（持久化解除 `cpu6`/`cpu7` 核控孤立、`schedutil`/WALT/`cpuctl`/L3-DDR/GPU/UFS/ZRAM 调优、ART 启动缓存、静音高频 Debug 日志，待机仍由硬件 `cpuidle` 断电）。

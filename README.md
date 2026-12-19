# Redmi K40 (`alioth`) 澎湃 OS 4 (`OS4.0.8.0.XPCCNXM`) 完整适配线刷包

基于小米 17 官方正式版 **HyperOS `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37）** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 完整重制，原生内置全硬件、端侧 AI、小米 17 特性、高通 OMX VPP 硬件动态画面补偿（MEMC）、**BakaSU `v4.2.0-rc3 (35337/uapi:7)` + SuSFS `v2.2.0` 4.19.325 内核**，**并在 Build 5 实现黑屏死锁根治与 SM8250 120Hz 极致流畅度调优全面原生化——无需 Root、无需任何模块即可满血运行！**

> **下载请直接前往本仓库右侧 [Releases](../../releases) 页面获取最新 Build 5！**

---

## 核心适配特性（OS4.0.8.0 Build 5 · 零模块开箱即用 + BakaSU v4.2.0-rc3）

- **系统底座**：官方正式版 `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37），`SELinux Enforcing` 强制模式正常开启，无任何第三方弹窗/验证限制。
- **全新 BakaSU `v4.2.0-rc3 (35337/uapi:7)` + SuSFS `v2.2.0` 内核**：
  - 基于 K40 稳定同源 `4.19.325` MIUI 内核源码重编，原生内置 **BakaSU `v4.2.0-rc3`（`uapi: 7`）**、**SuSFS `v2.2.0`（全 8 项隐藏特性）**、**Baseband-guard**、EROFS + OverlayFS + Millet；
  - 修复非 GKI 4.19 内核 `ksu_handle_stat` / `ksu_handle_faccessat` 与 BakaSU `07ca95c7` 的 `__user` 指针 ABI 兼容问题，内置驱动与配套 `BakaSU_v4.2.0-rc3.APK`（`35337/7`）一比一精准对齐，真机实测 `Built-in 工作中`；
  - 无需 Root 亦可零模块日常满血使用；需要 Root / 隐藏 / 模块时直接安装 `extras/BakaSU_v4.2.0-rc3.APK` 即可。
- **根治亮屏黑屏死锁 Bug（免 Root 原生内置）**：
  - 在 `/system_ext/lib64/k40_displayfeature.default.so` 内置 25 条 ARM64 PIC 互斥锁补丁，于 `on post-fs`（早于 HAL 启动）原生只读绑定挂载至 `/vendor/lib64/hw/displayfeature.default.so`，根治原厂 `DisplayEffect::handleSensorControl()` 无锁竞态 UAF 与 `mSRELock` 死锁（开机 `BAD_VALUE` 降至 0，连续息屏亮屏秒亮）。
- **SM8250 120Hz 极致流畅度调优原生化（免 Root 零模块）**：
  - 通过 `/system_ext/etc/init/init.k40_opt.rc` 在高通 `qcom-post-boot` 退出后自动生效：UFS 3.1 `deadline`/256KB `sda`（直读 **`660 MB/s`**）、ZRAM `page-cluster=0`/`swappiness=60`、`core_ctl` 保持 `cpu4-7` 在线（`enable=0` 息屏后持久保持，空闲由硬件 `cpuidle` 休眠）、120Hz `schedutil`/WALT/`cpuctl` 权重重排（`display=8192`）、L3/LLCC/DDR `mem_latency` 与 Adreno 650 `idle_timer=100`、坚持原生 SkiaGL（控制中心 14/14 图标完整清晰）。
  - 零模块实测：设置页 120Hz 滑动 **0 掉帧（0.00%，P99=7ms）**、控制中心毛玻璃 P95=12ms、相册冷启 `503 ms`、设置冷启 `674 ms`。
- **底层 Bug、后台异常与 SELinux 彻底清理（免 Root 开箱即用）**：
  - 停用小米 17 AIDL GNSS `loc_sys_service`（清零每日约 35 万次 `ILocAidlGnss` 唤醒）；
  - 关闭依赖 6.6 内核的 `MimdManagerServiceImpl` / `umms.v2`（清零每次启动 App 报 `/dev/memcg/mimd` 异常）；
  - 启用 ART 应用镜像启动缓存并静默 7 个冗余调试日志标签；
  - 修补 `libdolphin.so` 消除 `SurfaceFlinger` 1s `perf2` 空转、停用崩溃的 `vendor.atfwd`；
  - 合入 38+ 条通过原生 Android 17 `secilc -c 31` 编译硬校验的跨版本 SELinux 规则。
- **小米 17 特性全适配（免 Root 开箱即用）**：
  - **碰一碰小米互传（MiTouch / OneHopShare）** + 新版 NFC 融合设置页、**AI 动态锁屏壁纸**（`MIUIAod.apk` 保留 V2 签名）、**乘车晕车舒缓模式**、全彩/局域息屏 AOD、杜比视界提亮、超级省电、蓝牙音频共享 UI 与 Watch HFP 切换。
- **动态画面补偿（MEMC）与全硬件/端侧 AI**：
  - 高通 OMX VPP 硬件补帧开箱即用；红外 30–56 kHz 全频段、NFC AIDL + `IMiNfcAdapter` 桥接、GPS HIDL 2.1 修复、杜比全景声（`DAP_offload`）、24-bit 录音、8 镜头相机与本地 OCR、23 项 SM8250 CPU 端侧太乙 AI 模型。

---

## 刷前要求

1. **仅限 Redmi K40（代号 `alioth`）**，必须**已解锁 Bootloader（BL）**。
2. **底包要求**：建议在官方 **澎湃 OS 1（`V816.0.6.0.TKHCNXM`）** 或同系澎湃移植版上刷入（本包保留原机 `vendor` / `odm` / 基带，不破坏串号与指纹校准）。
3. 请提前备份个人重要数据，并准备最新版 Google 官方 `platform-tools`（需支持 FastbootD）。

---

## 下载与解压（分卷合并说明）

由于 GitHub Release 单文件限制 2 GB，完整线刷包分为 3 个分卷：
- `RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.001`
- `RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.002`
- `RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.003`

将以上 3 个文件下载到**同一个文件夹**中：
- **Windows**：
  - 使用 **7-Zip / Bandizip / WinRAR** 右键 `.zip.001` 选择「解压到当前文件夹」自动合并解压；
  - 或在 CMD 中合并：`copy /b RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.001+RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.002+RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.003 RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip`
- **macOS / Linux**：
  ```bash
  cat RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip.00* > RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip
  shasum -a 256 -c SHA256SUMS.txt
  unzip RedmiK40_HyperOS4_OS4.0.8.0_Build5_FastbootD.zip
  ```

---

## 一键刷入步骤

- **Windows**：
  1. 解压后（若未全局配置 `fastboot`，请将 `platform-tools` 文件夹放到解压根目录内），手机关机按住 **音量下 + 电源键** 进入 `FASTBOOT` 界面连接电脑。
  2. **首次刷入（推荐）**：双击 `flash_windows_wipe_data.bat`（自动校验全部 9 个镜像 SHA256，输入 `YES` 回车）。
  3. **从 Build 3 / Build 4 / 同系 HyperOS 4 无损升级（保留数据）**：双击 `flash_windows_keep_data.bat`，输入 `YES` 回车。
- **macOS / Linux**：
  ```bash
  cd RedmiK40_HyperOS4_OS4.0.8.0_FastbootD
  chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh
  ```

脚本自动校验 `product=alioth`、自动识别 A/B 槽位、最长 30 秒轮询等待 FastbootD、整理 `super` 动态分区并补建 `mi_ext`（完整保留原厂 `vendor` / `odm`），刷完后自动重启（首次开机约 1~3 分钟）。

---

## 配套管理器与可选模块（Build 5 零模块即可满血，以下均按需选装）

1. **`BakaSU_v4.2.0-rc3.APK`（配套 Root 管理器，按需安装）**：与 Build 5 内置内核驱动 `v4.2.0-rc3 (35337/uapi:7)` + `SuSFS v2.2.0` 一比一对齐；如从旧版 ReSukiSU 升级，直接覆盖安装即可自动同步 `ksud`。
2. **`HyperOS4_MEMC_AllInOne_v2.1.zip`（按需）**：仅当你需要为 **抖音、TikTok、快手、小红书、Twitch、网盘、浏览器** 等 **61 个第三方视频 App** 解锁视频工具箱动态画面补偿白名单，或一键切换 **OMX 硬件补帧（`rank=0`）** / **C2 动图兼容（`rank=512`）** 时刷入。
3. **`K40_HyperOS4_PerfOpt_v1.3.zip`（仅供 Build 3 / Build 4 旧版用户）**：Build 5 已将全部黑屏修复与 SM8250 120Hz 调优原生内置到系统镜像中，**Build 5 用户无需刷入此模块**。

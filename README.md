# Redmi K40 (`alioth`) 澎湃 OS 4 (`OS4.0.8.0.XPCCNXM`) 完整适配线刷包

基于小米 17 官方正式版 **HyperOS `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37）** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 完整重制，原生内置全硬件、端侧 AI、小米 17 特性、高通 OMX VPP 硬件动态画面补偿（MEMC）、**BakaSU `v4.2.0-rc3 (35337/uapi:7)` + SuSFS `v2.2.0` 4.19.325 内核**，**并在 Build 5 实现黑屏死锁根治与 SM8250 120Hz 极致流畅度调优全面原生化——无需 Root、无需任何模块即可满血运行！**

> **下载请直接前往本仓库右侧 [Releases](../../releases) 页面获取最新 Build 5，或直接复制下方一行命令启动全自动交互式命令行刷机工具！**

---

## 一行命令全自动刷机（推荐，选择数字即可自动完成）

内置 **开源纯文本跨平台命令行刷机工具**（[k40_flasher.ps1](./k40_flasher.ps1) / [k40_flasher.bat](./k40_flasher.bat) / [k40_flasher.sh](./k40_flasher.sh)），支持**自动下载官方 `platform-tools`、自动拉取分卷（支持断点续传与自定义加速源）、自动合并解压、双阶段 SHA256 校验、自动识别 `alioth` 机型 / BL 锁 / A/B 槽位、自动进 FastbootD 刷入**，彻底免去手动找工具与拼分卷的麻烦：

- **Windows（在 PowerShell 中直接粘贴回车，支持 Win10 / Win11）**：
  ```powershell
  irm https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.ps1 | iex
  ```
  > 也可直接下载本仓库的 [k40_flasher.bat](./k40_flasher.bat) 双击运行（自动拉取并启动脚本）。

- **macOS / Linux（终端直接粘贴回车）**：
  ```bash
  bash <(curl -fsSL https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.sh)
  ```

### 自动命令行工具内置菜单
| 选项 | 功能说明 |
| :---: | :--- |
| **`[1]`** | **全自动下载 + 校验 + 全新刷入（双清）**：首次从澎湃 1 / MIUI / 类原生刷入推荐 |
| **`[2]`** | **全自动下载 + 校验 + 保留数据升级**：仅限同系 HyperOS 4 移植版无损覆盖升级 |
| **`[3]`** | **本地刷机包 / 分卷刷入**：拖入已下载目录，自动合并 `.001~.003`、校验、解压并刷机 |
| **`[4]`** | **仅刷入 `boot.img` 内核**：保留全部系统与数据，单独更新 BakaSU `v4.2.0-rc3` 内核 |
| **`[5]`** | **一键安装 `BakaSU_v4.2.0-rc3.APK`**：开机后通过 ADB 自动下载校验并安装管理器 |
| **`[6]`** | **设备连接检测与刷前体检**：自动检查 ADB / Fastboot / 机型 `alioth` / BL 解锁 / 槽位 / 电量 |
| **`[7]`** | **快捷重启工具**：一键重启到 Fastboot / FastbootD / Recovery / 系统 |
| **`[8]`** | **切换 GitHub 下载源**：支持 GitHub 直连或自定义镜像加速前缀 |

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
3. 请提前备份个人重要数据；若手动刷机，需准备最新版 Google 官方 `platform-tools`（使用上方自动命令行工具会自动下载）。

---

## 手动下载与解压（可选，若不使用自动命令行工具）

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

### 手动刷入步骤
- **Windows**：解压后进入目录，手机进 `FASTBOOT` 连接电脑，首次刷入双击 `flash_windows_wipe_data.bat`，同系 HyperOS 4 无损升级双击 `flash_windows_keep_data.bat`。
- **macOS / Linux**：
  ```bash
  cd RedmiK40_HyperOS4_OS4.0.8.0_FastbootD
  chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh
  ```

---

## 配套管理器与可选模块（Build 5 零模块即可满血，以下均按需选装）

1. **`BakaSU_v4.2.0-rc3.APK`（配套 Root 管理器，按需安装）**：与 Build 5 内置内核驱动 `v4.2.0-rc3 (35337/uapi:7)` + `SuSFS v2.2.0` 一比一对齐；如从旧版 ReSukiSU 升级，直接覆盖安装即可自动同步 `ksud`。
2. **`HyperOS4_MEMC_AllInOne_v2.1.zip`（按需）**：仅当你需要为 **抖音、TikTok、快手、小红书、Twitch、网盘、浏览器** 等 **61 个第三方视频 App** 解锁视频工具箱动态画面补偿白名单，或一键切换 **OMX 硬件补帧（`rank=0`）** / **C2 动图兼容（`rank=512`）** 时刷入。
3. **`K40_HyperOS4_PerfOpt_v1.3.zip`（仅供 Build 3 / Build 4 旧版用户）**：Build 5 已将全部黑屏修复与 SM8250 120Hz 调优原生内置到系统镜像中，**Build 5 用户无需刷入此模块**。

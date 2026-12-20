# Redmi K40 (`alioth`) 澎湃 OS 4 (`OS4.0.8.0.XPCCNXM`) 完整适配线刷包

基于小米 17 官方正式版 **HyperOS `OS4.0.8.0.XPCCNXM`（Android 17 / SDK 37）** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 完整移植重制，原生内置全硬件适配、端侧 AI、小米 17 特性、高通 OMX VPP 硬件动态画面补偿（MEMC）、**升级版 4.19.325 内核（Clang ThinLTO + AdrenoBoost v2.2 + TCP BBR + BakaSU `v4.2.0-rc3` + SuSFS `v2.2.0`）**，**原生移除小米/运营商追踪与系统广告组件、根治负一屏划入掉帧、亮屏黑屏死锁、后台死循环耗电与连续冷启掉帧——无需 Root、无需刷入任何模块即可纯净满血运行！**

> **最新版下载**：前往右侧 [Releases](../../releases) 页面获取 **`OS4.0.8.0-Build8`**，或直接使用下方「方式 A」一行命令全自动下载校验并刷机！

---

## 一、刷前必看（请先核对这 4 项）

| 核对项 | 必须满足的条件 | 说明 |
| :--- | :--- | :--- |
| **1. 机型核对** | **仅限 Redmi K40（代号 `alioth` / `M2012K11AC`）** | 切勿刷入 K40 Pro / K40S / 其他机型 |
| **2. BL 解锁** | **必须已解锁 Bootloader（BL）** | 未解 BL 无法线刷 |
| **3. 底包要求** | 官方 **澎湃 OS 1（`V816.0.6.0.TKHCNXM`）** 或同系澎湃移植版 | 本包保留原机 `vendor` / `odm` / 基带与指纹校准，不破坏信号与串号；若当前在老旧 MIUI 12/13 或类原生且底包过旧，建议先线刷一次官方 `V816.0.6.0.TKHCNXM` 再刷本包 |
| **4. 备份与线材** | 提前备份聊天记录与照片；使用支持数据传输的 USB 线 | 推荐插电脑主板**后置 USB 口**（避免机箱前置口或劣质扩展坞掉线） |

### 选「全新刷入（双清）」还是「保留数据升级」？

- **选「全新刷入（双清，清空数据）」**：从官方澎湃 OS 1、MIUI 14、类原生 AOSP、或其他作者移植包**首次刷入**本系列时**必须选择双清**，否则会卡米或报错。
- **选「保留数据升级（无损覆盖）」**：**仅限**当前已经运行本仓库同系 HyperOS 4（如 Build 3 / Build 4 / Build 5 / Build 6 / Build 7）的设备，可无损保留全部 App 与个人数据直接升级。

---

## 二、安装教程（两种方式任选其一，推荐方式 A）

### 方式 A：一行命令全自动刷机（推荐 · 新手友好）

本仓库提供开源纯文本跨平台刷机工具（[k40_flasher.ps1](./k40_flasher.ps1) / [k40_flasher.bat](./k40_flasher.bat) / [k40_flasher.sh](./k40_flasher.sh)），全自动完成：**下载官方 `platform-tools` → 拉取分卷（支持断点续传与自定义加速源）→ 合并解压 → 双阶段 SHA256 校验 → 核对 `alioth` 机型 / BL / 槽位 → 自动进 FastbootD 刷入并重启**。

#### 1. 手机进入 FASTBOOT 模式并连电脑
- 将手机**彻底关机**，长按 **「音量下键 + 电源键」** 直到屏幕出现 **`FASTBOOT`** 字样，用数据线连接电脑。
- *（如手机已开机并打开了「USB 调试」，也可直接连接电脑，工具会自动引导重启到 Fastboot）*

#### 2. 在电脑运行一行命令启动工具
- **Windows 10 / 11（打开 PowerShell，粘贴回车即可）**：
  ```powershell
  irm https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.ps1 | iex
  ```
  > 也可直接下载本仓库的 [k40_flasher.bat](./k40_flasher.bat) 双击运行（会自动拉取最新版脚本启动）。
- **macOS / Linux（打开终端，粘贴回车即可）**：
  ```bash
  bash <(curl -fsSL https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.sh)
  ```

#### 3. 按菜单选择数字执行
| 菜单数字 | 功能说明 | 适用场景 |
| :---: | :--- | :--- |
| **`[1]`** | **全自动下载 + 校验 + 全新刷入（双清）** | 首次从澎湃 1 / MIUI / 类原生刷入（**必选此项**） |
| **`[2]`** | **全自动下载 + 校验 + 保留数据升级** | 已在本仓库 HyperOS 4（Build 3~7），无损升级到 Build 8 |
| **`[3]`** | **本地刷机包 / 分卷刷入** | 已手动下载好分卷或完整 zip，拖入文件夹路径自动校验并刷入 |
| **`[4]`** | **仅刷入 `boot.img` 内核** | 保留系统与数据，单独更新 Build 6/7/8 升级内核 |
| **`[5]`** | **一键安装 `BakaSU_v4.2.0-rc3.APK`** | 开机并开启 USB 调试后，自动校验并安装配套 Root 管理器（可选） |
| **`[6]`** | **设备连接检测与刷前体检** | 刷前一键确认 ADB / Fastboot 驱动、机型 `alioth`、BL 已解锁、槽位 |
| **`[7]`** | **快捷重启工具** | 一键重启至 Fastboot / FastbootD / Recovery / 系统 |
| **`[8]`** | **切换 GitHub 下载源** | 国内网络直连较慢时，可填入自定义 GitHub 镜像加速前缀 |
| **`[9]`** | **开机后免 Root 一键配置（Build 8 新增）** | 一键切换**原生 AOSP 安装程序**（可无损恢复小米安装器）+ 关闭 14 项系统广告/预下载开关 + 负一屏/桌面极速 AOT 编译 + 可选安装 `TelemetryCleaner v1.7` |

> **刷入过程提示**：屏幕自动跳转进入 **`FASTBOOTD`** 界面（黑底橙/白字）后请勿拔线，等待 `system` / `system_ext` / `product` / `mi_ext` 全部写入完成（约 2~3 分钟）手机会自动重启。**首次双清开机约需 1~3 分钟，覆盖升级约需 30~60 秒**，请耐心等待。

---

### 方式 B：手动下载、合并与线刷（备选）

由于 GitHub Release 单文件限制 2 GB，完整线刷包分为 3 个分卷：
- `RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.001`
- `RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.002`
- `RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.003`
- `SHA256SUMS.txt`（校验清单）

#### 第 1 步：下载并合并解压（放到同一个纯英文路径，如 `D:\K40_OS408\`）
- **Windows**：
  - 使用 **7-Zip / Bandizip / WinRAR** 右键 `.zip.001` 选择「解压到当前文件夹」即可自动合并解压；
  - 或在 CMD 中手动合并：
    ```cmd
    copy /b RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.001+RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.002+RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.003 RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip
    ```
- **macOS / Linux**：
  ```bash
  cat RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip.00* > RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip
  shasum -a 256 -c SHA256SUMS.txt --ignore-missing
  unzip RedmiK40_HyperOS4_OS4.0.8.0_Build8_FastbootD.zip
  ```

#### 第 2 步：连接手机并运行刷机脚本
1. 手机关机后长按「音量下 + 电源键」进入 **`FASTBOOT`** 并连接电脑。
2. **Windows**：
   - 若电脑未安装 `fastboot`，下载 Google 官方 `platform-tools` 解压并把 `platform-tools` 文件夹放到解压目录内；
   - 首次跨系统刷入：双击 **`flash_windows_wipe_data.bat`**，待 9 个镜像 SHA256 全部校验通过后输入 **`YES`** 回车；
   - 同系 HyperOS 4 无损升级：双击 **`flash_windows_keep_data.bat`**，输入 **`YES`** 回车。
3. **macOS / Linux**：
   ```bash
   cd RedmiK40_HyperOS4_OS4.0.8.0_FastbootD
   chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh
   ```
   按提示选择 `1`（全新双清）或 `2`（保留数据升级）即可。

---

## 三、Build 8 核心适配特性与实测表现（纯净零模块满血）

### 1. Build 8 相比 Build 7 的核心升级
- **系统镜像原生移除小米/运营商遥测追踪与广告组件（9 大独立组件全清空）**：
  - 按 `TelemetryCleaner` 规则于 ROM 构建阶段直接移除 **9 个独立遥测与广告 APK**（严格保留高通 `com.qualcomm.qti.services.systemhelper`，双卡 5G/VoLTE 100% 正常）：
    - 遥测追踪：`SystemHelper`（`com.mobiletools.systemhelper`）、`AutoRegistration`（`com.xiaomi.registration`）、`RegService`（`com.miui.dmregservice`）、`MiSightService` / `MiSightServiceCn`（`com.miui.misightservice`）、`AnalyticsCore`（`com.miui.analytics`）
    - 系统广告引擎：`MSA`（`com.miui.systemAdSolution`）、`HybridPlatform`（`com.miui.hybrid` 快应用弹窗）、`MiBugReportOS4`（`com.miui.bugreport` 后台日志上报）
- **主页负一屏（`-1` 屏）划入掉帧专项根治**：
  - 实测定位 `com.miui.personalassistant` 划入时触发 `14,491` 条 `SKIA [ClipStack:ClipShader]` 渲染线程日志风暴 + `3,904` 条 `LauncherOverlay` 堆栈日志，且未接入 `schedtune/top-app`；
  - Build 8 于 `product/etc/build.prop` 原生静默全部 **11 项负一屏 `SKIA` / `LauncherOverlay` / `AssistantOverlay` / `flutter` 日志风暴标签**，并将 `system/etc/task_profiles.json` 中的 **`HighPerformanceWI`（`cpu/foreground_window`）** 原生接入 **`schedtune/top-app`**（共 7 组完整接线），彻底消除划入卡顿！
- **免 Root 一键切换「原生 AOSP 安装程序」+ 深度去广告 + 负一屏极速编译**：
  - 为确保双清开机 100% 稳定不卡米，系统镜像保留底层 `MIUIPackageInstaller`；开机后只需在刷机工具按 **`[9]`**（或直接运行压缩包内 `extras/k40_native_installer_and_noads.{bat,sh}`），无需 Root 即可 3 秒切换为纯净 **Android 原生安装程序（`com.android.packageinstaller`）**，同步关闭 14 项全局/系统/安全广告与后台预下载开关，并对桌面和负一屏执行全量 `speed` AOT 编译（随时可 1 键无损恢复小米安装器）。

### 2. Build 6 / Build 7 既有核心优势（完整继承）
- **彻底清理后台死循环与冗余占用**：
  - 永久停止原厂 `mi_ric_run` 异常循环服务（消除**每日 5,760 次无效进程拉起**）与无效 `mimd-service`（消除**每小时 20 秒空转 CPU 耗电**），`product/etc/build.prop` 零重复配置键。
- **升级版 4.19.325 内核（ThinLTO + AdrenoBoost v2.2 + TCP BBR + BakaSU v4.2.0-rc3 + SuSFS v2.2.0）**：
  - 全内核启用 **Clang ThinLTO** 跨模块优化、原生集成 **AdrenoBoost v2.2**（档位 `1`，仅活跃渲染时加速升频，空闲 0 功耗）及 **TCP BBR + FQ** 拥塞控制，完整保留 **BakaSU `v4.2.0-rc3 (35337/uapi:7)` + SuSFS `v2.2.0` + Baseband-guard**。
- **120Hz 防掉帧与连续冷启全链路优化（免 Root 原生内置）**：
  - 恢复内核 4.19 **`schedtune`（`/dev/stune`）** 调度通道（完整接入 `top-app`/`foreground_window`/`display`/`touch`/`rt`/`foreground`/`background` **7 组配置**）；
  - Adreno 650 120Hz 实时模糊管线（`throttling=0`, `bus_split=0`, `default_pwrlevel=4`, `min_pwrlevel=5`, `idle_timer=80`, `adrenoboost=1`）、`post-fs` 拓宽 120Hz GL VSync 窗口、解除 `sf_cores=4-7`、原生启用 `usap64` 预孵化池、12GB 内存防换出、WALT `75 85 / 55 65`、120ms InputBoost 与 LLCC/DDR `10ms` 总线轮询。

### 3. 同机实测数据（Redmi K40 `alioth`，SELinux Enforcing，冷启动零手动干预）

| 实测项目 | Build 5 基线 | **Build 8（含 Build 6/7 优化）** | 改善 / 占用评估 |
| :--- | ---: | ---: | :--- |
| **8 款 App 连续冷启 + 上滑回桌面丢帧** | `+280` 帧（GPU `+240`） | **`+0` 帧（GPU `+0`）** | **丢帧清零（-100%）** |
| **8 款 App 连续冷启动平均耗时** | `988 ms` | **`578 ms`** | **提速 41.5%**（计算器 `408ms` / B站 `902ms`） |
| **主页负一屏连续划入丢帧 / 日志风暴** | `+4` 帧 / `14,491` 条 SKIA | **`+0` 帧 / `0` 条 SKIA** | **P50 `8ms→7ms`、P95 `15ms→12ms`、掉帧 `0.07%`** |
| **设置页 120Hz 极速滑动掉帧率** | `21.05%` | **`0.09%`**（`1/1105` 帧） | **P95=`5ms` / P99=`8ms`**（99.91% 满帧） |
| **B站 120Hz 信息流快速滑动掉帧率** | — | **`0.00%`**（`0/796` 帧） | **P50=`6ms` 零掉帧** |
| **控制中心实时高斯模糊反复下拉** | — | **`0.34%`**（`7/2074` 帧） | **P50=`8ms` / P90=`10ms`**，14/14 图标完整 |
| **桌面 / 壁纸 ZRAM 换出体积** | `41 MB` / `67 MB` | **`0.5 MB` / `0.5 MB`** | **换出量减少 99%**，切回桌面零卡顿 |
| **12GB 内存与 ZRAM 占用合理性** | — | **可用 `4.6 GB` / ZRAM 仅占 `171 MB`** | 压缩比 `3.84:1`，`kswapd0` 极低负载 |
| **大核/超大核待机 C1 深度休眠率** | — | **`cpu4~7` 97.3% ~ 98.3% 休眠** | `core_ctl=0` 零额外待机耗电，待机温度 **`19.2°C`** |
| **后台僵尸拉起 / `mimd` 空转 / 追踪广告** | `5760次/天` / `20s/时` | **`0` / `0` / `9 大组件原生移除`** | 全程零死循环、零 `init` 拒绝、零系统广告引擎 |

### 4. 全套硬件、黑屏根治与小米 17 特性（完整保留）
- **零模块亮屏黑屏死锁根治**：`k40_displayfeature.default.so` ARM64 PIC 互斥锁补丁于 `post-fs` 原生挂载，5× 息屏亮屏 100% 秒亮。
- **小米 17 特性**：碰一碰小米互传（MiTouch）、AI 动态锁屏壁纸、乘车晕车舒缓模式、全彩/局域息屏 AOD、杜比视界提亮、超级省电、蓝牙音频共享 UI / Watch HFP。
- **全硬件与端侧 AI**：原生高通 OMX VPP 硬件动态画面补偿（MEMC）、红外遥控（30–56 kHz）、NFC 门禁/公交卡、GPS（HIDL `gnss@2.1`）、杜比全景声、24-bit 录音、8 镜头相机与本地 OCR、23 项 SM8250 CPU 端侧太乙 AI 模型。

---

## 四、可选配套工具（零模块即可满血，按需安装）

> **重要提醒**：Build 8 已将黑屏修复、SM8250 120Hz 调度/GPU/内存优化、负一屏抗卡顿、9 大遥测与广告组件清理及小米 17 特性全部原生内置到系统镜像中。**不 Root、不刷任何模块即可纯净满血使用！**

1. **开机后一键配置脚本（`extras/k40_native_installer_and_noads.{bat,sh}` 或主工具 `[9]`，免 Root）**
   - 一键切换**原生 AOSP 安装程序**（随时可无损恢复小米安装器）、同步关闭 14 项系统广告/预下载开关，并对桌面与负一屏执行全量 `speed` AOT 编译。
2. **`BakaSU_v4.2.0-rc3.APK`（可选 · 配套 Root 管理器）**
   - 与内核原生驱动 `v4.2.0-rc3 (35337/uapi:7)` + `SuSFS v2.2.0` 一比一对齐；需要 Root / 模块 / 隐藏环境的用户直接安装（或在命令行工具选 `[5]`）即可。
3. **`TelemetryCleaner-v1.7.apk`（可选 · 开源遥测组件检查/清理 App）**
   - 来自开源项目 `Eynnzerr/TelemetryCleaner` v1.7（已校验官方 SHA256），Build 8 已在系统镜像中直接移除相关小米/运营商组件，附带此 APK 便于有需要的用户可视化复查或二次清理。
4. **`HyperOS4_MEMC_AllInOne_v2.1.zip`（可选 · 第三方视频 MEMC 白名单模块）**
   - 系统自带的高通硬件补帧开箱可用；仅当你希望为 **抖音、TikTok、快手、小红书、B站、Twitch、浏览器** 等 **61 款第三方视频 App** 解锁视频工具箱动态画面补偿开关，或一键切换 OMX（`rank=0`）/ C2 动图兼容（`rank=512`）时，在 BakaSU 中刷入即可。

---

## 五、常见问题排查（FAQ）

1. **Windows 识别不到 Fastboot / 进入 FastbootD 后掉线？**
   - 手机在 Fastboot 和 FastbootD 下分别对应「Android Bootloader Interface」和「ADB/FastbootD Interface」驱动。
   - 请安装最新版 **MiFlash（点击左上角 Driver 安装驱动）** 或在设备管理器中为带黄色感叹号的 `Android` 设备手动指定 Google USB Driver，并优先使用主板**后置 USB 口**。
2. **刷机时终端提示 `Invalid sparse file format at header magic` 是报错吗？**
   - **完全正常，不是报错！** 本包采用原生高压缩率 EROFS 镜像，`fastboot` 检测到非稀疏格式后会自动按 256MB 分片写入（随后会看到 `Sending sparse ... OKAY`），等待全部 `OKAY` 即可。
3. **如何关闭侧边指纹误触唤醒小爱同学？**
   - 进入「设置 → 更多设置 → 快捷手势 → 语音助手」，关闭「长按电源键 0.5 秒唤醒小爱同学」。
4. **动态画面补偿（MEMC）怎么触发？**
   - 需同时满足：在「设置 → 显示与亮度 → AI 大师画质引擎 → 动态画面补偿」中打开开关、关闭省电模式与性能模式、播放 24/30fps 非 HDR 视频。
5. **刷入后想回退官方澎湃 OS 1 怎么办？**
   - 随时可在电脑使用小米官方 MiFlash 线刷官方 `alioth` 澎湃 OS 1（`V816.0.6.0.TKHCNXM`）线刷包无痛回退（注意不要勾选“全部删除并 Lock”以免误锁 BL）。

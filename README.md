# Redmi K40 (`alioth`) 澎湃 OS 4 · 小米 18 (`OS4.0.6.0.XEQCNXM`) 全功能完整适配线刷包

基于最新 **小米 18 官方正式版 HyperOS 4 (`OS4.0.6.0.XEQCNXM`，Android 17 / SDK 37)** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 全量深度移植重制。完整适配 **小米 18 官方开机第一屏（`logo.img`）与 1080×2400 开机动画**、**全量 `mi_ext` 特性与 4 个高优先级伴生静态 RRO**、**恢复 K40 硬件 DC 调光（防闪烁模式）+ 青山护眼 4.0**、**原生修复多软件后台内存爆满与掉帧（缓存进程上限原生锁定 `48`）**、**高通 OMX VPP 硬件动态画面补偿（MEMC）** 与 **升级版 4.19.325 内核（Clang ThinLTO + AdrenoBoost v2.2 + TCP BBR + BakaSU `v4.2.0-rc3` + SuSFS `v2.2.0`）**，原生移除小米/运营商遥测追踪、系统广告与异构机型残留——**无需 Root、无需刷入任何模块即可纯净满血运行！**

> **最新版下载**：前往右侧 [Releases](../../releases) 页面获取 **`OS4.0.6.0-Xiaomi18-Build4`**，或直接使用下方「方式 A」一行命令全自动下载、校验并刷机！

---

## 一、刷前必看（请先核对这 4 项）

| 核对项 | 必须满足的条件 | 说明 |
| :--- | :--- | :--- |
| **1. 机型核对** | **仅限 Redmi K40（代号 `alioth` / `M2012K11AC`）** | 切勿刷入 K40 Pro / K40S / 其他机型 |
| **2. BL 解锁** | **必须已解锁 Bootloader（BL）** | 未解 BL 无法线刷 |
| **3. 底包要求** | 官方 **澎湃 OS 1（`V816.0.6.0.TKHCNXM`）** 或同系澎湃移植版 | 本包严格保留原机 `vendor` / `odm` / 基带与指纹校准，不破坏信号与串号；若当前在老旧 MIUI 12/13 或类原生且底包过旧，建议先线刷一次官方 `V816.0.6.0.TKHCNXM` 再刷本包 |
| **4. 备份与线材** | 提前备份聊天记录与照片；使用支持数据传输的 USB 线 | 推荐插电脑主板**后置 USB 口**（避免机箱前置口或劣质扩展坞掉线） |

### 选「全新刷入（双清）」还是「保留数据升级」？

- **选「全新刷入（双清，清空数据）」**：从官方澎湃 OS 1、MIUI 14、类原生 AOSP、或其他作者移植包**首次刷入**本系列时**必须选择双清**，否则会卡米或报错。
- **选「保留数据升级（无损覆盖）」**：适用于当前已运行本仓库同系 HyperOS 4（Android 17 / SDK 37，含小米 17 `OS4.0.8.0` 及小米 18 早期测试版）的设备；**升级前仍强烈建议备份重要数据**（实机测试从同系 OS4 无损覆盖可 34 秒秒开进入桌面，如遇个别三方 App 异常再考虑双清）。

---

## 二、安装教程（两种方式任选其一，推荐方式 A）

### 方式 A：一行命令全自动刷机（推荐 · 新手友好）

本仓库提供开源纯文本跨平台刷机工具（[k40_flasher.ps1](./k40_flasher.ps1) / [k40_flasher.bat](./k40_flasher.bat) / [k40_flasher.sh](./k40_flasher.sh)），全自动完成：**下载官方 `platform-tools` → 拉取分卷（支持断点续传与自定义加速源）→ 合并解压 → 双阶段 SHA256 校验（全部 10 分区镜像）→ 核对 `alioth` 机型 / BL / 槽位 → 刷入引导与小米 18 开机第一屏 → 自动进 FastbootD 刷入动态分区并重启**。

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
| **`[2]`** | **全自动下载 + 校验 + 保留数据升级** | 已在本仓库 HyperOS 4（Android 17），无损升级到小米 18 Build 4 |
| **`[3]`** | **本地刷机包 / 分卷刷入** | 已手动下载好分卷或完整 zip，拖入文件夹路径自动校验并刷入 |
| **`[4]`** | **单独刷入 `boot.img` 内核 或 小米 18 `logo.img` 开机第一屏** | 保留系统与数据，一键拉取并单独更新升级内核或小米 18 开机第一屏 |
| **`[5]`** | **一键安装 `BakaSU_v4.2.0-rc3.APK`** | 开机并开启 USB 调试后，自动校验并安装配套 Root 管理器（可选） |
| **`[6]`** | **设备连接检测与刷前体检** | 刷前一键确认 ADB / Fastboot 驱动、机型 `alioth`、BL 已解锁、槽位 |
| **`[7]`** | **快捷重启工具** | 一键重启至 Fastboot / FastbootD / Recovery / 系统 |
| **`[8]`** | **切换 GitHub 下载源** | 国内网络直连较慢时，可填入自定义 GitHub 镜像加速前缀 |
| **`[9]`** | **开机后免 Root 一键配置** | 一键切换**原生 AOSP 安装程序**（可无损恢复小米安装器）+ 关闭 14 项系统广告/预下载开关 + 负一屏/桌面极速 AOT 编译 + 可选安装 `TelemetryCleaner v1.7` |

> **刷入过程提示**：先在 Bootloader 刷入 `boot` / `vendor_boot` / `dtbo` / `vbmeta` / `vbmeta_system` / `logo`，随后自动跳转进入 **`FASTBOOTD`** 界面（黑底橙/白字）写入 `system` / `system_ext` / `product` / `mi_ext`（约 2~3 分钟），全程请勿拔线。完成后手机自动重启：**首次双清开机约需 1~3 分钟，覆盖升级约需 30~40 秒**。

---

### 方式 B：手动下载、合并与线刷（备选）

由于 GitHub Release 单文件限制 2 GB，完整 10 分区线刷包分为 4 个分卷（以 Release 页面 `SHA256SUMS.txt` 为准）：
- `RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip.001` ~ `.004`
- `SHA256SUMS.txt`（校验清单）

#### 第 1 步：下载并合并解压（放到同一个纯英文路径，如 `D:\K40_XM18\`）
- **Windows**：
  - 使用 **7-Zip / Bandizip / WinRAR** 右键 `.zip.001` 选择「解压到当前文件夹」即可自动合并解压；
  - 或在 CMD 中手动合并后解压：
    ```cmd
    copy /b RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip.001+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip.002+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip.003+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip.004 RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip
    ```
- **macOS / Linux**：
  ```bash
  cat RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip.00* > RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip
  shasum -a 256 -c SHA256SUMS.txt --ignore-missing
  unzip RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build4_FastbootD.zip
  ```

#### 第 2 步：连接手机并运行刷机脚本
1. 手机关机后长按「音量下 + 电源键」进入 **`FASTBOOT`** 并连接电脑。
2. **Windows**：
   - 若电脑未安装 `fastboot`，下载 Google 官方 `platform-tools` 解压并把 `platform-tools` 文件夹放到解压目录内；
   - 首次跨系统刷入：双击 **`flash_windows_wipe_data.bat`**，待 10 个镜像 SHA256 全部校验通过后输入 **`YES`** 回车；
   - 同系 HyperOS 4 无损升级：双击 **`flash_windows_keep_data.bat`**，输入 **`YES`** 回车。
3. **macOS / Linux**：
   ```bash
   cd RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_FastbootD
   chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh
   ```
   按提示选择 `1`（全新双清）或 `2`（保留数据升级）即可。

---

## 三、小米 18 `OS4.0.6.0` Build 4 全量深度适配与实测表现

### 1. 小米 18 核心迁移与全系统深度适配（Build 4 全部完成）
- **小米 18 官方开机第一屏（`logo.img`）+ 1080×2400 开机动画完整适配**：
  - 从小米 18 UEFI `imagefv.img` 逆向解包提取 2026 全新 `MI` 圆角徽标与 3D 绿机器人 `Powered by Android` 开机第一屏，1:1 像素级重构为 K40 原生 `LOGO!!!!`（`1080×2400 24bpp`，无损位级保留 K40 原厂 `slot[1]` 米兔 Fastboot 界面与 `slot[3]` 校验提示屏）；
  - 同步将小米 18 澎湃 OS 4 `bootanimation.zip` 从 `1120×2436` 1:1 适配重采样至 K40 原生 `1080×2400`（`ZIP_STORED` 零解压卡顿）。
- **彻底解决多软件开启卡顿与内存占用异常（零 ADB 原生锁定）**：
  - 逆向反编译 `miui-services.jar` 定位根因：小米 18 SPC 内存服务默认将 `persist.sys.mms.cache_limit` 拉高至 **`1000`** 并覆盖 Android `DeviceConfig`，导致 K40 12GB 内存被过量缓存进程塞满、频繁触发回收与界面掉帧；
  - Build 4 在 `product/etc/build.prop` 与 `init.k40_opt.rc` 原生配置 `persist.sys.mms.cache_limit=48` / `lowermem=32` / `bg_apps_limit=48`，开机无需任何 ADB 命令即原生锁定 **`CUR_MAX_CACHED_PROCESSES = 48`**（空进程上限 `24`）；同步清除错误的 `vendor.zram.disable=1` 与 `persist.sys.mmms.switch=true`，完整启用 PSI `lmkd`（`psi_fds=3`）。
- **恢复 K40 硬件 DC 调光（防闪烁模式）+ 适配小米青山护眼 4.0**：
  - 清除屏蔽 K40 硬件 DC 调光的 `hide_flicker_backlight` 属性与高频 PWM 文案覆写，设置页完整恢复**「防闪烁模式（低亮度 DC 调光）」**与**「平滑调光」**；
  - 通过高优先级伴生静态 RRO 原生注入小米 18 青山护眼 4.0 参数（`green_mountain_eyecare_version=4`、`eye_care_technology_index=6`、`is_new_eye_care=true`）。
- **全量移植小米 18 `mi_ext` 特性与 4 个高优先级伴生静态 RRO 覆盖层**：
  - 全量移植小米 18 25+ 项 `cust_features` XML（`cust_features.xml`、`cust_sim_features.xml`、各地区运营商配置及过滤 5 项 `venice` 专属硬件键后的 `device_features.xml`，彻底消除 `ImsSignalQualityHelper` 信号 NPE）、桌面上下文搜索/虚拟卡/OZO 音频权限与配置，以及 **23 项 SM8250 CPU 端侧太乙 AI 模型**（严格剔除 8950 NPU 异构文件与遥测组件）；
  - 独立编译并签名 4 个 Android 17 伴生静态 RRO（严格保留 K40 屏幕挖孔/圆角参数不篡改）：
    1. `K40AospHyperOS4Overlay.apk`：内置小米 18 官方默认壁纸、120Hz 峰值刷新率、全彩 AOD 壁纸与静音键等核心参数；
    2. `K40MiuiRomHyperOS4Overlay.apk`：青山护眼 4.0、21 款限流保护白名单与新通信配置；
    3. `K40SettingsHyperOS4Overlay.apk`：护眼技术索引 `6`、蓝牙 MMA 特性对齐；
    4. `K40SystemUIHyperOS4Overlay.apk`：内置小米 18 澎湃 OS 4 有线/快充/超级快充动画视频与状态栏配色。
- **纯净零遥测去广告 + 全量日志/SELinux 零报错修复**：
  - 构建阶段直接移除 10+ 项小米/运营商遥测追踪、系统广告引擎与 `venice` 异构残余（`SystemHelper` / `AutoRegistration` / `RegService` / `MiSightService` / `MiSightServiceCn` / `AnalyticsCore` / `MSA` / `HybridPlatform` / `MiBugReportOS4` / `NtnSatApp` / `MiAONServiceX` / `sm8950` 策略等，释放 `161.7 MiB`，严格保留高通 `com.qualcomm.qti.services.systemhelper` 保证双卡 5G/VoLTE 满分运行）；
  - 禁用 SM8250 不支持的 8 项蓝牙 LE Audio / Auracast 属性消除音频日志报错；修复全新双清默认铃声（`MiRemix.ogg` / `Bubble.ogg` / `Morning.ogg`）；修正 `ro.product.product.{device,model}=alioth/M2012K11AC`；补齐 SELinux `30.0.compat.cil` 规则并静默负一屏 `SKIA` / `UniperfJavaClient` / `MiuiBoosterUtils` 日志风暴；永久停用 `mi_ric_run` 与 `mimd-service` 空转；`product.img` 启用 EROFS LZ4 压缩，`super` 分区拥有 **`909.8 MiB`** 充裕余量。

### 2. 升级版内核与 120Hz 满帧架构（免 Root 原生内置）
- **升级版 4.19.325 内核**：Clang ThinLTO 跨模块优化 + 原生 **AdrenoBoost v2.2**（档位 `1`，活跃渲染秒升频、空闲 0 功耗）+ **TCP BBR/FQ** + **BakaSU `v4.2.0-rc3 (35337/uapi:7)` + SuSFS `v2.2.0` + Baseband-guard**；
- **120Hz 防掉帧与黑屏根治**：完整恢复 4.19 `schedtune`（`top-app`/`foreground_window`/`display`/`touch`/`rt`/`foreground`/`background` 7 组接线）、`post-fs` 原生挂载 `k40_displayfeature.default.so` 互斥锁补丁根治亮屏黑屏死锁、Adreno 650 实时模糊管线、`usap64` 预孵化池与 WALT 调度优化。

### 3. Redmi K40 (`alioth`) 实机终审数据（Build 4，SELinux Enforcing，零模块零 ADB 干预）

| 实测项目 | Build 4 实机数据 | 状态 / 评价 |
| :--- | :--- | :--- |
| **系统版本 / 校验** | `OS4.0.6.0.XEQCNXM`（Android 17 / SDK 37）/ `SELinux Enforcing` | 10 分区镜像与 4 个伴生 RRO 100% `[x]` 生效 |
| **冷开机耗时** | **`34 秒`**（含小米 18 `logo.img` 第一屏 + 1080×2400 开机动画） | 极速进桌面，零卡米 |
| **10 款重型 App 连续压测 + 3× 控制中心模糊 + 负一屏划入** | SurfaceFlinger 累计丢帧 **`+1` 帧**（`791 → 792`） | **全程 `0` 崩溃 / `0` FATAL EXCEPTION** |
| **后台缓存进程上限（免 ADB 原生生效）** | **`CUR_MAX_CACHED_PROCESSES = 48`**（空进程 `24`） | 根治默认 `1000` 导致的后台爆内存与掉帧 |
| **压测后 12GB 内存与 ZRAM 占用** | 可用内存 **`8.19 GB`**（空闲 `1.54 GB`），ZRAM 仅 **`6.86 MB`** | 内存余量极高、切回桌面零重载 |
| **机身温控与后台异常** | 电池温度 **`23.5°C`**，`mi_ric_run` / `mimd-service` 均 `stopped` | `0` `ImsSignalQualityHelper` NPE / `0` `Uniperf` 报错 |
| **硬件与特色功能全检** | 徕卡多摄（0.6x~5x + HLG）、NFC、红外、双卡 5G SA、Wi-Fi、蓝牙、杜比全景声、GPS、硬件 MEMC、**硬件 DC 调光（防闪烁）**、青山护眼 4.0、超级岛、碰一碰互传、柔光玻璃/轻透磨砂材质、小爱与端侧 AI | **全项实机点亮通过** |

---

## 四、可选配套工具（零模块即可满血，按需安装）

> **重要提醒**：Build 4 已将小米 18 开机第一屏与动画、4 个伴生 RRO、`mi_ext` 特性、原生 `48` 缓存进程控流、硬件 DC 调光恢复、黑屏修复、120Hz 调度优化及遥测广告清理全部原生内置到系统镜像中。**不 Root、不刷任何模块即可纯净满血使用！**

1. **开机后一键配置工具（`extras/k40_native_installer_and_noads.{bat,sh}` 或主工具 `[9]`，免 Root）**
   - 一键切换**原生 AOSP 安装程序**（随时可无损恢复小米安装器）、同步关闭 14 项系统广告/预下载开关，并对桌面与负一屏执行全量 `speed` AOT 编译。
2. **`BakaSU_v4.2.0-rc3.APK`（可选 · 配套 Root 管理器）**
   - 与内核原生驱动 `v4.2.0-rc3 (35337/uapi:7)` + `SuSFS v2.2.0` 一比一对齐；需要 Root / 模块 / 隐藏环境的用户直接安装（或在命令行工具选 `[5]`）即可。
3. **`TelemetryCleaner-v1.7.apk`（可选 · 开源遥测组件检查/清理 App）**
   - 来自开源项目 `Eynnzerr/TelemetryCleaner` v1.7（已校验官方 SHA256），Build 4 已在系统镜像中直接移除相关小米/运营商组件，附带此 APK 便于有需要的用户可视化复查或二次清理。
4. **`HyperOS4_MEMC_AllInOne_v2.1.zip`（可选 · 第三方视频 MEMC 白名单模块）**
   - 系统自带的高通硬件补帧开箱可用；仅当你希望为 **抖音、TikTok、快手、小红书、B站、Twitch、浏览器** 等 **61 款第三方视频 App** 解锁视频工具箱动态画面补偿开关，或一键切换 OMX（`rank=0`）/ C2 动图兼容（`rank=512`）时，在 BakaSU 中刷入即可。

---

## 五、常见问题排查（FAQ）

1. **Windows 识别不到 Fastboot / 进入 FastbootD 后掉线？**
   - 手机在 Fastboot 和 FastbootD 下分别对应「Android Bootloader Interface」和「ADB/FastbootD Interface」驱动。
   - 请安装最新版 **MiFlash（点击左上角 Driver 安装驱动）** 或在设备管理器中为带黄色感叹号的 `Android` 设备手动指定 Google USB Driver，并优先使用主板**后置 USB 口**。
2. **刷机时终端提示 `Invalid sparse file format at header magic` 是报错吗？**
   - **完全正常，不是报错！** 本包采用原生高压缩率 EROFS 镜像，`fastboot` 检测到非稀疏格式后会自动按 256MB 分片写入（随后会看到 `Sending sparse ... OKAY`），等待全部 `OKAY` 即可。
3. **如何开启硬件 DC 调光（防闪烁模式）？**
   - 进入「设置 → 显示与亮度 → 防闪烁模式」，勾选「防闪烁模式（在低亮度下使用 DC 调光，降低视觉疲劳）」即可生效。
4. **如何关闭侧边指纹误触唤醒小爱同学？**
   - 进入「设置 → 更多设置 → 快捷手势 → 语音助手」，关闭「长按电源键 0.5 秒唤醒小爱同学」。
5. **动态画面补偿（MEMC）怎么触发？**
   - 需同时满足：在「设置 → 显示与亮度 → AI 大师画质引擎 → 动态画面补偿」中打开开关、关闭省电模式与性能模式、播放 24/30fps 非 HDR 视频。
6. **刷入后想回退官方澎湃 OS 1 怎么办？**
   - 随时可在电脑使用小米官方 MiFlash 线刷官方 `alioth` 澎湃 OS 1（`V816.0.6.0.TKHCNXM`）线刷包无痛回退（注意不要勾选“全部删除并 Lock”以免误锁 BL）。

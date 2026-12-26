# Redmi K40 (`alioth`) 澎湃 OS 4 · 小米 18 (`OS4.0.6.0.XEQCNXM`) · ACK 6.18.39 主线内核完整线刷包

基于 **小米 18 官方正式版 HyperOS 4 (`OS4.0.6.0.XEQCNXM`，Android 17 / SDK 37)** 为 **Redmi K40（代号 `alioth`，骁龙 870）** 全量深度移植，并在 **Build 5** 正式搭载全新独立零模块 **Linux 6.18.39 主线内核（RC36）**，同时升级为 **12 分区全独立直刷包**（内置脱敏只读 EROFS `vendor` / `odm`，支持从官方澎湃 OS 1 / MIUI 14 / 类原生 AOSP 一步到位直刷）并随包附带 **4.19.325 稳定回退内核**，零数据损失随时自由切换。

> **最新版下载**：前往右侧 [Releases](../../releases) 页面获取 **`OS4.0.6.0-Xiaomi18-Build5-ACK618`**，或直接使用下方「方式 A」一行命令全自动下载、校验并刷机！

---

## 一、已知问题与双内核选择说明（刷前必看）

本版本默认刷入 **ACK 6.18.39（RC36）主线内核**（120Hz 满帧丝滑、零模块独立引导、原生 BakaSU GKI2），经真机逐项硬件审计，目前仅剩以下 **3 项轻量已知限制**（日常核心硬件——双卡 5G SA/VoLTE、Wi-Fi 6、蓝牙、NFC、红外万能遥控、息屏双击亮屏 DT2W、56 路传感器、8 镜头徕卡相机、闪光灯、双扬声器/USB-C 音频、马达、侧边指纹、33W 快充、120Hz 硬件 DC 调光、GPU/视频硬解——已全部实机通过）：

| 编号 | 6.18.39 内核已知问题 | 影响说明 / 替代方案 |
| :---: | :--- | :--- |
| **1** | **无超声波距离传感器（通话息屏）** | 高通原厂闭源音频超声波驱动（`mius`）仅绑定 4.19 音频框架；通话时可手动按电源键息屏，或一键回退 4.19 内核 |
| **2** | **不支持息屏“小爱同学”语音唤醒** | 4.19 旧版 ADSP SoundTrigger 热词引擎不兼容 6.18 音频栈；亮屏/按键唤起小爱与全部语音功能正常 |
| **3** | **蓝牙音频（A2DP）走软件编码** | 已自动切换标准软件编码，蓝牙耳机播放/通话正常，仅无硬件 Offload 低功耗卸载 |
| **注** | **6.18 下进 FastbootD 的兼容处理** | 6.18 内核下直接进 FastbootD 会触发 USB 写入异常；本仓库刷机脚本已自动先用 `4.19` 引导进 FastbootD 再写入 6.18，全程无感 |

> **如何一键回退 4.19.325 内核？**  
> 如果你强依赖**通话超声波息屏**或**息屏语音唤醒小爱同学**，随时可零数据损失回退至随包提供的 **`boot_4.19_fallback.img`**（`4.19.325` ThinLTO + AdrenoBoost v2.2 + TCP BBR + BakaSU `v4.2.0-rc3` + SuSFS `v2.2.0`）：
> - **命令行工具一键回退**：运行下方一行命令 → 选 **`[4]`** → 选 **`[2] 一键回退 4.19.325 稳定内核`**；
> - **手动 Fastboot 回退**：手机进 Bootloader（音量下 + 电源键），执行 `fastboot flash boot_a boot_4.19_fallback.img && fastboot reboot`（若当前为 `_b` 槽位则刷 `boot_b`）。

---

## 二、刷机兼容性与刷前核对（支持官方 OS1 / MIUI 14 / 类原生直刷）

| 核对项 | 必须满足的条件 | 说明 |
| :--- | :--- | :--- |
| **1. 机型核对** | **仅限 Redmi K40（代号 `alioth` / `M2012K11AC`）** | 切勿刷入 K40 Pro / K40S / 其他机型 |
| **2. BL 解锁** | **必须已解锁 Bootloader（BL）** | 未解 BL 无法线刷 |
| **3. 跨系统直刷兼容** | **支持从官方澎湃 OS 1 / MIUI 14 / 类原生 AOSP / 任意 OS4 一键直刷** | Build 5 升级为 **12 分区全独立包**（内置脱敏只读 EROFS `vendor.img` + `odm.img`，无需再单独寻找 OS4 底包）；严格不触碰 `persist` / `modemst` / `fsg` / 基带分区，不丢信号与串号。<br>*注：若当前处于极老旧的 Android 11/12 底包（MIUI 12/13），建议先线刷一次官方 `V816.0.6.0.TKHCNXM` 底层固件再直刷本包。* |
| **4. 备份与线材** | 提前备份聊天记录与照片；使用支持数据传输的 USB 线 | 推荐插电脑主板**后置 USB 口** |

### 选「全新直刷（双清）」「保留数据升级」还是「仅升级内核」？
- **从官方澎湃 OS 1 / MIUI 14 / 类原生 AOSP / 其他作者移植包首次刷入**：选 **`[1]` 12 分区全新直刷（双清）**。
- **已在小米 18 `OS4.0.6.0` Build 4（同系 OS4）**：
  - 仅体验 **6.18.39 RC36 主线内核**：无需下载 7.7 GB 完整包！直接选 **`[4]` → `[1]`**（仅下载 `98.5 MB` `boot.img`，30 秒无损升级）；
  - 完整升级 Build 5 全部 12 分区：备份后选 **`[2]` 保留数据升级**。

---

## 三、安装教程（推荐使用方式 A 一行命令全自动刷机）

### 方式 A：一行命令全自动刷机（推荐 · 自动防变砖校验）

本仓库提供开源纯文本跨平台工具（[k40_flasher.ps1](./k40_flasher.ps1) / [k40_flasher.bat](./k40_flasher.bat) / [k40_flasher.sh](./k40_flasher.sh)），全自动完成：**下载官方 `platform-tools` → 拉取分卷（支持断点续传/自定义加速源）→ 合并解压 → 全量 SHA256 校验 → 核对 `alioth` / BL / 槽位 → 4.19 引导进入 FastbootD → 刷入全部 12 分区 → 写入所选内核（6.18 或 4.19）并重启**。

#### 1. 手机进入 FASTBOOT 模式并连电脑
- 将手机**彻底关机**，长按 **「音量下键 + 电源键」** 直到屏幕出现 **`FASTBOOT`** 字样，用数据线连接电脑。
- *（如手机已开机并开启了「USB 调试」，也可直接连接电脑，工具会自动引导重启到 Fastboot）*

#### 2. 在电脑运行一行命令启动工具
- **Windows 10 / 11（打开 PowerShell，粘贴回车即可）**：
  ```powershell
  irm https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.ps1 | iex
  ```
  > 也可直接下载本仓库的 [k40_flasher.bat](./k40_flasher.bat) 双击运行。
- **macOS / Linux（打开终端，粘贴回车即可）**：
  ```bash
  bash <(curl -fsSL https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.sh)
  ```

#### 3. 常用菜单功能速查
| 菜单 | 功能说明 | 适用场景 |
| :---: | :--- | :--- |
| **`[1]`** | **全自动下载 + 校验 + 12 分区全新直刷（双清）** | 官方澎湃 1 / MIUI 14 / 类原生 AOSP **一步到位直刷**（可选 6.18 或 4.19 内核） |
| **`[2]`** | **全自动下载 + 校验 + 12 分区保留数据升级** | 已在本仓库 HyperOS 4（Android 17）无损覆盖升级 |
| **`[3]`** | **使用本地刷机包 / 分卷刷入** | 已手动下载分卷或完整 zip，拖入路径自动校验并刷入 |
| **`[4]`** | **独立内核升级 / 一键回退 4.19 / 小米 18 首屏** | 零数据损失一键升级 **`6.18.39 RC36`**、**一键回退 `4.19.325`**、或刷入 `logo.img` |
| **`[5]`** | **一键安装 `BakaSU_v4.2.0-rc3.APK`** | 开机开启 USB 调试后自动安装配套 Root 管理器（6.18 与 4.19 均原生支持） |
| **`[6]`** | **设备连接检测与刷前体检** | 核对 ADB / Fastboot 驱动、机型 `alioth`、BL 解锁与当前槽位 |
| **`[8]`** | **切换 GitHub 下载源** | 国内直连慢时可设置自定义 GitHub 镜像加速前缀 |
| **`[9]`** | **开机后免 Root 一键配置** | 一键切换**原生 AOSP 安装程序**（可无损恢复）+ 14 项去广告开关 + 负一屏/桌面极速 AOT 编译 |

---

### 方式 B：手动下载分卷、合并与离线线刷

完整 12 分区线刷包（同时内置 `boot.img` 6.18.39 与 `boot_4.19_fallback.img` 4.19.325）分为 5 个分卷：
- `RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.001` ~ `.005`
- `SHA256SUMS.txt`

1. **合并与解压**（放到纯英文路径，如 `D:\K40_OS4\`）：
   - **Windows**：用 **7-Zip / Bandizip** 右键 `.zip.001` 解压即可；或在 CMD 执行：
     ```cmd
     copy /b RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.001+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.002+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.003+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.004+RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.005 RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip
     ```
   - **macOS / Linux**：
     ```bash
     cat RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip.00* > RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip
     shasum -a 256 -c SHA256SUMS.txt --ignore-missing
     unzip RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip
     ```
2. **连接手机进 `FASTBOOT` 运行脚本**：
   - **Windows**：首次跨系统直刷双击 **`flash_windows_wipe_data.bat`**；同系 OS4 升级双击 **`flash_windows_keep_data.bat`**；单独在 6.18 / 4.19 内核间切换双击 **`switch_kernel_windows.bat`**。
   - **macOS / Linux**：进入解压目录执行 `chmod +x flash_mac_linux.sh && ./flash_mac_linux.sh`。

---

## 四、Build 5（ACK 6.18.39 RC36）核心升级亮点

1. **全新独立零模块 ACK 6.18.39（RC36）主线内核（Strict `SELinux=Enforcing`）**：
   - **120Hz 满帧与跟手性深度优化**：460MHz MDP 活跃时钟保底 + 并行 DRM GPU Fence 等待（SurfaceFlinger present P95 `7.87ms < 8.33ms`，桌面滑动 `0/166` 丢帧）、`ft8756` 触控零分配热路径、GICv3 中断分核（触控 CPU4 / 显示 CPU5）、禁用 `MiuiMemoryService` `MADV_PAGEOUT` 后台换出风暴、原生 6.18 `millet.c` 墓碑冻结与 PSI LMKD。
   - **全硬件核心驱动补全**：新增 `/dev/ir_spi` **红外万能遥控驱动**（30–56 kHz，`988000.spi` 实测发码正常）、新增 **FT8756 息屏双击亮屏（DT2W）与息屏单击（AOD）手势唤醒**（完整对接 HyperOS `/dev/xiaomi-touch` 开关）、修复 NFC `nq-nci` 2.15s `i2c select()` 超时风暴（0 错误）、补全 **QTI ThermalHAL 2.0**（16 路真实温区 + 4 路温控冷却设备）、修复手电筒 `cam-torch0` 与 CamX `flash_state`、修复 SLPI 冷启动时序确保 **56/56 硬件传感器**每次稳定就绪。
   - **零模块开箱满血 + 内置 BakaSU**：完整运行时与 32 枚模块内嵌于 `boot.img` ramdisk，不装任何 Root/模块即可直接启动，同时原生内置 BakaSU（GKI2 Tracepoint Hook）。
2. **12 分区全独立直刷包 + 4.19 双内核无损切换**：
   - 补齐经二进制与文件级隐私审计的只读 EROFS `vendor.img` + `odm.img`（零个人数据/串号残留），彻底告别“必须先找 OS4 底包”的刷机门槛；
   - 随包提供 **`boot_4.19_fallback.img`**（Build 4 同款 `4.19.325` ThinLTO + AdrenoBoost v2.2 + TCP BBR + BakaSU + SuSFS），随时 10 秒零数据损失切换。
3. **完整继承 Build 4 小米 18 `OS4.0.6.0` 全功能适配**：
   - 小米 18 1080×2400 开机第一屏（`logo.img`）与开机动画、硬件 DC 调光（防闪烁模式）+ 青山护眼 4.0、原生 `48` 缓存进程控流、4 个伴生静态 RRO + 全量 `mi_ext` 特性 + 23 项端侧太乙 AI 模型、原生移除 10+ 项小米/运营商遥测与系统广告。

---

## 五、常见问题排查（FAQ）

1. **刷入 6.18 后怎么切换回 4.19（或以后怎么再刷机）？**
   - 关机长按「音量下 + 电源键」进 Bootloader（米兔 FASTBOOT 界面），使用工具 **`[4]` → `[2]`** 即可 10 秒无损切回 `4.19.325`；若后续重刷完整包，请直接使用本仓库脚本，脚本会自动在 Bootloader 阶段用 4.19 引导进 FastbootD，无需手动处理。
2. **刷机时提示 `Invalid sparse file format at header magic` 是报错吗？**
   - **完全正常！** 本包使用高压缩只读 EROFS 镜像，`fastboot` 会自动按 256MB 分片写入（随后出现 `Sending sparse ... OKAY`），耐心等待完成即可。
3. **Windows 识别不到 Fastboot / FastbootD 掉线？**
   - 请安装最新版 **MiFlash（点击左上角 Driver 安装驱动）** 或手动指定 Google USB Driver，并优先使用主板**后置 USB-A 接口**。
4. **如何开启息屏双击亮屏 / 硬件 DC 调光？**
   - 息屏双击亮屏：「设置 → 息屏与锁屏 → 双击亮屏与息屏」开启即可；
   - 硬件 DC 调光：「设置 → 显示与亮度 → 防闪烁模式」勾选开启即可。
5. **想回退官方澎湃 OS 1 怎么办？**
   - 随时可用小米官方 MiFlash 线刷官方 `alioth` 澎湃 OS 1（`V816.0.6.0.TKHCNXM`）线刷包回退（注意不要勾选“全部删除并 Lock”以免误锁 BL）。

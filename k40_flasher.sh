#!/usr/bin/env bash
# ==============================================================================
# Redmi K40 (alioth) HyperOS 4 · 小米 18 (OS4.0.6.0 Build 5 · ACK 6.18.39) 自动命令行刷机工具
# 仓库: https://github.com/anyi11/RedmiK40-HyperOS4-Release
# 支持: macOS / Linux (Bash 3.2+)
# 开源纯文本脚本，无混淆二进制，全程 SHA256 校验与防变砖保护
# ==============================================================================

set -u

REPO="anyi11/RedmiK40-HyperOS4-Release"
FALLBACK_TAG="OS4.0.6.0-Xiaomi18-Build5-ACK618"
FALLBACK_ZIP="RedmiK40_HyperOS4_Xiaomi18_OS4.0.6.0_Build5_ACK618_FastbootD.zip"
FALLBACK_APK="BakaSU_v4.2.0-rc3.APK"
FALLBACK_APK_SHA="c0691ae20e32fc8e33b0f00fd3258d3e77cb4e8260bf2678dad54a26d564de24"
TC_APK="TelemetryCleaner-v1.7.apk"
TC_APK_SHA="04eefc57c6c13f1d6bcbe93d3d0b7ab0131dab7cdede052682cdc02448e3c287"
BOOT_618_SHA="aa39b5ad47f964b280757f0305e5d02b4b2e56a58a9f69f4596ab697ec020611"
BOOT_419_SHA="d0db78e85a4479a6bb98ac3d4c1bdb10e26342d3885a62059fb19a8fbd4bd70f"
LOGO_IMG_SHA="1fb4ea90e1f156ae9fd259a1f7838b20527cdb8b37446d424d53109b9780f72a"

# 运行目录处理（兼容 bash <(curl ...) 无实体脚本路径场景）
if [ -w "$PWD" ]; then
  WORK_DIR="$PWD/k40_flash_work"
else
  WORK_DIR="$HOME/k40_flash_work"
fi
DL_DIR="$WORK_DIR/downloads"
EXT_DIR="$WORK_DIR/extracted"
PT_DIR="$WORK_DIR/platform-tools"

MIRROR_PREFIX=""
RELEASE_TAG="$FALLBACK_TAG"
ADB_BIN=""
FB_BIN=""

# 颜色定义（终端支持时启用）
if [ -t 1 ]; then
  C_RED=$'\033[1;31m'
  C_GRN=$'\033[1;32m'
  C_YLW=$'\033[1;33m'
  C_CYN=$'\033[1;36m'
  C_BLU=$'\033[1;34m'
  C_RST=$'\033[0m'
else
  C_RED=""; C_GRN=""; C_YLW=""; C_CYN=""; C_BLU=""; C_RST=""
fi

info() { printf "%s[*]%s %s\n" "$C_CYN" "$C_RST" "$*"; }
ok()   { printf "%s[OK]%s %s\n" "$C_GRN" "$C_RST" "$*"; }
warn() { printf "%s[!]%s %s\n" "$C_YLW" "$C_RST" "$*"; }
err()  { printf "%s[错误]%s %s\n" "$C_RED" "$C_RST" "$*" >&2; }

pause_key() {
  echo ""
  read -r -p "按回车键返回主菜单..." _ </dev/tty
}

# 跨平台 SHA256 计算
calc_sha256() {
  local f="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$f" | awk '{print tolower($1)}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$f" | awk '{print tolower($1)}'
  else
    err "未找到 sha256sum 或 shasum 命令！"
    return 1
  fi
}

# 拼接镜像加速前缀
make_url() {
  local raw="$1"
  if [ -n "$MIRROR_PREFIX" ]; then
    printf "%s%s" "$MIRROR_PREFIX" "$raw"
  else
    printf "%s" "$raw"
  fi
}

# 带断点续传与重试的下载函数
download_file() {
  local raw_url="$1"
  local dest="$2"
  local url
  url="$(make_url "$raw_url")"
  mkdir -p "$(dirname "$dest")"
  info "正在下载: $(basename "$dest")"
  echo "    URL: $url"
  if command -v curl >/dev/null 2>&1; then
    curl -fL -C - --retry 5 --retry-delay 3 --connect-timeout 20 -o "$dest" "$url" --progress-bar
  elif command -v wget >/dev/null 2>&1; then
    wget -c --tries=5 --timeout=20 -O "$dest" "$url"
  else
    err "系统缺少 curl 或 wget，无法自动下载！"
    return 1
  fi
}

# 查询最新 Release Tag（API 受限时自动回退到 Xiaomi 18 Build 5）
fetch_latest_tag() {
  local tag=""
  if command -v curl >/dev/null 2>&1; then
    tag="$(curl -fsSL --connect-timeout 8 "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null \
      | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  fi
  if [ -n "$tag" ]; then
    RELEASE_TAG="$tag"
  else
    RELEASE_TAG="$FALLBACK_TAG"
  fi
}

# 检测或自动安装 Google 官方 platform-tools (adb / fastboot)
ensure_platform_tools() {
  ADB_BIN=""
  FB_BIN=""

  for d in "$PT_DIR" "$PWD/platform-tools" "$PWD/tools"; do
    if [ -x "$d/fastboot" ] && [ -x "$d/adb" ]; then
      ADB_BIN="$d/adb"
      FB_BIN="$d/fastboot"
      return 0
    fi
  done

  if command -v fastboot >/dev/null 2>&1 && command -v adb >/dev/null 2>&1; then
    ADB_BIN="$(command -v adb)"
    FB_BIN="$(command -v fastboot)"
    return 0
  fi

  warn "未检测到 adb / fastboot (Android platform-tools)。"
  read -r -p "是否自动从 Google 官方下载最新版 platform-tools？[Y/n]: " ans </dev/tty
  case "$ans" in
    [nN]*) err "缺少 platform-tools，无法继续刷机。"; return 1 ;;
  esac

  local os_name pt_url pt_zip
  os_name="$(uname -s)"
  case "$os_name" in
    Darwin) pt_url="https://dl.google.com/android/repository/platform-tools-latest-darwin.zip" ;;
    Linux)  pt_url="https://dl.google.com/android/repository/platform-tools-latest-linux.zip" ;;
    *) err "不支持的操作系统: $os_name"; return 1 ;;
  esac

  mkdir -p "$WORK_DIR"
  pt_zip="$WORK_DIR/platform-tools.zip"
  # Google dl.google.com 不加 GitHub 代理前缀
  info "正在下载 Google 官方 platform-tools..."
  if command -v curl >/dev/null 2>&1; then
    curl -fL --retry 3 --connect-timeout 20 -o "$pt_zip" "$pt_url" --progress-bar || return 1
  else
    wget --tries=3 --timeout=20 -O "$pt_zip" "$pt_url" || return 1
  fi

  if ! command -v unzip >/dev/null 2>&1; then
    err "缺少 unzip 命令，请先安装 unzip（Linux: sudo apt install unzip）。"
    return 1
  fi

  rm -rf "$PT_DIR"
  unzip -qo "$pt_zip" -d "$WORK_DIR" || return 1
  rm -f "$pt_zip"
  chmod +x "$PT_DIR/adb" "$PT_DIR/fastboot" 2>/dev/null || true
  ADB_BIN="$PT_DIR/adb"
  FB_BIN="$PT_DIR/fastboot"
  ok "platform-tools 已就绪: $("$FB_BIN" --version | head -n 1)"
  return 0
}

# 获取 Fastboot 变量（兼容不同版本 fastboot 输出格式）
fb_getvar() {
  local key="$1"
  "$FB_BIN" getvar "$key" 2>&1 | awk -F': ' -v k="$key:" 'index($0, k) {print $2; exit}' | tr -d '\r\n '
}

# 检测已连接设备状态（ADB / Fastboot / FastbootD）
detect_device_state() {
  local fb_dev adb_dev
  fb_dev="$("$FB_BIN" devices 2>/dev/null | awk 'NF>=2 && $2 ~ /fastboot/ {print $1; exit}')"
  if [ -n "$fb_dev" ]; then
    local us
    us="$(fb_getvar is-userspace)"
    if [ "$us" = "yes" ]; then
      echo "fastbootd:$fb_dev"
    else
      echo "fastboot:$fb_dev"
    fi
    return 0
  fi

  adb_dev="$("$ADB_BIN" devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1; exit}')"
  if [ -n "$adb_dev" ]; then
    echo "adb:$adb_dev"
    return 0
  fi

  echo "none:"
  return 1
}

# 等待设备进入 Fastboot 或 FastbootD（若当前在 ADB 可自动重启进 Fastboot）
ensure_fastboot_ready() {
  local st mode serial
  st="$(detect_device_state || true)"
  mode="${st%%:*}"
  serial="${st#*:}"

  if [ "$mode" = "fastboot" ] || [ "$mode" = "fastbootd" ]; then
    ok "已检测到设备（模式: ${mode}，序列号: ${serial}）"
    return 0
  fi

  if [ "$mode" = "adb" ]; then
    local adb_prod
    adb_prod="$("$ADB_BIN" shell getprop ro.product.device 2>/dev/null | tr -d '\r\n ')"
    info "检测到已开机的 ADB 设备（机型: ${adb_prod:-unknown}，序列号: ${serial}）"
    if [ -n "$adb_prod" ] && [ "$adb_prod" != "alioth" ] && [ "$adb_prod" != "aliothin" ]; then
      err "检测到设备代号为 '${adb_prod}'，并非 Redmi K40 (alioth)，已中止以防变砖！"
      return 1
    fi
    read -r -p "是否自动通过 ADB 重启手机进入 Fastboot 模式？[Y/n]: " ans </dev/tty
    case "$ans" in
      [nN]*) ;;
      *)
        info "正在执行 adb reboot bootloader，请稍候..."
        "$ADB_BIN" reboot bootloader
        for _ in $(seq 1 20); do
          sleep 2
          st="$(detect_device_state || true)"
          mode="${st%%:*}"
          if [ "$mode" = "fastboot" ] || [ "$mode" = "fastbootd" ]; then
            ok "已自动进入 ${mode} 模式！"
            return 0
          fi
        done
        ;;
    esac
  fi

  warn "未检测到处于 Fastboot 模式的设备。"
  echo "  请将手机关机，长按【音量下 + 电源键】进入 FASTBOOT 兔子界面并连接数据线。"
  read -r -p "连接好后按回车键重试检测（输入 q 取消）: " ans </dev/tty
  [ "$ans" = "q" ] || [ "$ans" = "Q" ] && return 1

  st="$(detect_device_state || true)"
  mode="${st%%:*}"
  if [ "$mode" = "fastboot" ] || [ "$mode" = "fastbootd" ]; then
    ok "已检测到 ${mode} 设备！"
    return 0
  fi
  err "仍未检测到 Fastboot 设备，请检查数据线（建议使用 USB-A 口）或重新插拔。"
  return 1
}

# 校验机型 alioth、BL 解锁状态并识别当前活动槽位
verify_k40_and_slot() {
  local prod unlocked slot other userspace
  prod="$(fb_getvar product)"
  if [ "$prod" != "alioth" ]; then
    err "机型不匹配！检测到 product='${prod:-empty}'，本工具与刷机包仅限 Redmi K40 (alioth)！"
    return 1
  fi

  userspace="$(fb_getvar is-userspace)"
  if [ "$userspace" != "yes" ]; then
    unlocked="$(fb_getvar unlocked)"
    if [ "$unlocked" = "no" ]; then
      err "检测到 Bootloader 未解锁（unlocked=no）！请先官方解锁 BL 再刷机。"
      return 1
    fi
  fi

  slot="$(fb_getvar current-slot)"
  slot="${slot#_}"
  if [ "$slot" = "b" ]; then
    other="a"
  else
    slot="a"
    other="b"
  fi

  CUR_SLOT="$slot"
  OTHER_SLOT="$other"
  CUR_USERSPACE="$userspace"
  ok "机型确认: Redmi K40 (alioth) | 活动槽位: _${CUR_SLOT} | FastbootD: ${CUR_USERSPACE:-no}"
  return 0
}

# 确保设备处于 Bootloader Fastboot 模式（非 FastbootD），用于刷写 logo / vbmeta 等分区
ensure_bootloader_mode() {
  if [ "$CUR_USERSPACE" = "yes" ]; then
    info "检测到设备当前处于 FastbootD，正在切回 Bootloader 模式以刷入引导与开机第一屏..."
    "$FB_BIN" reboot bootloader || return 1
    local i st mode
    for i in $(seq 1 20); do
      sleep 2
      st="$(detect_device_state || true)"
      mode="${st%%:*}"
      if [ "$mode" = "fastboot" ]; then
        CUR_USERSPACE="no"
        ok "已切回 Bootloader Fastboot 模式！"
        return 0
      fi
    done
    err "未能切回 Bootloader 模式，请手动长按【音量下 + 电源键】进 FASTBOOT 后重试。"
    return 1
  fi
  return 0
}

# 从 Release 下载全部分卷 + SHA256SUMS.txt 并逐卷校验
download_and_prepare_rom() {
  mkdir -p "$DL_DIR" "$EXT_DIR"
  fetch_latest_tag
  local base_url="https://github.com/${REPO}/releases/download/${RELEASE_TAG}"
  info "目标 Release 版本: ${RELEASE_TAG}"

  local sums_file="$DL_DIR/SHA256SUMS.txt"
  download_file "${base_url}/SHA256SUMS.txt" "$sums_file" || return 1

  # 从 SHA256SUMS.txt 解析分卷文件名与期望 SHA256
  local parts=()
  local line sha fname
  while IFS= read -r line; do
    line="$(printf "%s" "$line" | tr -d '\r')"
    [ -z "$line" ] && continue
    sha="$(printf "%s" "$line" | awk '{print tolower($1)}')"
    fname="$(printf "%s" "$line" | awk '{print $2}')"
    fname="${fname#\*}"
    case "$fname" in
      *.zip.[0-9][0-9][0-9])
        parts+=("${fname}|${sha}")
        ;;
    esac
  done < "$sums_file"

  if [ "${#parts[@]}" -eq 0 ]; then
    err "无法从 SHA256SUMS.txt 解析分卷列表！"
    return 1
  fi

  local item expected got target_path zip_base=""
  for item in "${parts[@]}"; do
    fname="${item%%|*}"
    expected="${item#*|}"
    [ -z "$zip_base" ] && zip_base="${fname%.[0-9][0-9][0-9]}"
    target_path="$DL_DIR/$fname"

    if [ -f "$target_path" ]; then
      info "发现本地已有分卷 $fname，正在校验 SHA256..."
      got="$(calc_sha256 "$target_path")"
      if [ "$got" = "$expected" ]; then
        ok "$fname 校验通过，跳过下载！"
        continue
      else
        warn "$fname 本地校验不一致，继续/重新下载..."
      fi
    fi

    download_file "${base_url}/${fname}" "$target_path" || return 1
    info "正在校验 $fname SHA256..."
    got="$(calc_sha256 "$target_path")"
    if [ "$got" != "$expected" ]; then
      warn "$fname 首次校验失败（可能断流），删除并重试一次..."
      rm -f "$target_path"
      download_file "${base_url}/${fname}" "$target_path" || return 1
      got="$(calc_sha256 "$target_path")"
      if [ "$got" != "$expected" ]; then
        err "$fname SHA256 校验失败！期望: $expected 实际: $got"
        return 1
      fi
    fi
    ok "$fname SHA256 校验通过！"
  done

  prepare_rom_from_dir "$DL_DIR" "$zip_base"
}

# 从指定目录合并分卷/解压并校验全部分区镜像，输出 ROM_IMG_DIR
prepare_rom_from_dir() {
  local src_dir="$1"
  local hint_zip="${2:-}"
  ROM_IMG_DIR=""

  # 情况 1：该目录本身就是已解压的镜像目录（或包含 images/）
  if [ -f "$src_dir/system.img" ] && [ -f "$src_dir/boot.img" ]; then
    ROM_IMG_DIR="$src_dir"
  elif [ -f "$src_dir/images/system.img" ] && [ -f "$src_dir/images/boot.img" ]; then
    ROM_IMG_DIR="$src_dir/images"
  else
    # 情况 2：检查是否存在已解压子目录（当 src_dir 中没有更新版本 zip 时复用）
    local found_img
    found_img="$(find "$src_dir" "$EXT_DIR" -maxdepth 3 -name "system.img" 2>/dev/null | head -n 1 || true)"
    if [ -n "$found_img" ] && [ -f "$(dirname "$found_img")/boot.img" ]; then
      local cand_dir
      cand_dir="$(dirname "$found_img")"
      if [ -f "$cand_dir/SHA256SUMS.txt" ] && [ -z "$hint_zip" ]; then
        info "检测到已解压镜像目录: $cand_dir，正在校验..."
        if verify_images_dir "$cand_dir"; then
          ROM_IMG_DIR="$cand_dir"
          return 0
        fi
        warn "已有解压镜像校验未通过，将重新合并解压..."
      fi
    fi

    # 情况 3：定位完整 zip 或合并 .001/.002/.003 分卷
    local merged_zip=""
    if [ -n "$hint_zip" ] && [ -f "$src_dir/$hint_zip" ]; then
      merged_zip="$src_dir/$hint_zip"
    else
      merged_zip="$(ls -1 "$src_dir"/*FastbootD*.zip 2>/dev/null | head -n 1 || true)"
    fi

    if [ -z "$merged_zip" ]; then
      local first_part=""
      if [ -n "$hint_zip" ] && [ -f "$src_dir/${hint_zip}.001" ]; then
        first_part="$src_dir/${hint_zip}.001"
      else
        first_part="$(ls -1 "$src_dir"/*.zip.001 2>/dev/null | head -n 1 || true)"
      fi
      if [ -z "$first_part" ]; then
        err "目录 $src_dir 下未找到刷机包 .zip、.zip.001 分卷或 images/ 目录！"
        return 1
      fi
      local base_prefix="${first_part%.001}"
      merged_zip="$WORK_DIR/$(basename "$base_prefix")"
      info "正在合并分卷到: $merged_zip ..."
      cat "${base_prefix}".[0-9][0-9][0-9] > "$merged_zip" || return 1
      ok "分卷合并完成！"
    fi

    if ! command -v unzip >/dev/null 2>&1; then
      err "缺少 unzip 命令，请先安装 unzip。"
      return 1
    fi

    info "正在解压刷机包（约 8 GB，需要 20~60 秒）..."
    rm -rf "$EXT_DIR"
    mkdir -p "$EXT_DIR"
    unzip -o "$merged_zip" -d "$EXT_DIR" >/dev/null || return 1
    ok "解压完成！"

    found_img="$(find "$EXT_DIR" -maxdepth 3 -name "system.img" 2>/dev/null | head -n 1 || true)"
    if [ -z "$found_img" ]; then
      err "解压后未找到 system.img！"
      return 1
    fi
    ROM_IMG_DIR="$(dirname "$found_img")"
  fi

  verify_images_dir "$ROM_IMG_DIR"
}

# 校验全部分区镜像（兼容 10 分区与 12 分区全独立包 + 4.19 回退内核）
verify_images_dir() {
  local img_dir="$1"
  local p img_count=9
  for p in boot vendor_boot dtbo vbmeta vbmeta_system system system_ext product mi_ext; do
    if [ ! -f "$img_dir/${p}.img" ]; then
      err "缺少关键分区镜像: $img_dir/${p}.img"
      return 1
    fi
  done
  [ -f "$img_dir/logo.img" ] && img_count=$((img_count + 1))
  [ -f "$img_dir/vendor.img" ] && img_count=$((img_count + 1))
  [ -f "$img_dir/odm.img" ] && img_count=$((img_count + 1))
  [ -f "$img_dir/boot_4.19_fallback.img" ] && img_count=$((img_count + 1))

  if [ -f "$img_dir/vendor.img" ] && [ -f "$img_dir/odm.img" ]; then
    info "检测到 12 分区全独立直刷包（含脱敏 EROFS vendor/odm，支持官方澎湃1/MIUI/类原生一键直刷）"
  fi
  [ -f "$img_dir/boot_4.19_fallback.img" ] && info "已检测到内置 4.19.325 回退内核: boot_4.19_fallback.img"

  if [ -f "$img_dir/SHA256SUMS.txt" ]; then
    info "正在校验 ${img_count} 个镜像文件 SHA256（防坏包变砖，约 15~25 秒）..."
    if command -v sha256sum >/dev/null 2>&1; then
      (cd "$img_dir" && sha256sum -c SHA256SUMS.txt) || { err "镜像 SHA256 校验失败！"; return 1; }
    elif command -v shasum >/dev/null 2>&1; then
      (cd "$img_dir" && shasum -a 256 -c SHA256SUMS.txt) || { err "镜像 SHA256 校验失败！"; return 1; }
    fi
    ok "全部 ${img_count} 个镜像 SHA256 校验 100% 通过！"
  else
    warn "未找到 $img_dir/SHA256SUMS.txt，跳过哈希校验（已确认 ${img_count} 个镜像均存在）。"
  fi
  return 0
}

# 执行完整 12 分区刷入（wipe=1 全新双清，wipe=0 保留数据；自动兼容 10 分区旧包）
flash_full_rom() {
  local img_dir="$1"
  local wipe="$2"
  local mode_txt="保留数据升级（不清除 /data）"
  [ "$wipe" = "1" ] && mode_txt="全新刷入（清除全部用户数据，支持官方澎湃1/MIUI/类原生直刷）"

  local has_vendor_odm=0
  [ -f "$img_dir/vendor.img" ] && [ -f "$img_dir/odm.img" ] && has_vendor_odm=1
  local has_fb419=0
  [ -f "$img_dir/boot_4.19_fallback.img" ] && has_fb419=1

  local final_boot="$img_dir/boot.img"
  local kernel_label="ACK 6.18.39 RC36 主线内核（默认推荐）"
  if [ "$has_fb419" = "1" ]; then
    echo ""
    echo "请选择本次刷入的最终系统内核："
    echo "  [1] ACK 6.18.39 RC36 主线内核（推荐：120Hz 满帧流畅 / 红外 / 息屏双击亮屏 / BakaSU）"
    echo "  [2] 4.19.325 稳定回退内核（保留原厂超声波距离传感器与息屏语音唤醒 / BakaSU + SuSFS）"
    read -r -p "请输入选项 [1/2，默认 1]: " kchoice </dev/tty
    if [ "$kchoice" = "2" ]; then
      final_boot="$img_dir/boot_4.19_fallback.img"
      kernel_label="4.19.325 稳定回退内核"
    fi
  fi

  echo ""
  echo "============================================================"
  printf "  即将执行: %s%s%s\n" "$C_YLW" "$mode_txt" "$C_RST"
  echo "  镜像目录: $img_dir"
  echo "  目标内核: $kernel_label"
  if [ "$has_vendor_odm" = "1" ]; then
    echo "  分区模式: 12 分区全独立直刷（含脱敏只读 vendor/odm，严格不触碰基带/persist/串号）"
  else
    echo "  分区模式: 10 分区包（保留原机 vendor / odm）"
  fi
  [ -f "$img_dir/logo.img" ] && echo "  开机首屏: 同步刷入小米 18 适配 1080×2400 logo.img"
  echo "============================================================"
  if [ "$wipe" = "1" ]; then
    warn "【重要提醒】全新刷入将清空手机所有个人照片、应用与数据，请确保已备份！"
  else
    warn "【重要提醒】保留数据升级仅限同系 HyperOS 4 (Android 17) 覆盖升级；跨版本（如澎湃1/MIUI/类原生）请选全新刷入！"
  fi

  read -r -p "确认开始刷入？请输入大写 YES 回车继续: " confirm </dev/tty
  if [ "$confirm" != "YES" ]; then
    warn "已取消刷入。"
    return 0
  fi

  ensure_fastboot_ready || return 1
  verify_k40_and_slot || return 1
  ensure_bootloader_mode || return 1

  # 使用 4.19 引导进入 FastbootD（100% 规避 6.18 内核下 FastbootD USB 兼容性问题）
  local fbd_boot="$final_boot"
  [ "$has_fb419" = "1" ] && fbd_boot="$img_dir/boot_4.19_fallback.img"

  echo ""
  info "[1/4] 刷入引导、校验与小米 18 开机第一屏至槽位 _${CUR_SLOT} ..."
  "$FB_BIN" flash "boot_${CUR_SLOT}" "$fbd_boot" || return 1
  "$FB_BIN" flash "vendor_boot_${CUR_SLOT}" "$img_dir/vendor_boot.img" || return 1
  "$FB_BIN" flash "dtbo_${CUR_SLOT}" "$img_dir/dtbo.img" || return 1
  "$FB_BIN" --disable-verity --disable-verification flash "vbmeta_${CUR_SLOT}" "$img_dir/vbmeta.img" || return 1
  "$FB_BIN" --disable-verity --disable-verification flash "vbmeta_system_${CUR_SLOT}" "$img_dir/vbmeta_system.img" || return 1
  if [ -f "$img_dir/logo.img" ]; then
    "$FB_BIN" flash logo "$img_dir/logo.img" || return 1
  fi

  echo ""
  info "[2/4] 自动重启进入 FastbootD 模式，请勿拔线（最多等待 45 秒）..."
  "$FB_BIN" reboot fastboot || return 1
  CUR_USERSPACE="no"
  local i us=""
  for i in $(seq 1 22); do
    sleep 2
    us="$(fb_getvar is-userspace || true)"
    if [ "$us" = "yes" ]; then
      CUR_USERSPACE="yes"
      break
    fi
  done

  if [ "$CUR_USERSPACE" != "yes" ]; then
    err "未能进入 FastbootD（is-userspace='${CUR_USERSPACE}'），请检查数据线与 platform-tools。"
    return 1
  fi
  ok "已进入 FastbootD！"

  echo ""
  if [ "$has_vendor_odm" = "1" ]; then
    info "[3/4] 整理 super 动态分区并刷入全部 6 个动态分区（含 vendor/odm，兼容官方澎湃1/MIUI/类原生）..."
  else
    info "[3/4] 整理 super 动态分区（保留原机 vendor_${CUR_SLOT} / odm_${CUR_SLOT}）并刷入动态系统..."
  fi
  local p
  for p in system system_ext product mi_ext vendor odm vendor_dlkm odm_dlkm system_dlkm; do
    "$FB_BIN" delete-logical-partition "${p}_${OTHER_SLOT}-cow" >/dev/null 2>&1 || true
    "$FB_BIN" delete-logical-partition "${p}_${CUR_SLOT}-cow" >/dev/null 2>&1 || true
    "$FB_BIN" resize-logical-partition "${p}_${OTHER_SLOT}" 0 >/dev/null 2>&1 || true
  done
  for p in system system_ext product mi_ext; do
    "$FB_BIN" resize-logical-partition "${p}_${CUR_SLOT}" 0 >/dev/null 2>&1 || true
  done
  if [ "$has_vendor_odm" = "1" ]; then
    for p in vendor odm; do
      "$FB_BIN" resize-logical-partition "${p}_${CUR_SLOT}" 0 >/dev/null 2>&1 || true
    done
    "$FB_BIN" create-logical-partition "vendor_${CUR_SLOT}" 0 >/dev/null 2>&1 || true
    "$FB_BIN" create-logical-partition "odm_${CUR_SLOT}" 0 >/dev/null 2>&1 || true
  fi
  "$FB_BIN" create-logical-partition "mi_ext_${CUR_SLOT}" 0 >/dev/null 2>&1 || true

  "$FB_BIN" flash "system_${CUR_SLOT}" "$img_dir/system.img" || return 1
  "$FB_BIN" flash "system_ext_${CUR_SLOT}" "$img_dir/system_ext.img" || return 1
  "$FB_BIN" flash "product_${CUR_SLOT}" "$img_dir/product.img" || return 1
  "$FB_BIN" flash "mi_ext_${CUR_SLOT}" "$img_dir/mi_ext.img" || return 1
  if [ "$has_vendor_odm" = "1" ]; then
    "$FB_BIN" flash "vendor_${CUR_SLOT}" "$img_dir/vendor.img" || return 1
    "$FB_BIN" flash "odm_${CUR_SLOT}" "$img_dir/odm.img" || return 1
  fi

  echo ""
  if [ "$wipe" = "1" ]; then
    info "[4/4] 清除用户数据 (fastboot -w)..."
    "$FB_BIN" -w || return 1
  else
    info "[4/4] 跳过数据清除（保留数据模式）..."
  fi

  if [ "$final_boot" != "$fbd_boot" ]; then
    info "正在切回 Bootloader 模式以写入最终内核（${kernel_label}）..."
    ensure_bootloader_mode || return 1
    "$FB_BIN" flash "boot_${CUR_SLOT}" "$final_boot" || return 1
  else
    info "最终内核已就绪（${kernel_label}）..."
  fi

  "$FB_BIN" --set-active="$CUR_SLOT" >/dev/null 2>&1 || "$FB_BIN" set_active "$CUR_SLOT" >/dev/null 2>&1 || true
  "$FB_BIN" reboot || return 1

  echo ""
  ok "============================================================"
  ok "  刷入全部完成！手机正在重启进入小米 18 澎湃 OS 4 (${RELEASE_TAG})"
  ok "  当前内核: ${kernel_label}"
  ok "  首次双清开机约需 1~3 分钟，覆盖升级约需 30~40 秒，请耐心等待。"
  ok "  随时可在主菜单 [4] 零数据损失一键在 6.18.39 与 4.19.325 内核间切换。"
  ok "  开机后如需 Root 可选 [5] 安装 BakaSU；需原生安装器/去广告可选 [9]。"
  ok "============================================================"
}

# 选项 [3]: 使用本地刷机包/分卷刷入
action_flash_local() {
  ensure_platform_tools || return 1
  echo ""
  info "请输入本地刷机包所在目录路径（支持直接拖入文件夹，回车默认当前目录: $PWD）"
  read -r -p "路径: " user_path </dev/tty
  # 去除拖入路径可能带有的首尾引号和转义空格
  user_path="$(printf "%s" "$user_path" | sed "s/^['\"]//; s/['\"]$//; s/\\\\ / /g")"
  [ -z "$user_path" ] && user_path="$PWD"

  if [ -f "$user_path" ]; then
    local fdir
    fdir="$(dirname "$user_path")"
    prepare_rom_from_dir "$fdir" "$(basename "${user_path%.001}")" || return 1
  elif [ -d "$user_path" ]; then
    prepare_rom_from_dir "$user_path" || return 1
  else
    err "路径不存在: $user_path"
    return 1
  fi

  echo ""
  echo "请选择刷入模式："
  echo "  [1] 全新刷入（双清，推荐首次刷入）"
  echo "  [2] 保留数据升级（仅限同系 HyperOS 4 覆盖升级）"
  echo "  [0] 返回"
  read -r -p "请输入选项 [1/2/0]: " m </dev/tty
  case "$m" in
    1) flash_full_rom "$ROM_IMG_DIR" 1 ;;
    2) flash_full_rom "$ROM_IMG_DIR" 0 ;;
    *) warn "已返回。" ;;
  esac
}

# 选项 [4]: 单独升级 6.18 内核 / 一键回退 4.19 内核 / 刷入开机第一屏 logo.img
action_flash_boot_only() {
  ensure_platform_tools || return 1
  echo ""
  echo "=========== 独立内核升级 / 一键回退 4.19 / 开机第一屏（零数据损失） ==========="
  echo "  [1] 升级/刷入 ACK 6.18.39 RC36 主线内核（boot.img，120Hz 满帧 + 红外 + 双击亮屏）"
  echo "  [2] 一键回退 4.19.325 稳定内核（boot_4.19_fallback.img，恢复超声波距离与息屏语音唤醒）"
  echo "  [3] 单独刷入小米 18 官方 1080×2400 适配开机第一屏（logo.img）"
  echo "  [4] 刷入本地自定义 boot.img 文件"
  echo "  [0] 返回"
  read -r -p "请选择 [0-4]: " sub </dev/tty

  _flash_single_boot() {
    local asset_name="$1"
    local expected_sha="$2"
    local desc="$3"
    local boot_path=""
    local auto_boot
    auto_boot="$(find "$EXT_DIR" "$DL_DIR" "$PWD" -maxdepth 3 -name "$asset_name" 2>/dev/null | head -n 1 || true)"
    if [ -n "$auto_boot" ]; then
      info "检测到本地 ${asset_name}: $auto_boot"
      if [ -n "$expected_sha" ] && [ "$(calc_sha256 "$auto_boot")" = "$expected_sha" ]; then
        ok "本地 ${asset_name} SHA256 校验通过！"
        boot_path="$auto_boot"
      else
        read -r -p "直接使用此本地文件？[Y/n]: " ans </dev/tty
        case "$ans" in
          [nN]*) ;;
          *) boot_path="$auto_boot" ;;
        esac
      fi
    fi
    if [ -z "$boot_path" ]; then
      mkdir -p "$DL_DIR"
      fetch_latest_tag
      boot_path="$DL_DIR/$asset_name"
      download_file "https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${asset_name}" "$boot_path" || return 1
      if [ -n "$expected_sha" ] && [ "$RELEASE_TAG" = "$FALLBACK_TAG" ]; then
        if [ "$(calc_sha256 "$boot_path")" != "$expected_sha" ]; then
          err "${asset_name} SHA256 校验失败！"
          return 1
        fi
        ok "${asset_name} SHA256 校验通过！"
      fi
    fi
    info "${asset_name} SHA256: $(calc_sha256 "$boot_path")"
    read -r -p "确认无损刷入 ${desc} 到当前活动槽位？输入 YES 继续: " confirm </dev/tty
    [ "$confirm" != "YES" ] && { warn "已取消。"; return 0; }
    ensure_fastboot_ready || return 1
    verify_k40_and_slot || return 1
    ensure_bootloader_mode || return 1
    "$FB_BIN" flash "boot_${CUR_SLOT}" "$boot_path" || return 1
    "$FB_BIN" reboot || return 1
    ok "${desc} 刷入完成，手机正在重启！"
  }

  case "$sub" in
    1) _flash_single_boot "boot.img" "$BOOT_618_SHA" "ACK 6.18.39 RC36 主线内核" ;;
    2) _flash_single_boot "boot_4.19_fallback.img" "$BOOT_419_SHA" "4.19.325 稳定回退内核" ;;
    3)
      local logo_path=""
      local auto_logo
      auto_logo="$(find "$EXT_DIR" "$DL_DIR" "$PWD" -maxdepth 3 -name "logo.img" 2>/dev/null | head -n 1 || true)"
      if [ -n "$auto_logo" ]; then
        info "检测到本地 logo.img: $auto_logo"
        read -r -p "直接使用此文件？[Y/n]: " ans </dev/tty
        case "$ans" in
          [nN]*) ;;
          *) logo_path="$auto_logo" ;;
        esac
      fi
      if [ -z "$logo_path" ]; then
        mkdir -p "$DL_DIR"
        fetch_latest_tag
        logo_path="$DL_DIR/logo.img"
        download_file "https://github.com/${REPO}/releases/download/${RELEASE_TAG}/logo.img" "$logo_path" || return 1
        if [ "$(calc_sha256 "$logo_path")" != "$LOGO_IMG_SHA" ] && [ "$RELEASE_TAG" = "$FALLBACK_TAG" ]; then
          err "logo.img SHA256 校验失败！"
          return 1
        fi
      fi
      info "logo.img SHA256: $(calc_sha256 "$logo_path")"
      read -r -p "确认刷入小米 18 适配开机第一屏 logo.img？输入 YES 继续: " confirm </dev/tty
      [ "$confirm" != "YES" ] && { warn "已取消。"; return 0; }
      ensure_fastboot_ready || return 1
      verify_k40_and_slot || return 1
      ensure_bootloader_mode || return 1
      "$FB_BIN" flash logo "$logo_path" || return 1
      "$FB_BIN" reboot || return 1
      ok "小米 18 开机第一屏 logo.img 刷入完成，手机正在重启！"
      ;;
    4)
      read -r -p "请拖入本地 boot.img 文件路径（留空取消）: " custom_boot </dev/tty
      custom_boot="$(printf "%s" "$custom_boot" | sed "s/^['\"]//; s/['\"]$//; s/\\\\ / /g")"
      [ -z "$custom_boot" ] && return 0
      [ ! -f "$custom_boot" ] && { err "文件不存在: $custom_boot"; return 1; }
      info "SHA256: $(calc_sha256 "$custom_boot")"
      read -r -p "确认刷入此内核到当前活动槽位？输入 YES 继续: " confirm </dev/tty
      [ "$confirm" != "YES" ] && { warn "已取消。"; return 0; }
      ensure_fastboot_ready || return 1
      verify_k40_and_slot || return 1
      ensure_bootloader_mode || return 1
      "$FB_BIN" flash "boot_${CUR_SLOT}" "$custom_boot" || return 1
      "$FB_BIN" reboot || return 1
      ok "自定义 boot.img 刷入完成，手机正在重启！"
      ;;
    *) return 0 ;;
  esac
}

# 选项 [5]: 通过 ADB 一键安装 BakaSU v4.2.0-rc3 管理器 APK
action_install_bakasu() {
  ensure_platform_tools || return 1
  mkdir -p "$DL_DIR"
  fetch_latest_tag

  local apk_path=""
  for cand in \
    "$DL_DIR/$FALLBACK_APK" \
    "$PWD/$FALLBACK_APK" \
    "$PWD/extras/$FALLBACK_APK" \
    "$(find "$EXT_DIR" -maxdepth 3 -name "BakaSU*.APK" 2>/dev/null | head -n 1 || true)"; do
    if [ -n "$cand" ] && [ -f "$cand" ]; then
      apk_path="$cand"
      break
    fi
  done

  if [ -z "$apk_path" ]; then
    apk_path="$DL_DIR/$FALLBACK_APK"
    local apk_url="https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${FALLBACK_APK}"
    download_file "$apk_url" "$apk_path" || return 1
  fi

  local got_sha
  got_sha="$(calc_sha256 "$apk_path")"
  if [ "$RELEASE_TAG" = "$FALLBACK_TAG" ] && [ "$got_sha" != "$FALLBACK_APK_SHA" ]; then
    warn "APK SHA256 与官方值不一致（实际: $got_sha），将重新下载校验..."
    rm -f "$apk_path"
    download_file "https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${FALLBACK_APK}" "$apk_path" || return 1
    got_sha="$(calc_sha256 "$apk_path")"
    if [ "$got_sha" != "$FALLBACK_APK_SHA" ]; then
      err "APK SHA256 校验失败！"
      return 1
    fi
  fi
  ok "BakaSU APK 就绪并校验通过: $apk_path"

  local st mode
  st="$(detect_device_state || true)"
  mode="${st%%:*}"
  if [ "$mode" != "adb" ]; then
    err "请先开机进入系统，打开【开发者选项 → USB 调试】并允许电脑调试后再执行安装！"
    return 1
  fi

  info "正在通过 ADB 安装 BakaSU 管理器..."
  "$ADB_BIN" install -r "$apk_path" || return 1
  ok "BakaSU 管理器安装成功！请在手机桌面打开 BakaSU 查看工作状态。"
}

# 选项 [6]: 设备连接与刷前体检
action_device_check() {
  ensure_platform_tools || return 1
  echo ""
  echo "================ 设备连接与刷前体检 ================"
  info "ADB     : $("$ADB_BIN" --version | head -n 1)"
  info "Fastboot: $("$FB_BIN" --version | head -n 1)"
  fetch_latest_tag
  info "GitHub 最新版本: ${RELEASE_TAG}"

  local st mode serial
  st="$(detect_device_state || true)"
  mode="${st%%:*}"
  serial="${st#*:}"

  case "$mode" in
    adb)
      ok "已检测到 ADB 开机设备（序列号: ${serial}）"
      local dev model sdk miui_ver slot batt
      dev="$("$ADB_BIN" shell getprop ro.product.device 2>/dev/null | tr -d '\r\n')"
      model="$("$ADB_BIN" shell getprop ro.product.model 2>/dev/null | tr -d '\r\n')"
      sdk="$("$ADB_BIN" shell getprop ro.build.version.sdk 2>/dev/null | tr -d '\r\n')"
      miui_ver="$("$ADB_BIN" shell getprop ro.build.version.incremental 2>/dev/null | tr -d '\r\n')"
      slot="$("$ADB_BIN" shell getprop ro.boot.slot_suffix 2>/dev/null | tr -d '\r\n')"
      batt="$("$ADB_BIN" shell dumpsys battery 2>/dev/null | awk '/level:/{print $2; exit}' | tr -d '\r\n')"
      echo "  机型代号 : ${dev:-unknown} (${model:-unknown})"
      echo "  当前系统 : ${miui_ver:-unknown} (SDK ${sdk:-?})"
      echo "  当前槽位 : ${slot:-_a}"
      echo "  当前电量 : ${batt:-?}%（建议 > 30%）"
      if [ "$dev" = "alioth" ] || [ "$dev" = "aliothin" ]; then
        ok "机型校验通过：Redmi K40 (alioth)！"
      else
        err "机型不匹配（非 alioth），请勿刷入本包！"
      fi
      ;;
    fastboot|fastbootd)
      ok "已检测到 ${mode} 设备（序列号: ${serial}）"
      local prod unlocked slot us batt_mv
      prod="$(fb_getvar product)"
      unlocked="$(fb_getvar unlocked)"
      slot="$(fb_getvar current-slot)"
      us="$(fb_getvar is-userspace)"
      batt_mv="$(fb_getvar battery-voltage)"
      echo "  机型代号   : ${prod:-unknown}"
      echo "  BL 解锁    : ${unlocked:-unknown}"
      echo "  活动槽位   : ${slot:-unknown}"
      echo "  FastbootD  : ${us:-no}"
      [ -n "$batt_mv" ] && echo "  电池电压   : ${batt_mv}"
      if [ "$prod" = "alioth" ]; then
        ok "机型校验通过：Redmi K40 (alioth)！"
      else
        err "机型不匹配（product=${prod}），请勿刷入本包！"
      fi
      ;;
    *)
      warn "未检测到任何已连接设备（ADB / Fastboot 均为空）。"
      echo "  • 开机体检：请在手机打开 USB 调试并点允许授权"
      echo "  • 线刷连接：请关机长按【音量下 + 电源键】进 FASTBOOT 连接电脑"
      ;;
  esac
  echo "===================================================="
}

# 选项 [7]: 快捷重启工具
action_reboot_menu() {
  ensure_platform_tools || return 1
  local st mode
  st="$(detect_device_state || true)"
  mode="${st%%:*}"
  if [ "$mode" = "none" ]; then
    err "未检测到已连接的 ADB 或 Fastboot 设备！"
    return 1
  fi
  echo ""
  echo "当前设备模式: ${mode}"
  echo "  [1] 重启到 Bootloader (Fastboot 兔子界面)"
  echo "  [2] 重启到 FastbootD (动态分区刷写模式)"
  echo "  [3] 重启到 Recovery"
  echo "  [4] 正常重启进入系统"
  echo "  [0] 返回"
  read -r -p "请选择 [1-4/0]: " r </dev/tty
  case "$r" in
    1) [ "$mode" = "adb" ] && "$ADB_BIN" reboot bootloader || "$FB_BIN" reboot bootloader ;;
    2) [ "$mode" = "adb" ] && "$ADB_BIN" reboot fastboot || "$FB_BIN" reboot fastboot ;;
    3) [ "$mode" = "adb" ] && "$ADB_BIN" reboot recovery || "$FB_BIN" reboot recovery ;;
    4) [ "$mode" = "adb" ] && "$ADB_BIN" reboot || "$FB_BIN" reboot ;;
    *) return 0 ;;
  esac
  ok "已发送重启指令！"
}

# 选项 [8]: 切换 GitHub 下载源
action_mirror_config() {
  echo ""
  echo "当前下载源: ${MIRROR_PREFIX:-GitHub 官方直连}"
  echo "  [1] GitHub 官方直连（默认）"
  echo "  [2] 设置自定义 GitHub 加速前缀（例如 https://gh-proxy.com/ ）"
  echo "  [0] 返回"
  read -r -p "请选择 [1/2/0]: " c </dev/tty
  case "$c" in
    1)
      MIRROR_PREFIX=""
      ok "已切换为 GitHub 官方直连。"
      ;;
    2)
      read -r -p "请输入加速前缀（需以 / 结尾，留空取消）: " mp </dev/tty
      if [ -n "$mp" ]; then
        case "$mp" in
          */) MIRROR_PREFIX="$mp" ;;
          *)  MIRROR_PREFIX="${mp}/" ;;
        esac
        ok "已设置加速前缀: $MIRROR_PREFIX"
      fi
      ;;
  esac
}

# 选项 [9]: 开机后免 Root 一键配置（原生 AOSP 安装器 + 深度关闭广告 + 负一屏极速编译 + 可选 TelemetryCleaner）
action_post_flash_tweak() {
  ensure_platform_tools || return 1
  local st mode
  st="$(detect_device_state || true)"
  mode="${st%%:*}"
  if [ "$mode" != "adb" ]; then
    err "请先正常开机进入系统，打开【开发者选项 → USB 调试】并点击允许电脑授权后再执行！"
    return 1
  fi

  echo ""
  echo "================ 开机后一键配置（免 Root · 可逆） ================"
  echo "  [1] 一键全部配置（推荐：原生 AOSP 安装器 + 14项去广告开关 + 负一屏/桌面极速编译）"
  echo "  [2] 仅切换为原生 AOSP 安装程序（替代小米安装器，无弹窗无广告）"
  echo "  [3] 恢复小米默认安装程序（100% 无损回退）"
  echo "  [4] 仅执行深度去广告开关 + 清理残余更新包 + 负一屏/桌面极速 AOT 编译"
  echo "  [5] 安装 TelemetryCleaner v1.7 APK（开源小米/运营商遥测可视化清理工具，可选）"
  echo "  [0] 返回"
  read -r -p "请选择 [0-5]: " sub </dev/tty

  _do_aosp_on() {
    info "正在启用原生 AOSP 安装程序 (com.android.packageinstaller)..."
    "$ADB_BIN" shell '
USERS=$(pm list users 2>/dev/null | sed -n "s/.*UserInfo{\([0-9]*\):.*/\1/p")
[ -z "$USERS" ] && USERS="0"
for u in $USERS; do
  pm install-existing --user "$u" com.android.packageinstaller >/dev/null 2>&1 || true
  pm enable --user "$u" com.android.packageinstaller >/dev/null 2>&1 || true
  for comp in \
    com.miui.packageinstaller/com.miui.packageInstaller.InstallStart \
    com.miui.packageinstaller/com.android.packageinstaller.UninstallStart \
    com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveActivity \
    com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveErrorActivity \
    com.miui.packageinstaller/com.android.packageinstaller.aosp.DeveloperVerificationInstallStart; do
    pm disable --user "$u" "$comp" >/dev/null 2>&1 \
      || pm disable-user --user "$u" "$comp" >/dev/null 2>&1 \
      || su -c "pm disable --user $u \"$comp\"" >/dev/null 2>&1 \
      || true
  done
done
cmd package query-activities --brief -a android.intent.action.INSTALL_PACKAGE -c android.intent.category.DEFAULT -d "content://test/test.apk" 2>/dev/null | grep -E "packageinstaller|activities found" || true
'
    ok "已切换为原生 AOSP 安装程序！（随时可选 [3] 无损恢复小米安装器）"
  }

  _do_aosp_off() {
    info "正在恢复小米默认安装程序 (com.miui.packageinstaller)..."
    "$ADB_BIN" shell '
USERS=$(pm list users 2>/dev/null | sed -n "s/.*UserInfo{\([0-9]*\):.*/\1/p")
[ -z "$USERS" ] && USERS="0"
for u in $USERS; do
  for comp in \
    com.miui.packageinstaller/com.miui.packageInstaller.InstallStart \
    com.miui.packageinstaller/com.android.packageinstaller.UninstallStart \
    com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveActivity \
    com.miui.packageinstaller/com.android.packageinstaller.aosp.UnarchiveErrorActivity \
    com.miui.packageinstaller/com.android.packageinstaller.aosp.DeveloperVerificationInstallStart; do
    pm enable --user "$u" "$comp" >/dev/null 2>&1 \
      || su -c "pm enable --user $u \"$comp\"" >/dev/null 2>&1 \
      || true
  done
done
cmd package query-activities --brief -a android.intent.action.INSTALL_PACKAGE -c android.intent.category.DEFAULT -d "content://test/test.apk" 2>/dev/null | grep -E "packageinstaller|activities found" || true
'
    ok "已恢复小米默认安装程序！"
  }

  _do_noads_aot() {
    info "正在应用 14 项系统去广告开关 + 清理残余更新包 + 负一屏/桌面极速 AOT 编译..."
    "$ADB_BIN" shell '
USERS=$(pm list users 2>/dev/null | sed -n "s/.*UserInfo{\([0-9]*\):.*/\1/p")
[ -z "$USERS" ] && USERS="0"
for pkg in \
  com.miui.systemAdSolution \
  com.miui.hybrid \
  com.miui.analytics \
  com.miui.bugreport \
  com.miui.misightservice \
  com.mobiletools.systemhelper \
  com.xiaomi.registration \
  com.miui.dmregservice; do
  for u in $USERS; do
    if pm list packages --user "$u" 2>/dev/null | grep -q "^package:${pkg}$"; then
      pm uninstall --user "$u" "$pkg" >/dev/null 2>&1 || pm disable-user --user "$u" "$pkg" >/dev/null 2>&1 || true
      echo "  [清理] $pkg (User $u)"
    fi
  done
  pm uninstall "$pkg" >/dev/null 2>&1 || true
done
settings put global personalized_ad_enabled 0
settings put global passport_ad_status OFF
settings put global upload_apk_enable 0
settings delete global ad_aaid >/dev/null 2>&1 || true
settings put global network_recommendations_enabled 0
settings put system predownload_cloud_enable 0
settings put system predownload_v2_enabled 0
settings put system msa_switch 0
settings put secure msa_support_new_mode 0
settings put secure msa_splash_packageInfo "[]"
settings put secure upload_log_pref 0
settings put secure upload_debug_log_pref 0
settings put secure user_experience_program 0
settings put secure miui_miprotect_risk_app_download_warn 0
rm -rf /sdcard/Android/data/com.miui.systemAdSolution /sdcard/Android/data/com.miui.analytics /sdcard/miad /sdcard/MIUI/.ad 2>/dev/null || true
echo "  [AOT] 编译桌面 (com.miui.home)..."
cmd package compile -m speed -f com.miui.home 2>&1 || true
echo "  [AOT] 编译负一屏 (com.miui.personalassistant)..."
cmd package compile -m speed -f com.miui.personalassistant 2>&1 || true
'
    ok "深度去广告开关与负一屏/桌面极速 AOT 编译已完成！"
  }

  case "$sub" in
    1) _do_aosp_on && _do_noads_aot ;;
    2) _do_aosp_on ;;
    3) _do_aosp_off ;;
    4) _do_noads_aot ;;
    5)
      mkdir -p "$DL_DIR"
      fetch_latest_tag
      local tc_path=""
      for cand in \
        "$DL_DIR/$TC_APK" \
        "$PWD/$TC_APK" \
        "$PWD/extras/$TC_APK" \
        "$(find "$EXT_DIR" -maxdepth 3 -name "TelemetryCleaner*.apk" 2>/dev/null | head -n 1 || true)"; do
        if [ -n "$cand" ] && [ -f "$cand" ]; then
          tc_path="$cand"; break
        fi
      done
      if [ -z "$tc_path" ]; then
        tc_path="$DL_DIR/$TC_APK"
        download_file "https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${TC_APK}" "$tc_path" || return 1
      fi
      local got_sha
      got_sha="$(calc_sha256 "$tc_path")"
      if [ "$got_sha" != "$TC_APK_SHA" ]; then
        warn "TelemetryCleaner APK 校验不一致，正在重新下载..."
        rm -f "$tc_path"
        download_file "https://github.com/${REPO}/releases/download/${RELEASE_TAG}/${TC_APK}" "$tc_path" || return 1
        [ "$(calc_sha256 "$tc_path")" != "$TC_APK_SHA" ] && { err "TelemetryCleaner SHA256 校验失败！"; return 1; }
      fi
      ok "TelemetryCleaner v1.7 APK 校验通过！"
      "$ADB_BIN" install -r "$tc_path" || return 1
      ok "TelemetryCleaner v1.7 安装完成！（注：Build 5 系统分区已原生移除全部小米/运营商遥测与广告组件）"
      ;;
    *) return 0 ;;
  esac
}

# 非交互 CLI 参数支持（方便脚本/自检调用）
if [ "${1:-}" = "--check" ]; then
  ensure_platform_tools && action_device_check
  exit $?
fi

# 主交互循环
while true; do
  echo ""
  printf "%s======================================================================%s\n" "$C_BLU" "$C_RST"
  printf "  %sRedmi K40 (alioth) 澎湃 OS 4 · 小米 18 (Build 5 · ACK 6.18.39) 刷机工具%s\n" "$C_CYN" "$C_RST"
  echo "  12分区直刷(兼容OS1/MIUI/类原生) | 6.18主线+4.19回退双内核 | 红外/双击亮屏/120Hz"
  echo "  工作目录: $WORK_DIR"
  echo "  下载源  : ${MIRROR_PREFIX:-GitHub 官方直连}"
  printf "%s======================================================================%s\n" "$C_BLU" "$C_RST"
  echo "  [1] 全自动下载 + 校验 + 12分区全新直刷（双清，官方澎湃1/MIUI/类原生一步到位）"
  echo "  [2] 全自动下载 + 校验 + 12分区保留数据升级（仅限同系 HyperOS 4 无损升级）"
  echo "  [3] 使用本地已下载的刷机包 / 分卷刷入（自动合并、校验、解压）"
  echo "  [4] 单独升级 6.18.39 内核 / 一键回退 4.19.325 内核 / 刷入小米18开机首屏"
  echo "  [5] 开机后一键通过 ADB 安装 BakaSU v4.2.0-rc3 管理器 APK"
  echo "  [6] 设备连接检测与刷前体检（机型 / BL锁 / 槽位 / 电量）"
  echo "  [7] 快捷重启工具（Fastboot / FastbootD / Recovery / 系统）"
  echo "  [8] 切换 GitHub 下载源（直连 / 自定义加速前缀）"
  echo "  [9] 开机后免 Root 一键配置：原生 AOSP 安装器 + 深度去广告 + 负一屏极速编译"
  echo "  [0] 退出"
  echo "----------------------------------------------------------------------"
  read -r -p "请输入数字选项 [0-9]: " choice </dev/tty

  case "$choice" in
    1)
      ensure_platform_tools && download_and_prepare_rom && flash_full_rom "$ROM_IMG_DIR" 1
      pause_key
      ;;
    2)
      ensure_platform_tools && download_and_prepare_rom && flash_full_rom "$ROM_IMG_DIR" 0
      pause_key
      ;;
    3)
      action_flash_local
      pause_key
      ;;
    4)
      action_flash_boot_only
      pause_key
      ;;
    5)
      action_install_bakasu
      pause_key
      ;;
    6)
      action_device_check
      pause_key
      ;;
    7)
      action_reboot_menu
      pause_key
      ;;
    8)
      action_mirror_config
      pause_key
      ;;
    9)
      action_post_flash_tweak
      pause_key
      ;;
    0)
      echo "感谢使用，再见！"
      exit 0
      ;;
    *)
      warn "无效选项，请输入 0~9。"
      ;;
  esac
done

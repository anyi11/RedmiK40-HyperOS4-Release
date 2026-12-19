@echo off
chcp 65001 >nul
setlocal
title Redmi K40 (alioth) HyperOS 4 自动命令行刷机工具
cd /d "%~dp0"

set "PS_SCRIPT=%~dp0k40_flasher.ps1"
if not exist "%PS_SCRIPT%" (
    echo [*] 未在当前目录找到 k40_flasher.ps1，正在从 GitHub 自动获取最新版...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/anyi11/RedmiK40-HyperOS4-Release/main/k40_flasher.ps1' -OutFile '%PS_SCRIPT%'"
    if errorlevel 1 (
        echo [错误] 下载 k40_flasher.ps1 失败！请检查网络，或直接将仓库内的 k40_flasher.ps1 放到本目录。
        pause
        exit /b 1
    )
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%"
if errorlevel 1 (
    echo.
    echo [!] 刷机工具异常退出，请查看上方提示。
    pause
)
endlocal

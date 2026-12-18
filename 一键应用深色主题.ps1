<#
    AntiDupl 深色主题 · 一键应用脚本

    用途：把本包中的深色主题文件复制到你自己的 AntiDupl 源码仓库里。
         适合你已经克隆了仓库、并且做过本地改动，不想整包替换的情况。

    用法：
        powershell -ExecutionPolicy Bypass -File ".\一键应用深色主题.ps1" -RepoRoot "D:\code\AntiDupl"

    说明：
        1. 每个被覆盖的文件都会先备份为 "<原文件名>.bak-深色主题"。
        2. 若目标仓库里没有 Themes 目录会自动创建。
        3. MainWindow.xaml 不在此脚本覆盖范围内（只改了一行窗口尺寸，
           覆盖整份文件会丢失你对它的其它改动），需要时按提示手动改那一行。
#>

param(
    [Parameter(Mandatory = $true)]
    [string]$RepoRoot
)

$ErrorActionPreference = "Stop"

$srcRoot = Join-Path $PSScriptRoot "src\AntiDupl.NET.WPF"
$dstRoot = Join-Path $RepoRoot "src\AntiDupl.NET.WPF"

if (-not (Test-Path $dstRoot)) {
    Write-Host "找不到目标工程目录：$dstRoot" -ForegroundColor Red
    Write-Host "请确认 -RepoRoot 指向的是 AntiDupl 仓库根目录（含 src 文件夹的那一层）。" -ForegroundColor Red
    exit 1
}

$files = @(
    "Themes\AntiDuplDark.xaml",
    "App.xaml",
    "Control\CgsImageViewer.xaml",
    "Control\SearchControlTheme.xaml",
    "Control\themes\RenameTextBox.xaml",
    "Model\ConfigurationModel.cs",
    "Convertor\DeleteBackgroundValueConverter.cs",
    "Convertor\DifferenceValueConverter.cs"
)

Write-Host ""
Write-Host "开始应用深色主题 -> $dstRoot" -ForegroundColor Cyan
Write-Host ""

foreach ($f in $files) {
    $s = Join-Path $srcRoot $f
    $d = Join-Path $dstRoot $f
    $dir = Split-Path $d -Parent

    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    if (Test-Path $d) {
        Copy-Item $d "$d.bak-深色主题" -Force
    }

    Copy-Item $s $d -Force
    Write-Host ("  已应用  " + $f) -ForegroundColor Green
}

Write-Host ""
Write-Host "全部覆盖完成。" -ForegroundColor Green
Write-Host ""
Write-Host "还需要手动改一处（可选，但强烈建议）：" -ForegroundColor Yellow
Write-Host '  文件：src\AntiDupl.NET.WPF\View\MainWindow.xaml' -ForegroundColor Yellow
Write-Host '  把这行： Height="350" Width="625"' -ForegroundColor Yellow
Write-Host '  改成：   Height="820" Width="1280" MinHeight="620" MinWidth="1000" WindowStartupLocation="CenterScreen"' -ForegroundColor Yellow
Write-Host ""
Write-Host "回退：把所有 *.bak-深色主题 文件改名回原文件名即可。" -ForegroundColor Cyan
Write-Host ""

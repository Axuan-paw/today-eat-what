param([string]$PackageDir = $PSScriptRoot)

$ErrorActionPreference = 'Stop'
if (-not $PackageDir) { $PackageDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
$PackageDir = (Resolve-Path -LiteralPath $PackageDir).Path
$desktop = [Environment]::GetFolderPath('Desktop')
$lnkPath = Join-Path $desktop '今天吃什么.lnk'

$shell = New-Object -ComObject WScript.Shell
$sc = $shell.CreateShortcut($lnkPath)
$sc.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
$sc.Arguments = '"' + (Join-Path $PackageDir 'start.vbs') + '"'
$sc.WorkingDirectory = $PackageDir
$icon = Join-Path $PackageDir '今天吃什么-饭碗.ico'
if (Test-Path -LiteralPath $icon) { $sc.IconLocation = $icon }
$sc.Description = '今天吃什么 · AI 美食推荐助手'
$sc.Save()
Write-Output "Shortcut created: $lnkPath"

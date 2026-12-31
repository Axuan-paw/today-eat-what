param()

$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = '今天吃什么 · 首次配置'
$form.Size = New-Object System.Drawing.Size(500, 390)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.TopMost = $true
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)

$tip = New-Object System.Windows.Forms.Label
$tip.Text = "填写本机 MySQL 连接信息（只会保存在当前用户目录，不会写进启动包）。`n数据库需已按 README 初始化；完成后双击图标即可启动。"
$tip.Location = New-Object System.Drawing.Point(24, 16)
$tip.Size = New-Object System.Drawing.Size(440, 44)
$form.Controls.Add($tip)

function Add-Field {
  param([string]$Label, [string]$Value, [int]$Y, [bool]$Password = $false)
  $lbl = New-Object System.Windows.Forms.Label
  $lbl.Text = $Label
  $lbl.Location = New-Object System.Drawing.Point(24, $Y)
  $lbl.Size = New-Object System.Drawing.Size(110, 24)
  $form.Controls.Add($lbl)
  $tb = New-Object System.Windows.Forms.TextBox
  $tb.Text = $Value
  $tb.Location = New-Object System.Drawing.Point(140, ($Y - 2))
  $tb.Size = New-Object System.Drawing.Size(320, 26)
  if ($Password) { $tb.PasswordChar = [char]'*' }
  $form.Controls.Add($tb)
  return $tb
}

$tbHost = Add-Field '数据库地址' '127.0.0.1' 74
$tbPort = Add-Field '端口' '3306' 112
$tbUser = Add-Field '用户名' 'root' 150
$tbPass = Add-Field '密码' '' 188 $true
$tbName = Add-Field '数据库名' 'today_eat_what' 226

$btnSave = New-Object System.Windows.Forms.Button
$btnSave.Text = '保存并继续'
$btnSave.Location = New-Object System.Drawing.Point(250, 292)
$btnSave.Size = New-Object System.Drawing.Size(100, 32)
$btnSave.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($btnSave)
$form.AcceptButton = $btnSave

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Text = '取消'
$btnCancel.Location = New-Object System.Drawing.Point(360, 292)
$btnCancel.Size = New-Object System.Drawing.Size(100, 32)
$btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($btnCancel)
$form.CancelButton = $btnCancel

$form.Add_Shown({ $tbHost.Focus() })

if ($form.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
  exit 1
}

$hostValue = $tbHost.Text.Trim()
$portValue = $tbPort.Text.Trim()
$userValue = $tbUser.Text.Trim()
$passValue = $tbPass.Text
$nameValue = $tbName.Text.Trim()

if (-not $hostValue -or -not $userValue -or -not $nameValue) {
  [System.Windows.Forms.MessageBox]::Show('数据库地址、用户名、数据库名不能为空。', '今天吃什么', 'OK', 'Warning') | Out-Null
  exit 1
}
$portNumber = 0
if (-not [int]::TryParse($portValue, [ref]$portNumber) -or $portNumber -lt 1 -or $portNumber -gt 65535) {
  [System.Windows.Forms.MessageBox]::Show('端口必须是 1~65535 的数字（通常是 3306）。', '今天吃什么', 'OK', 'Warning') | Out-Null
  exit 1
}

$configDir = Join-Path $PSScriptRoot 'data'
New-Item -ItemType Directory -Force -Path $configDir | Out-Null
$configPath = Join-Path $configDir 'config.env'

$lines = @(
  '# 今天吃什么 · 本机私有配置（请勿分享或提交）',
  "DB_HOST=$hostValue",
  "DB_PORT=$portNumber",
  "DB_USER=$userValue",
  "DB_PASSWORD=$passValue",
  "DB_NAME=$nameValue"
)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($configPath, $lines, $utf8NoBom)

[System.Windows.Forms.MessageBox]::Show("配置已保存到：`n$configPath`n`n接下来会自动启动并打开页面；以后双击桌面「今天吃什么」图标即可。", '今天吃什么', 'OK', 'Information') | Out-Null
exit 0

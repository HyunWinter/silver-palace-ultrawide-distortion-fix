# Builds one patch per language into the dist folder.
# Save as UTF8 with BOM, or the messages will break.
$ErrorActionPreference = 'Stop'

# Messages for each language. Do not use quotes inside them.
$messages = @{
    ko = @{
        already  = '이미 적용되어 있습니다. 제거할까요? (Y/N)'
        kept     = '그대로 두었습니다.'
        removed  = '제거했습니다.'
        applied  = '적용했습니다. 게임을 실행하세요.'
        select   = '게임을 찾지 못했습니다. 게임 폴더를 선택하세요.'
        notfound = '게임을 찾지 못했습니다.'
        running  = '게임을 종료한 뒤 다시 실행하세요.'
        failed   = '실패'
    }
    en = @{
        already  = 'Already applied. Remove it? (Y/N)'
        kept     = 'Left as is.'
        removed  = 'Removed.'
        applied  = 'Applied. Start the game.'
        select   = 'Game not found. Select the game folder.'
        notfound = 'Game not found.'
        running  = 'Close the game and run this again.'
        failed   = 'Failed'
    }
    ja = @{
        already  = 'すでに適用されています。削除しますか？ (Y/N)'
        kept     = '変更しませんでした。'
        removed  = '削除しました。'
        applied  = '適用しました。ゲームを起動してください。'
        select   = 'ゲームが見つかりません。ゲームのフォルダーを選択してください。'
        notfound = 'ゲームが見つかりません。'
        running  = 'ゲームを終了してから、もう一度実行してください。'
        failed   = '失敗'
    }
    zh = @{
        already  = '已应用。要移除吗？ (Y/N)'
        kept     = '未做更改。'
        removed  = '已移除。'
        applied  = '已应用。请启动游戏。'
        select   = '未找到游戏。请选择游戏文件夹。'
        notfound = '未找到游戏。'
        running  = '请关闭游戏后重新运行。'
        failed   = '失败'
    }
}

# The patch. Each <<name>> becomes a message.
# Above #PS is batch, below is PowerShell.
$template = @'
@echo off
rem Needed to show Korean, Japanese and Chinese.
chcp 65001 >nul
rem This file, and the folder dropped onto it.
set "SELF=%~f0"
set "TARGET=%~1"
powershell -NoProfile -Command "& ([scriptblock]::Create(([IO.File]::ReadAllText($env:SELF) -split '(?m)^#PS\r?$', 2)[1]))"
echo.
pause
exit /b
#PS
$ErrorActionPreference = 'Stop'
$exeName  = 'SilverPalaceClient-Win64-Shipping'
# 0 is off, 1 is strongest.
$strength = '0.5'
$linePattern = '(?mi)^[ \t]*r\.Upscale\.Panini\.D[ \t]*=[^\r\n]*(\r?\n|\z)'

# Finds the game inside the given folders.
function Find-Game($roots) {
    foreach ($root in $roots) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        # A file was dropped, so use its folder.
        if (Test-Path -LiteralPath $root -PathType Leaf) { $root = Split-Path -LiteralPath $root }
        # Go up from Binaries\Win64 to the SilverPalace folder.
        Get-ChildItem -LiteralPath $root -Recurse -Depth 6 -File -Filter "$exeName.exe" -ErrorAction SilentlyContinue |
            ForEach-Object { $_.Directory.Parent.Parent.FullName }
    }
}

# Adds the setting, or offers to remove it if already added.
function Set-Fix($game) {
    $ini = Join-Path $game 'Saved\Config\WindowsClient\Engine.ini'
    Write-Host "`n$ini"

    $text = ''
    $encoding = New-Object Text.UTF8Encoding($false)
    if (Test-Path -LiteralPath $ini) {
        $reader = New-Object IO.StreamReader($ini, $encoding, $true)
        try { $text = $reader.ReadToEnd(); $encoding = $reader.CurrentEncoding } finally { $reader.Close() }
        # Back up the original once.
        if (-not (Test-Path -LiteralPath "$ini.bak")) { Copy-Item -LiteralPath $ini -Destination "$ini.bak" }
    } else {
        New-Item -ItemType Directory -Force -Path (Split-Path -LiteralPath $ini) | Out-Null
    }

    if ($text -match $linePattern) {
        $answer = Read-Host '<<already>>'
        if ($answer -notmatch '^\s*y') { Write-Host '<<kept>>'; return }
        $text = $text -replace $linePattern, ''
        # Remove the section if it is now empty.
        $text = $text -replace '(?mi)^\[SystemSettings\][ \t]*(\r?\n\s*|\z)(?=\[|\z)', ''
        $done = '<<removed>>'
    } else {
        $line = "r.Upscale.Panini.D=$strength"
        $section = [regex]'(?mi)^\[SystemSettings\][ \t]*(?=\r?$)'
        if ($section.IsMatch($text)) { $text = $section.Replace($text, "[SystemSettings]`r`n$line", 1) }
        else { $text = ($text.TrimEnd() + "`r`n`r`n[SystemSettings]`r`n$line`r`n").TrimStart() }
        $done = '<<applied>>'
    }
    [IO.File]::WriteAllText($ini, $text, $encoding)
    Write-Host $done -ForegroundColor Green
}

try {
    # Use the dropped folder, or find the install path.
    if ($env:TARGET) {
        $games = @(Find-Game $env:TARGET)
    } else {
        $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\SilverPalace*',
                'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\SilverPalace*',
                'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\SilverPalace*'
        $games = @(Find-Game (Get-ItemProperty $keys -ErrorAction SilentlyContinue).InstallLocation)
    }
    if (-not $games) {
        Write-Host '<<select>>'
        Add-Type -AssemblyName System.Windows.Forms
        $dialog = New-Object Windows.Forms.FolderBrowserDialog
        if ($dialog.ShowDialog() -eq 'OK') { $games = @(Find-Game $dialog.SelectedPath) }
    }
    if (-not $games) { throw '<<notfound>>' }

    # The game overwrites Engine.ini when it closes.
    if (Get-Process -Name $exeName -ErrorAction SilentlyContinue) { throw '<<running>>' }

    $games | Sort-Object -Unique | ForEach-Object { Set-Fix $_ }
} catch {
    Write-Host "<<failed>>: $($_.Exception.Message)" -ForegroundColor Red
}
'@

$dist = [IO.Directory]::CreateDirectory("$PSScriptRoot\dist").FullName
foreach ($lang in $messages.Keys | Sort-Object) {
    $out = $template
    foreach ($key in $messages[$lang].Keys) { $out = $out.Replace("<<$key>>", $messages[$lang][$key]) }
    if ($out -match '<<\w+>>') { throw "${lang}: missing message $($Matches[0])" }
    $file = "$dist\SilverPalace-UltrawideFix-$lang.bat"
    # Batch files need Windows line endings and no BOM.
    [IO.File]::WriteAllText($file, ($out -replace '\r?\n', "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
    $file
}

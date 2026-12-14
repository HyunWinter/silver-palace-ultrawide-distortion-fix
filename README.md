# Silver Palace Ultrawide Distortion Fix

Unofficial patch to reduce edge stretching on ultrawide monitors in Silver Palace, using Unreal Engine's built in Panini projection.

It adds one setting to the game's `Engine.ini`.

```ini
[SystemSettings]
r.Upscale.Panini.D=0.5
```

## Usage

1. Download the file for your language from [Releases](../../releases).

   | Language | File |
   |---|---|
   | English | `SilverPalace-UltrawideFix-en.bat` |
   | 한국어 | `SilverPalace-UltrawideFix-ko.bat` |
   | 日本語 | `SilverPalace-UltrawideFix-ja.bat` |
   | 简体中文 | `SilverPalace-UltrawideFix-zh.bat` |

2. Close the game and the launcher.
3. Double click the file. It automatically finds the install location.

If the game is not found, select the game folder when asked.

To remove the patch, run the file again and answer `Y`.

## Effect

Before:

![Before the patch](images/before.jpg)

After:

![After the patch](images/after.jpg)

Each colored band covers the same 10° of view. The closer their widths, the less the edges are stretched.

| Resolution | Edge stretch before | Edge stretch after | Center zoom |
|---|---|---|---|
| 3440x1440 | 2.8x | 2.0x | 1.23x |
| 7680x2160 | 5.0x | 2.9x | 1.41x |

All numbers are calculated.

## Known issue

Objective markers and similar icons can appear away from their real position.

![Marker position before and after the patch](images/marker.jpg)

## Build

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1
```

The files are created in `dist`.

## Disclaimer

Not affiliated with the developer or publisher of Silver Palace. Use at your own risk.

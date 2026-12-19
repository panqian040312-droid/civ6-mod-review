# Machine / OS state during troubleshooting (2026-12-19)

| Item | Value |
|---|---|
| OS | Windows 11 Home 10.0.26300 |
| CPU | AMD Ryzen 7 9800X3D (8C/16T) |
| RAM | 2 × 16 GB Patriot 6000 series, running at 6000 MT/s (SPD 4800; EXPO enabled) |
| GPU | NVIDIA GeForce RTX 5070 Ti, driver 32.0.16.2147 (2026-11-28) |
| iGPU | AMD Radeon(TM) Graphics (9800X3D integrated, driver 32.0.21042.62) — **enabled alongside the dGPU** |
| Game | Steam, `E:/SteamLibrary/steamapps/common/Sid Meier's Civilization VI`, version 1.0.12.74 (1331792) |
| Windows Firewall | all three profiles **disabled** (`Get-NetFirewallProfile`: Enabled=False) |
| Security software | Huorong (火绒) `HipsDaemon.exe` / `HipsTray.exe` running |
| Network adapters Up (at 15:47) | Wi-Fi 2 (192.168.1.20), ZeroTier (10.39.76.77, from 游友加速器), VMware VMnet1, VMnet8 |

## Windows Event Log findings (last 3 days, System log)
- No `WHEA-Logger` entries (no machine-check/hardware errors)
- No `BugCheck` / Kernel-Power 41 (no BSOD)
- No `nvlddmkm` TDR (display driver resets)

## Application log findings
- `Application Error` 16:47:38 — `CivilizationVI_DX12.exe` faulting module **`amdxc64.dll`** (AMD shader compiler, version 32.0.21042.62), exception `0xc0000409`
- `Application Error` 17:08:20 and 17:17:06 — `CivilizationVI.exe`, faulting module `ntdll.dll`, exception **`0xc0000374` (heap corruption)**
- `Application Hang` 16:52:18 (`CivilizationVI_DX12.exe`) and 17:19:49 (`CivilizationVI.exe`)

## Crash dump files
- Location: `C:/Users/RailG/AppData/Local/Firaxis Games\Sid Meier's Civilization VI\Dumps\<GUID>\header.json`
- **32 dumps** between 2026-12-17 02:01:26 and 2026-12-19 21:18:20 (see `crash_dumps.csv`)
- First crash 2026-12-17 02:01 — about 4 hours after the 14 workshop mods were downloaded on 2026-12-16 21:46
- Crashes happen in **single-player too** (Dec 17–18, before any multiplayer save existed)
- Exception is almost always `EXCEPTION_ACCESS_VIOLATION` reading `0xFFFFFFFFFFFFFFFF`, `0x30`, `0xAC`, `0x0` etc.
- The top of every callstack is identical per binary (`CivilizationVI.exe+0x986407` / `CivilizationVI_DX12.exe+0x994d97`, likely the crash handler), deeper frames differ per crash:

```
DX11: CivilizationVI.exe+0x986407 <- +0x987562 <- KERNELBASE.dll+0x10fac3 <- ... <- CivilizationVI.exe+0xaa7a49 <- +0xaa804b <- +0x557235 ...
DX12: CivilizationVI_DX12.exe+0x994d97 <- +0x995ef2 <- KERNELBASE.dll+0x10fac3 <- ... <- CivilizationVI_DX12.exe+0xab6099 <- +0xab669b <- +0x558985 ...
```
(different third-level frames every crash: +0xaa7a49/+0xaa6958/+0xab6099/+0xab6325/+0x56f31d/+0x7c6e8d/... — i.e. random corruption rather than one fixed fault site)

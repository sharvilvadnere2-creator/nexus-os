# NEXUS OS v0.1 (live only, no installer)

Base: Debian 13 "trixie", Xfce. Status: scripts syntax-checked; ISO NOT yet built or booted.

## Build (from Windows 11, in a web browser)
1. Extract nexus-os-v0.1.zip (right-click > Extract All).
2. Sign in at github.com. New repository > name `nexus-os` > Public > tick "Add a README" > Create.
3. Add file > Upload files. Open the extracted nexus-os folder, select everything inside
   (including the .github folder), drag it onto the page, Commit changes.
4. Confirm `.github/workflows/build.yml` appears in the repository.
5. Actions tab > Build NEXUS OS > Run workflow.
6. Open the finished run. Download the artifact `nexus-os-v0.1` at the bottom and extract it.
7. A red run means it failed: copy the last 50 lines of the failing log and send them to me.

## Check the download (PowerShell, in the extracted folder)
    Get-FileHash .\nexus-os-0.1-amd64.iso -Algorithm SHA256
It must match SHA256SUMS.txt (letter case does not matter).

## Before booting
- Back up important files.
- In an Administrator terminal run `manage-bde -status`. If C: is encrypted, save the recovery key first.

## Make the USB stick (THIS ERASES THE STICK)
Use an empty 4 GB or larger stick. Get Rufus from https://rufus.ie.
Under Device pick the USB stick ONLY (check its size). SELECT the ISO > START.
If asked, choose "Write in DD Image mode".

## Boot
Restart, tap F12, pick the USB stick (UEFI entry if offered). Do not change BIOS boot order.
If Secure Boot blocks it, stop and tell me before changing BIOS settings.
To leave: shut down, remove the stick, start as usual.
Live user: nexus, password: live. Nothing you change is kept after shutdown.

## Test checklist
- Desktop appears, correct screen resolution
- Keyboard, mouse, USB stick access
- Ethernet; Wi-Fi if you have an adapter
- Sound (click the speaker icon, open the mixer)
- Terminal: `glxinfo -B` should name Intel Haswell (NOT llvmpipe)
- Terminal: `vulkaninfo --summary` (expect Vulkan 1.2)
- NEXUS Launcher: both FPS tests (may be capped at screen refresh rate)
- Wait 3 minutes after boot, run NEXUS System Report (RAM and CPU), photograph it

## Safety limits
Internal drives are hidden from the file manager and no installer is included.
This is not a lock: root commands and Synaptic/terminal tools can still write to the SSD.
Do not run dd, mkfs, fdisk, parted or GParted.

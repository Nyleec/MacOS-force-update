macOS Upgrade Helper

This repository provides a safe helper script to download official full macOS installers from Apple and optionally create a bootable USB installer.

Important Safety & Policy Notes
- This project DOES NOT provide any mechanism to bypass Apple's compatibility checks, firmware restrictions, or T2/Secure Boot protections.
- I will not assist in creating software that forces or circumvents vendor-imposed compatibility or security checks.
- Always make a full backup (Time Machine or disk image) before attempting an OS upgrade.

Files
- `macos_upgrade_helper.sh`: Bash script to list available full installers, download them using `softwareupdate`, and create a bootable USB using `createinstallmedia`.

New feature
- `--find-latest-intel`: Suggests the latest macOS installer that is likely to be compatible with Intel-based Macs. The detection is conservative (prefers macOS 13.x and earlier) and does not bypass or change any Apple compatibility checks.

Usage
1. Make the script executable:

```bash
chmod +x macos_upgrade_helper.sh
```

2. List available full installers:

```bash
./macos_upgrade_helper.sh --list
```

2a. Suggest the latest installer likely compatible with Intel Macs:

```bash
./macos_upgrade_helper.sh --find-latest-intel
```

3. Download a specific installer (example: 13.6):

```bash
sudo ./macos_upgrade_helper.sh --download 13.6
```

4. Create a bootable USB after downloading (example USB mount: `/Volumes/InstallUSB`):

```bash
sudo ./macos_upgrade_helper.sh --download 13.6 --make-usb /Volumes/InstallUSB
```

If you need help checking compatibility for your Mac, creating a full backup, or setting up a virtual machine to run a newer macOS, open an issue or ask for help.

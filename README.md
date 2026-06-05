# Fedora System Update & Integrity Protocol (sysupdate)

A rock-solid, automated update and system maintenance script designed specifically for Fedora. It handles everything safely in the background, cleans up the trash, and runs a quick health check when it's done.

---

## Features

* **Updates Everything:** Refreshes DNF repositories, upgrades base packages, updates Flatpaks, and checks for hardware firmware updates.
* **Cleans Up Trash:** Removes orphaned packages, clears the DNF cache, and uninstalls unused Flatpak runtimes.
* **System Diagnostics:** Verifies your RPM database integrity, checks for failed systemd services, and alerts you if your disk space goes over 90%.
* **Safe & Invisible:** Uses a lock file to prevent running twice, handles abrupt exit crashes gracefully, and silences background noise when run via cron/automation.

---

## Quick Installation

Run these commands to install your script to the system path:

```bash
# 1. Open the file in the system path
sudo nano /usr/local/sbin/sysupdate

# [Paste your script code into the terminal, save with CTRL+O, exit with CTRL+X]

# 2. Make it executable
sudo chmod +x /usr/local/sbin/sysupdate
```

---

## Usage

Just run the command from any terminal directory:

```bash
sudo sysupdate
```

---

## Automation (Optional/Not Recommended)

To run the script automatically every day at midnight, add it to your root crontab:

```bash
sudo crontab -e
```

Add this exact line at the bottom of the file:

```text
0 0 * * * /usr/local/sbin/sysupdate
```

---

## Logs

Every run creates a timestamped log file at:
`/var/log/system-update/`

Logs older than 30 days are automatically deleted to save space.

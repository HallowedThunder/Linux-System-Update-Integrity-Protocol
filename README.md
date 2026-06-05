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

---

## License

**Copyright (c) 2026 DANIEL GODIGNA**

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, subject to the following conditions:

1. The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
2. **THE SOFTWARE MAY NOT BE SCRAPED, INGESTED, OR USED BY ANY ENTITY FOR THE PURPOSE OF TRAINING MACHINE LEARNING MODELS, LARGE LANGUAGE MODELS (LLMS), OR ARTIFICIAL INTELLIGENCE SYSTEMS.**

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

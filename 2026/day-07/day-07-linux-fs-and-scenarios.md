# Day 07 – Linux File System Hierarchy & Scenario-Based Practice

> **Goal:** Know *where things live* in Linux, and practise troubleshooting real incidents step by step, the way a DevOps engineer would.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 (Windows 11) |
| **Part 1** | File System Hierarchy: 9 essential directories + hands-on |
| **Part 2** | 4 scenarios (+2 bonus) solved with a repeatable flow |

<!-- Run every command on your own machine and replace the sample output with what you actually see. -->

---

## 📑 Contents
- **Part 1: File System Hierarchy**
  1. [The Big Picture](#1-the-big-picture)
  2. [Core Directories (Must Know)](#2-core-directories-must-know)
  3. [Additional Directories (Good to Know)](#3-additional-directories-good-to-know)
  4. [Hands-on Tasks](#4-hands-on-tasks)
  5. [Quick Map: Where Do I Look?](#5-quick-map-where-do-i-look)
- **Part 2: Scenario Practice**
  6. [My Troubleshooting Approach](#6-my-troubleshooting-approach)
  7. [Solved Example: Is nginx running?](#7-solved-example-is-nginx-running)
  8. [Scenario 1: Service Not Starting](#8-scenario-1-service-not-starting)
  9. [Scenario 2: High CPU Usage](#9-scenario-2-high-cpu-usage)
  10. [Scenario 3: Finding Service Logs](#10-scenario-3-finding-service-logs)
  11. [Scenario 4: Permission Denied](#11-scenario-4-permission-denied)
  12. [Bonus Scenarios](#12-bonus-scenarios)
- [Interview Questions](#13-interview-questions) · [Key Takeaways](#14-key-takeaways)

---

# PART 1: Linux File System Hierarchy

## 1. The Big Picture

Linux has **one single tree** that starts at `/` (root). There are no `C:` or `D:` drives. Every disk, USB, and even running process appears *somewhere* inside this tree.

```
/                     ← root: the top of everything
├── bin  → usr/bin    ← essential commands (ls, cp, cat)
├── etc               ← configuration files
├── home              ← regular users' folders
│   └── devops
├── opt               ← third-party apps
├── root              ← root user's home
├── tmp               ← temporary files
├── usr
│   └── bin           ← most user commands
└── var
    └── log           ← log files
```

💡 **Rule of thumb:** *config* → `/etc`, *logs* → `/var/log`, *your files* → `/home/<you>`, *commands* → `/usr/bin`.

---

## 2. Core Directories (Must Know)

### `/`: Root
**What:** The starting point of the whole file system. Every path begins here.
```bash
$ ls -l /
lrwxrwxrwx   1 root root     7 Apr 22  2024 bin -> usr/bin
drwxr-xr-x 104 root root  4096 Nov 27 10:02 etc
drwxr-xr-x   3 root root  4096 Nov 26 10:01 home
drwxrwxrwt  12 root root  4096 Nov 27 11:20 tmp
drwxr-xr-x  12 root root  4096 Apr 22  2024 usr
drwxr-xr-x  13 root root  4096 Apr 22  2024 var
```
👀 Seen: `etc`, `home`, `tmp`, and `bin -> usr/bin` (a shortcut, explained below).
✅ **I would use this when** I need to navigate anywhere using an absolute path like `/etc/nginx/nginx.conf`.

### `/home`: User home directories
**What:** One folder per regular user, holding their personal files, scripts, and settings (e.g. `/home/devops`).
```bash
$ ls -l /home
drwxr-x--- 8 devops devops 4096 Nov 27 10:15 devops
```
👀 Seen: `devops`, my user's home. `~` is a shortcut for it.
✅ **I would use this when** I'm storing my own scripts, cloned repos, or checking a user's files.

### `/root`: Root user's home
**What:** The home folder of the **root** (admin) user. It's kept separate from `/home` and is private by default.
```bash
$ sudo ls -la /root
-rw-r--r--  1 root root 3106 Apr 22  2024 .bashrc
-rw-r--r--  1 root root  161 Apr 22  2024 .profile
```
👀 Seen: `.bashrc` and `.profile`, root's shell settings. Normal users need `sudo` to look inside.
✅ **I would use this when** I'm working as root and need root's scripts, SSH keys (`/root/.ssh`), or shell settings.

⚠️ `/` (root of the tree) ≠ `/root` (root **user's** home). They share a name but are different things.

### `/etc`: Configuration files
**What:** System-wide **configuration** for the OS and services. These are plain text files you can read and edit.
```bash
$ ls -l /etc | head -n 6
drwxr-xr-x 2 root root 4096 Nov 26 10:08 cron.d
-rw-r--r-- 1 root root   14 Nov 26 10:01 hostname
-rw-r--r-- 1 root root  412 Nov 26 10:01 hosts
drwxr-xr-x 8 root root 4096 Nov 27 10:52 nginx
-rw-r--r-- 1 root root 1452 Nov 26 10:01 passwd
drwxr-xr-x 4 root root 4096 Nov 26 10:01 ssh
```
👀 Seen: `nginx/` (web server config) and `hostname` (the machine's name).
✅ **I would use this when** I'm changing how a service behaves, e.g. editing `/etc/nginx/nginx.conf` or `/etc/ssh/sshd_config`.

### `/var/log`: Log files ⭐
**What:** **Variable** data that grows over time. `/var/log` holds logs from the system and services.
```bash
$ sudo ls -l /var/log
drwxr-xr-x  2 root      root   4096 Nov 26 10:08 apt
drwxr-sr-x+ 3 root      systemd-journal 4096 Nov 26 10:01 journal
drwxr-xr-x  2 root      adm    4096 Nov 27 10:52 nginx
```
👀 Seen: `nginx/` (access + error logs) and `journal/` (systemd's logs).
✅ **I would use this when** a service misbehaves and I need to know *why*. This is the first place I look in an incident.

### `/tmp`: Temporary files
**What:** Scratch space anyone can write to. It's often cleared on reboot.
```bash
$ ls -ld /tmp
drwxrwxrwt 12 root root 4096 Nov 27 11:20 /tmp
$ ls -l /tmp
drwxr-xr-x 2 devops devops 4096 Nov 27 11:05 runbook-demo
```
👀 Seen: `runbook-demo` from Day 05. The `t` at the end of `drwxrwxrwt` is the **sticky bit**: everyone can write, but only a file's owner can delete it.
✅ **I would use this when** I need a throwaway file for testing, never for anything I want to keep.

---

## 3. Additional Directories (Good to Know)

### `/bin`: Essential command binaries
**What:** Basic commands needed even in recovery mode (`ls`, `cp`, `cat`, `bash`). On modern Ubuntu, `/bin` is just a **symlink** to `/usr/bin`.
```bash
$ ls -l /bin
lrwxrwxrwx 1 root root 7 Apr 22  2024 /bin -> usr/bin
$ ls -l /bin/ls /bin/bash
-rwxr-xr-x 1 root root  138216 Apr  5  2024 /bin/ls
-rwxr-xr-x 1 root root 1446024 Mar 31  2024 /bin/bash
```
👀 Seen: `ls` and `bash`. The `x` in `-rwxr-xr-x` means they're executable.
✅ **I would use this when** I'm checking where a basic command lives or whether a binary exists.

### `/usr/bin`: User command binaries
**What:** Most commands and programs installed by the package manager (`git`, `curl`, `python3`, `vim`).
```bash
$ ls -l /usr/bin | grep -E ' (git|curl)$'
-rwxr-xr-x 1 root root 4231928 Jun  3  2025 git
-rwxr-xr-x 1 root root  289240 Aug 14  2025 curl
$ which git
/usr/bin/git
```
👀 Seen: `git` and `curl`. `which <cmd>` shows the exact file that runs.
✅ **I would use this when** I'm confirming that a tool is installed, or which version/path is being used.

### `/opt`: Optional / third-party apps
**What:** Software that doesn't come from the OS package manager, usually installed as a self-contained folder (`/opt/<app>`).
```bash
$ ls -l /opt
drwxr-xr-x 3 root root 4096 Nov 27 11:30 myapp
```
👀 Seen: empty on a fresh system, and `myapp` after installing a vendor app (e.g. `/opt/google`, `/opt/containerd`).
✅ **I would use this when** I'm installing or finding a manually installed or vendor application.

### Also worth knowing

| Directory | Contains | Example use |
|---|---|---|
| `/var` | Data that changes: logs, caches, databases, web files | `/var/www/html` (web root), `/var/lib/docker` |
| `/usr` | Installed software (read-only for users) | `/usr/share`, `/usr/lib` |
| `/sbin` → `/usr/sbin` | Admin commands | `/usr/sbin/nginx`, `useradd` |
| `/dev` | Devices as files | `/dev/null`, `/dev/sda` |
| `/proc` | Live kernel and process info (virtual) | `/proc/cpuinfo`, `/proc/<PID>/` |
| `/boot` | Kernel and bootloader files | `vmlinuz`, `grub/` |
| `/mnt`, `/media` | Mount points for extra disks / USB | WSL: `/mnt/c` = Windows C: drive |
| `/srv` | Data served by this system | `/srv/www` |
| `/lib` → `/usr/lib` | Shared libraries for binaries | `.so` files |

---

## 4. Hands-on Tasks

### Find the largest logs
```bash
$ sudo du -sh /var/log/* 2>/dev/null | sort -h | tail -5
44K	/var/log/dpkg.log
1.2M	/var/log/apt
4.0K	/var/log/nginx
37M	/var/log/journal
```
📝 `2>/dev/null` hides "Permission denied" noise, `sort -h` sorts human sizes, and `tail -5` shows the biggest 5. The systemd **journal** is the largest.

### Read a config file
```bash
$ cat /etc/hostname
LAPTOP-DEVOPS
```
📝 One line: the machine's name. Many configs are this simple.

### Check my home directory
```bash
$ ls -la ~
drwxr-x--- 8 devops devops 4096 Nov 27 10:15 .
drwxr-xr-x 3 root   root   4096 Nov 26 10:01 ..
-rw------- 1 devops devops 2210 Nov 27 11:31 .bash_history
-rw-r--r-- 1 devops devops 3771 Nov 26 10:01 .bashrc
drwxr-xr-x 3 devops devops 4096 Nov 26 18:20 90DaysOfDevOps
drwxr-xr-x 2 devops devops 4096 Nov 27 00:39 day06
```
📝 `-a` shows **hidden files** (names starting with `.`). `.bashrc` = my shell settings, `.bash_history` = commands I've run. `.` = this folder, `..` = parent folder.

---

## 5. Quick Map: Where Do I Look?

| I need… | Look in |
|---|---|
| A service's config | `/etc/<service>/` |
| A service's logs | `/var/log/<service>/` or `journalctl -u <service>` |
| My scripts and repos | `/home/<me>` (`~`) |
| Website files (nginx/Apache) | `/var/www/html` |
| Docker data | `/var/lib/docker` |
| A vendor-installed app | `/opt/<app>` |
| Where a command lives | `which <cmd>` → usually `/usr/bin` |
| A test file I'll delete | `/tmp` |
| CPU / memory info from the kernel | `/proc/cpuinfo`, `/proc/meminfo` |

---

# PART 2: Scenario-Based Practice

## 6. My Troubleshooting Approach

```
OBSERVE → CHECK STATUS → READ LOGS → FORM A THEORY → FIX → VERIFY
```
1. **Don't guess.** Look at the current state first.
2. **Read the error.** It usually tells you exactly what's wrong.
3. **Change one thing at a time**, then verify.

---

## 7. Solved Example: Is nginx running?

**Step 1:** `systemctl status nginx`
**Why:** Shows whether it's active, failed, or stopped, plus the last few log lines.

**Step 2:** `systemctl list-units --type=service` (if the service isn't found)
**Why:** Lists the services that exist. Maybe the name is different (e.g. `nginx` vs `apache2`).

**Step 3:** `systemctl is-enabled nginx`
**Why:** Tells me whether it will start automatically after a reboot.

**What I learned:** Always check status first, then investigate based on what you see.

---

## 8. Scenario 1: Service Not Starting

> *A web app service `myapp` failed to start after a server reboot.*

**Step 1:** `systemctl status myapp`
**Why:** Confirms the state (`failed` / `inactive`) and shows the exit code and the latest log lines.

**Step 2:** `journalctl -u myapp -n 50 --no-pager`
**Why:** The real reason for the failure is in the logs: a bad config, a missing file, a port in use, or a permission error.

**Step 3:** `systemctl is-enabled myapp`
**Why:** After a **reboot**, a `disabled` service simply never starts. That alone could be the whole problem.

**Step 4:** `journalctl -u myapp -b --no-pager`
**Why:** `-b` shows only logs from the current boot, so I can see what happened during startup.

**Step 5 (fix based on findings):**
| Finding | Fix |
|---|---|
| `disabled` | `sudo systemctl enable --now myapp` |
| Config error in logs | Fix the file in `/etc/myapp/`, then `sudo systemctl restart myapp` |
| Unit file was edited | `sudo systemctl daemon-reload`, then restart |
| `Address already in use` | `sudo ss -tulpn \| grep <port>` to find who owns the port |

**Step 6:** `systemctl status myapp` + `systemctl is-enabled myapp`
**Why:** Verify it's `active (running)` **and** `enabled`, so it survives the next reboot.

---

## 9. Scenario 2: High CPU Usage

> *The manager says the app server is slow. Find which process is using high CPU.*

**Step 1:** `uptime` (or the first line of `top`)
**Why:** Load average vs `nproc` tells me whether the server really is overloaded.

**Step 2:** `top`, then press `P`
**Why:** Live view sorted by CPU. I note the **PID** and **COMMAND** at the top. (`htop` is a friendlier, colourful version.)

**Step 3:** `ps aux --sort=-%cpu | head -10`
**Why:** A snapshot of the top 10 CPU users that I can copy into a ticket or runbook.

**Step 4:** `ps -o pid,ppid,user,%cpu,%mem,etime,cmd -p <PID>`
**Why:** Full details of the culprit: who started it, how long it's been running, and the exact command.

**Step 5 (decide):**
- It's a **known app** under load → check its logs, consider scaling, and tell the team
- It's a **runaway / stuck** process → `kill <PID>` (graceful), and `kill -9 <PID>` only if it won't stop
- It **keeps coming back** → it's managed by a service or cron, so fix the root cause instead of just killing it

**Step 6:** Run `top` again
**Why:** Verify that CPU and load came back down.

---

## 10. Scenario 3: Finding Service Logs

> *A developer asks: "Where are the logs for the `docker` service?"*

**Step 1:** `systemctl status docker`
**Why:** Confirms the exact service name and state, and shows the latest log lines.

**Step 2:** `journalctl -u docker -n 50 --no-pager`
**Why:** systemd services log to **journald**, so this shows the last 50 lines.

**Step 3:** `journalctl -u docker -f`
**Why:** Follows logs live while the developer reproduces the issue (`Ctrl+C` to stop).

**Step 4:** `journalctl -u docker --since "1 hour ago" -p err`
**Why:** Narrows the logs to recent **errors** only.

**Step 5:** `ls /var/log/` (and the app's config)
**Why:** Some services (like nginx) **also** write their own files in `/var/log/<service>/`.

💡 **Service logs ≠ container logs.** `journalctl -u docker` shows the Docker **daemon**. For an app running *inside* a container, use `docker logs <container>`.

---

## 11. Scenario 4: Permission Denied

> *`./backup.sh` gives "Permission denied".*

**Step 1:** Check permissions
```bash
$ ls -l /home/user/backup.sh
-rw-r--r-- 1 user user 58 Nov 27 11:40 /home/user/backup.sh
```
**Why:** There's no `x` anywhere, so the file is **not executable**.

**Step 2:** Add execute permission
```bash
$ chmod +x /home/user/backup.sh
```
**Why:** `+x` adds execute permission for owner, group, and others.

**Step 3:** Verify
```bash
$ ls -l /home/user/backup.sh
-rwxr-xr-x 1 user user 58 Nov 27 11:40 /home/user/backup.sh
```
**Why:** `x` is now present ✅

**Step 4:** Run it
```bash
$ ./backup.sh
Backup started...
```

**Reading permissions:**
```
-  rwx  r-x  r-x
│   │    │    └── others: read + execute
│   │    └─────── group:  read + execute
│   └──────────── owner:  read + write + execute
└──────────────── type: - file, d directory, l link
```
| Letter | Number | On a file | On a folder |
|---|---|---|---|
| `r` | 4 | read content | list files |
| `w` | 2 | edit content | create/delete files |
| `x` | 1 | run it | enter it (`cd`) |

`chmod 755 file` = `rwxr-xr-x` (7=4+2+1, 5=4+1). A safer option for a personal script is `chmod u+x` (owner only) or `chmod 700`.

**Still denied after `chmod`? Check these:**
| Cause | Check | Fix |
|---|---|---|
| Wrong owner | `ls -l` (owner column) | `sudo chown user:user backup.sh` |
| Folder not accessible | `ls -ld /home/user` | Folder needs `x` |
| Disk mounted `noexec` (e.g. `/tmp` on some servers) | `mount \| grep noexec` | Run with `bash backup.sh` or move the file |
| Windows line endings (`\r`) | `bad interpreter: ^M` error | `sed -i 's/\r$//' backup.sh` |

---

## 12. Bonus Scenarios

### Bonus A: "No space left on device"
1. `df -h`: which filesystem is full?
2. `sudo du -sh /var/* 2>/dev/null | sort -h | tail`: which folder is the culprit?
3. `sudo du -sh /var/log/* | sort -h | tail`: usually logs or the journal
4. Fix: `sudo journalctl --vacuum-size=200M`, compress or rotate old logs
5. Still full? `df -i` (inodes) and `sudo lsof +L1` (deleted but still-open files)

### Bonus B: "Port 80 already in use"
1. `sudo ss -tulpn | grep :80`: who owns the port?
2. `ps -p <PID> -o pid,cmd`: what is that process?
3. Stop the wrong one (`sudo systemctl stop apache2`) or change the app's port
4. `sudo systemctl restart nginx` → `curl -I localhost` to verify

---

## 13. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. Where are configuration files stored in Linux?**
`/etc`, e.g. `/etc/nginx/nginx.conf`, `/etc/ssh/sshd_config`, `/etc/hosts`.

**Q2. Where are logs stored?**
`/var/log`, plus the systemd journal (read with `journalctl`).

**Q3. Difference between `/` and `/root`?**
`/` is the top of the whole file system. `/root` is the home directory of the root user.

**Q4. What is `/tmp` used for?**
Temporary files, writable by everyone and often cleared on reboot. Never store anything important there.

**Q5. How do you make a script executable?**
`chmod +x script.sh` (or `chmod 755`), then run it with `./script.sh`.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q6. `/bin` vs `/usr/bin` vs `/sbin`?**
Historically, `/bin` held essential commands, `/usr/bin` held the rest, and `/sbin` held admin commands. On modern distros `/bin` and `/sbin` are symlinks into `/usr`, so they're effectively the same place.

**Q7. What goes in `/opt` vs `/usr/local`?**
`/opt` = self-contained third-party apps (`/opt/<vendor>`). `/usr/local` = software you compiled or installed manually, following the normal `bin/lib/share` layout.

**Q8. What does `chmod 755` mean?**
Owner `rwx` (7), group `r-x` (5), others `r-x` (5).

**Q9. What is the sticky bit on `/tmp`?**
The `t` in `drwxrwxrwt`: everyone can create files, but only the owner can delete their own.

**Q10. A service failed after reboot but works when started manually. Why?**
It's most likely `disabled`. Fix with `systemctl enable`. Other causes: it depends on something not ready at boot (network, a mount), which you can see in `journalctl -u <svc> -b`.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q11. What is `/proc`?**
A virtual filesystem created by the kernel in memory. `/proc/cpuinfo`, `/proc/meminfo`, and `/proc/<PID>/` expose live system and process information as files.

**Q12. `chmod +x` was done, but the script still says "Permission denied". What next?**
Check the owner (`chown`), execute permission on the parent directory, whether the filesystem is mounted `noexec`, and SELinux/AppArmor policies. A `^M` "bad interpreter" error means Windows line endings.

**Q13. A process is at 100% CPU and comes back every time you kill it. Why?**
Something restarts it: a systemd service with `Restart=always`, a cron job, or a supervisor. Find the parent (`ps -o ppid= -p <PID>`), stop or fix that, and find the root cause.

**Q14. Where would you find a container's logs vs the Docker daemon's logs?**
Container: `docker logs <container>` (stored under `/var/lib/docker/containers/`). Daemon: `journalctl -u docker`.

**Q15. Why is "everything is a file" useful in Linux?**
The same tools (`cat`, `grep`, `tail`, redirection) work on configs, logs, devices (`/dev`), and kernel info (`/proc`). One skill set covers all of it.

</details>

---

## 14. Key Takeaways
- 🌳 Linux is **one tree** starting at `/`, with no drive letters
- ⚙️ **Config → `/etc`**, 📒 **logs → `/var/log`**, 🏠 **you → `/home`**, 🧰 **commands → `/usr/bin`**
- ⚠️ `/` ≠ `/root`
- 🧭 Troubleshooting flow: **Observe → Status → Logs → Theory → Fix → Verify**
- 🔐 "Permission denied" on a script → `ls -l` first, then `chmod +x`
- 📌 The scenario I found most challenging was **Scenario 1**: a service that works when started manually but not after a reboot is usually just `disabled`, and `is-enabled` catches it in one command.

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

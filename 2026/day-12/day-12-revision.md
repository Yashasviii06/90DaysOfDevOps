# Day 12 – Breather & Revision (Days 01–11)

> **Goal:** Pause, re-run the fundamentals, and lock in what I learned in the first 11 days before moving on.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 (+ AWS EC2 from Day 08) |
| **Time spent** | ~45 minutes |
| **Focus areas** | weak spots: `journalctl` flags, `chmod` numbers, `chown` vs group access |

<!-- Replace the re-run outputs with your own and add a screenshot or two. Edit the plan section to match your Day 01 plan. -->

---

## 📑 Contents
1. [11-Day Checkpoint Map](#1-11-day-checkpoint-map)
2. [Mindset & Plan (Day 01 revisited)](#2-mindset--plan-day-01-revisited)
3. [Processes & Services Re-run](#3-processes--services-re-run)
4. [File Skills Re-run](#4-file-skills-re-run)
5. [Cheat Sheet Refresh: My Incident Top 5](#5-cheat-sheet-refresh-my-incident-top-5)
6. [User/Group Sanity Check](#6-usergroup-sanity-check)
7. [Mini Self-Check](#7-mini-self-check)
8. [Weak Spots I Practised](#8-weak-spots-i-practised)
9. [Key Takeaways](#9-key-takeaways)

---

## 1. 11-Day Checkpoint Map

| Day | Topic | One-line takeaway | Confident? |
|---|---|---|:-:|
| 01 | DevOps intro & learning plan | DevOps = culture + automation across build → deploy → monitor | ✅ |
| 02 | Linux architecture, processes, systemd | Kernel ↔ shell ↔ user; systemd is PID 1 | ✅ |
| 03 | Linux commands cheat sheet | A small set of commands covers most daily work | ✅ |
| 04 | Processes & services | `ps`/`top`/`pgrep`, `systemctl`, `journalctl -u`; **active ≠ enabled** | ✅ |
| 05 | Troubleshooting runbook | Capture → Interpret → Act → Verify; judge RAM by `available` | ✅ |
| 06 | File read/write | `>` overwrites, `>>` appends, `tee` writes + shows, `2>&1` | ✅ |
| 07 | File system hierarchy + scenarios | config `/etc`, logs `/var/log`; start ≠ enable after reboot | ✅ |
| 08 | AWS EC2 + Nginx + Docker | Public = listening + port allowed; bots arrive in minutes | ✅ |
| 09 | Users & groups | `useradd -m`, **`usermod -aG`**, shared dir + setgid `2775` | ✅ |
| 10 | Permissions | r4 w2 x1; `x` on a dir = enter; root ignores rwx | 🟡 |
| 11 | Ownership | `chown user:group`, `-R`; only root changes owner | 🟡 |

🟡 = understood, but I re-practised it today (see section 8).

---

## 2. Mindset & Plan (Day 01 revisited)

**Are my goals still right?** Yes. My goal is to learn DevOps **in a structured way**, and connect every topic to the servers I already look after at work (VPS, deployments, web apps).

**What's working**
- A daily routine: run the commands → write notes → post publicly
- Writing notes in my own words (and teaching it back) makes it stick
- Breaking things on purpose (permission errors, stopped services) taught me more than happy paths

**Tweaks for the next phase**
- ✅ Re-run 5 commands from earlier days before starting each new day (spaced repetition)
- ✅ Keep one **personal runbook** file and add every new troubleshooting command to it
- ✅ Apply each topic to a real server I manage, and note one "how this applies at work" point
- ✅ Clean up cloud resources the same day (Stop/Terminate EC2)

---

## 3. Processes & Services Re-run

```bash
$ ps aux --sort=-%mem | head -n 4
USER   PID %CPU %MEM    VSZ   RSS TTY STAT START TIME COMMAND
root   112  0.0  0.5 107712 41216 ?   Ssl  10:02 0:00 /usr/bin/python3 /usr/share/unattended-upgrades/...
root    48  0.0  0.3  50120 26880 ?   S<s  10:02 0:00 /usr/lib/systemd/systemd-journald
root     1  0.1  0.2  21952 12928 ?   Ss   10:02 0:01 /sbin/init
```
📝 **Observed today:** nothing is heavy on memory. journald and the system processes are at the top, as expected.

```bash
$ systemctl status cron --no-pager
● cron.service - Regular background program processing daemon
     Loaded: loaded (/usr/lib/systemd/system/cron.service; enabled; preset: enabled)
     Active: active (running) since Fri 2026-11-27 17:05:12 IST; 30min ago
   Main PID: 213 (cron)

$ journalctl -u cron -n 5 --no-pager
Nov 27 17:05:12 LAPTOP-DEVOPS systemd[1]: Started cron.service - Regular background program processing daemon.
Nov 27 17:05:12 LAPTOP-DEVOPS cron[213]: (CRON) INFO (Running @reboot jobs)
```
📝 **Observed today:** active **and** enabled. The logs only show the startup because I removed the Day 04 heartbeat job.

📸 Screenshot: `rerun-services.png`

---

## 4. File Skills Re-run

```bash
$ mkdir -p ~/day12 && cd ~/day12
$ echo "revision line 1" > rev.txt
$ echo "revision line 2" >> rev.txt          # append, not overwrite
$ cat -n rev.txt
     1	revision line 1
     2	revision line 2

$ ls -l rev.txt
-rw-rw-r-- 1 devops devops 32 Nov 27 17:40 rev.txt
$ chmod 640 rev.txt
$ ls -l rev.txt
-rw-r----- 1 devops devops 32 Nov 27 17:40 rev.txt

$ cp rev.txt rev-backup.txt && ls -l
-rw-r----- 1 devops devops 32 Nov 27 17:40 rev-backup.txt
-rw-r----- 1 devops devops 32 Nov 27 17:40 rev.txt
```
📝 `>>` kept line 1, `640` = owner rw / group r / others none, and `cp` kept the same mode.

📸 Screenshot: `rerun-files.png`

---

## 5. Cheat Sheet Refresh: My Incident Top 5

| # | Command | Why it's first |
|---|---|---|
| 1 | `systemctl status <svc>` | State + PID + last log lines in **one** view |
| 2 | `journalctl -u <svc> -n 50` (`-f` live) | The **reason** something failed |
| 3 | `tail -f /var/log/<app>/error.log` | Apps like nginx log to their own files |
| 4 | `top` (press `P` / `M`) or `ps aux --sort=-%cpu \| head` | Who is eating CPU/RAM |
| 5 | `df -h` + `free -h` | Disk full and memory pressure are the most common silent killers |

Honourable mentions: `ss -tulpn` (is it listening?), `curl -I localhost` (does it respond?)

---

## 6. User/Group Sanity Check

```bash
$ sudo useradd -m -s /bin/bash rio
$ sudo groupadd revision-team
$ sudo usermod -aG revision-team rio
$ id rio
uid=1006(rio) gid=1006(rio) groups=1006(rio),1007(revision-team)

$ sudo mkdir -p /opt/revision
$ sudo chown rio:revision-team /opt/revision
$ sudo chmod 2775 /opt/revision
$ ls -ld /opt/revision
drwxrwsr-x 2 rio revision-team 4096 Nov 27 17:45 /opt/revision

$ sudo -u rio touch /opt/revision/ok.txt && ls -l /opt/revision
-rw-rw-r-- 1 rio revision-team 0 Nov 27 17:45 ok.txt
```
📝 `-aG` kept rio's own group, `chown user:group` set both, and setgid (`s`) made the new file inherit `revision-team`. ✅

📸 Screenshot: `rerun-users.png`

---

## 7. Mini Self-Check

**1) Which 3 commands save me the most time, and why?**
- `systemctl status <svc>`: one command gives the state, whether it's enabled, the PID, and the latest logs
- `journalctl -u <svc> -n 50 -f`: goes straight to the reason instead of guessing
- `ls -l` / `ls -ld`: most "Permission denied" problems are solved by reading the owner, group, and `rwx` first

**2) How do I check if a service is healthy? (first 2–3 commands)**
```bash
systemctl status nginx --no-pager        # active (running)? enabled?
journalctl -u nginx -n 50 --no-pager     # any errors?
curl -I http://localhost                 # does it actually respond? (200 OK)
```
If it's a network service, I also check `sudo ss -tulpn | grep :80` to confirm it's listening on the right address and port.

**3) How do I safely change ownership and permissions without breaking access?**
- Check first: `ls -ld` on the target **and** its parent directories
- Change the **group**, not "everyone". Never `chmod 777`
- Set directories and files separately instead of a blanket `chmod -R`
- Verify as the real user with `sudo -u <user> ...`
```bash
sudo chown -R www-data:www-data /var/www/app
sudo find /var/www/app -type d -exec chmod 755 {} +
sudo find /var/www/app -type f -exec chmod 644 {} +
sudo -u www-data cat /var/www/app/index.html     # verify access
```

**4) What will I focus on improving in the next 3 days?**
- Reading `journalctl` faster with filters (`--since`, `-p err`, `-b`)
- Doing octal ↔ symbolic permissions without thinking (`640`, `750`, `2775`)
- Writing small **shell scripts** to automate the checks I keep repeating (health check, log capture)

---

## 8. Weak Spots I Practised

| Weak spot | What I did | Now |
|---|---|---|
| `chmod` numbers | Converted 10 random combos both ways (e.g. `754` ↔ `rwxr-xr--`) | ✅ |
| `journalctl` flags | Practised `-u`, `-n`, `-f`, `--since "10 min ago"`, `-p err`, `-b` | ✅ |
| Owner vs group access | Re-tested: after `chown other file`, I still had access through the group | ✅ |
| `-G` vs `-aG` | Recalled why `-G` alone removes other groups | ✅ |

**Quick octal drill (self-made):**
| Octal | Symbolic | Use |
|---|---|---|
| 755 | rwxr-xr-x | scripts, dirs |
| 750 | rwxr-x--- | team-only dirs |
| 644 | rw-r--r-- | files |
| 640 | rw-r----- | team-readable files |
| 600 | rw------- | secrets |
| 2775 | rwxrwsr-x | shared team folders (setgid) |

---

## 9. Key Takeaways

- 🧭 **Evidence before action:** status → logs → resources → fix → verify
- ⚙️ **active ≠ enabled**, and **start ≠ enable**: always check both after changes and reboots
- ✍️ **`>` vs `>>`**: one character can wipe a file
- 🔐 **chmod = what, chown = who.** Prefer group access over `777`
- 👥 **`usermod -aG`**, never just `-G`
- ☁️ **Public = listening + firewall allows.** Clean up cloud resources the same day

**Command I now remember confidently:** `journalctl -u <service> -n 50 -f`

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

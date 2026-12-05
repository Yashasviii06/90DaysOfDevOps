# Day 11 – File Ownership Challenge (chown & chgrp)

> **Goal:** Understand who *owns* a file, change the owner and group with `chown` / `chgrp`, apply changes recursively, and see what happens when ownership is wrong.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 |
| **Working folder** | `~/day11` |
| **Users** | `tokyo`, `berlin`, `professor`, `nairobi` (from Day 09) |
| **New groups** | `heist-team`, `planners`, `vault-team`, `tech-team` |

<!-- Replace usernames, dates, and outputs with your own, and add your screenshots. -->

---

## 📑 Contents
1. [Task 1: Understanding Ownership](#1-task-1-understanding-ownership)
2. [Task 2: Basic chown](#2-task-2-basic-chown)
3. [Task 3: Basic chgrp](#3-task-3-basic-chgrp)
4. [Task 4: Owner & Group Together](#4-task-4-owner--group-together)
5. [Task 5: Recursive Ownership](#5-task-5-recursive-ownership)
6. [Task 6: Practice Challenge](#6-task-6-practice-challenge)
7. [Errors & Edge Cases](#7-errors--edge-cases)
8. [Summary: Ownership Changes](#8-summary-ownership-changes)
9. [Commands Used](#9-commands-used)
10. [What I Learned](#10-what-i-learned)
11. [Interview Questions](#11-interview-questions)

---

## 1. Task 1: Understanding Ownership

```bash
$ ls -l ~
drwxrwxr-x 3 devops devops 4096 Nov 27 14:03 day10
drwxrwxr-x 2 devops devops 4096 Nov 27 16:37 day11
```
```
drwxrwxr-x  3  devops  devops  4096  Nov 27 14:03  day10
│           │  │       │       │     │             └─ name
│           │  │       │       │     └─ last modified
│           │  │       │       └─ size
│           │  │       └─ GROUP  (3rd column)
│           │  └─ OWNER (2nd column)
│           └─ link count
└─ type + permissions
```
📝 Everything in my home is owned by **me** (`devops`), and the group is my personal group (`devops`). Ubuntu creates a group with the same name as each user.

### Owner vs Group

| | **Owner** (user) | **Group** |
|---|---|---|
| What | One single user | A set of users |
| Permission set used | 1st `rwx` | 2nd `rwx` |
| Default on new files | The user who created it | The creator's **primary** group |
| Who can change it | Only **root** (`sudo chown`) | Root, or the owner (to a group they belong to) |
| Real-world analogy | The person who owns the house | The family members who live there |

**How Linux decides access:** if you're the **owner**, the owner bits apply. Otherwise, if you're in the **group**, the group bits apply. Otherwise, the **others** bits apply. Only **one** set is used, checked in that order.

📸 Screenshot: `task1-ownership.png`

---

## 2. Task 2: Basic chown

```bash
$ touch devops-file.txt
$ ls -l devops-file.txt
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 devops-file.txt      # before

$ sudo chown tokyo devops-file.txt
$ ls -l devops-file.txt
-rw-rw-r-- 1 tokyo devops 0 Nov 27 16:37 devops-file.txt       # owner → tokyo

$ sudo chown berlin devops-file.txt
$ ls -l devops-file.txt
-rw-rw-r-- 1 berlin devops 0 Nov 27 16:37 devops-file.txt      # owner → berlin
```
📝 `chown user file` changes **only the owner**. The group stayed `devops`.

💡 **Interesting:** even after giving the file away, I (`devops`) could still write to it:
```bash
$ echo hi | tee -a devops-file.txt
hi
```
Why? The group is still `devops` and the group has `rw-`. **Changing the owner doesn't remove group access.** If you want to fully hand a file over, change both: `chown berlin:berlin`.

📸 Screenshot: `task2-chown.png`

---

## 3. Task 3: Basic chgrp

```bash
$ touch team-notes.txt
$ ls -l team-notes.txt
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 team-notes.txt         # before

$ sudo groupadd heist-team
$ sudo chgrp heist-team team-notes.txt
$ ls -l team-notes.txt
-rw-rw-r-- 1 devops heist-team 0 Nov 27 16:37 team-notes.txt     # after
```
📝 `chgrp group file` changes **only the group**. The owner stayed `devops`. Members of `heist-team` now get the **group** permissions (`rw-`).

📸 Screenshot: `task3-chgrp.png`

---

## 4. Task 4: Owner & Group Together

```bash
$ touch project-config.yaml
$ sudo chown professor:heist-team project-config.yaml
$ ls -l project-config.yaml
-rw-rw-r-- 1 professor heist-team 0 Nov 27 16:37 project-config.yaml

$ mkdir app-logs
$ sudo chown berlin:heist-team app-logs
$ ls -ld app-logs
drwxrwxr-x 2 berlin heist-team 4096 Nov 27 16:37 app-logs
```
📝 `owner:group` changes both in **one command**. It works the same on files and directories (`ls -ld` shows the directory itself).

**`chown` syntax cheat sheet:**
| Syntax | Changes |
|---|---|
| `chown tokyo file` | owner only |
| `chown tokyo:heist-team file` | owner + group |
| `chown :heist-team file` | group only (same as `chgrp`) |
| `chown tokyo: file` | owner → tokyo, group → tokyo's **primary** group |

📸 Screenshot: `task4-combined.png`

---

## 5. Task 5: Recursive Ownership

```bash
$ mkdir -p heist-project/vault heist-project/plans
$ touch heist-project/vault/gold.txt heist-project/plans/strategy.conf
$ ls -lR heist-project/                                   # before
heist-project/:
drwxrwxr-x 2 devops devops 4096 Nov 27 16:37 plans
drwxrwxr-x 2 devops devops 4096 Nov 27 16:37 vault

heist-project/plans:
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 strategy.conf

heist-project/vault:
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 gold.txt
```
```bash
$ sudo groupadd planners
$ sudo chown -R professor:planners heist-project/
$ ls -lR heist-project/                                   # after
heist-project/:
drwxrwxr-x 2 professor planners 4096 Nov 27 16:37 plans
drwxrwxr-x 2 professor planners 4096 Nov 27 16:37 vault

heist-project/plans:
-rw-rw-r-- 1 professor planners 0 Nov 27 16:37 strategy.conf

heist-project/vault:
-rw-rw-r-- 1 professor planners 0 Nov 27 16:37 gold.txt
```
📝 `-R` = **recursive**. It applies to the folder **and everything inside**: subfolders and files at every level. `ls -lR` lists recursively to prove it.

⚠️ `-R` is powerful. `sudo chown -R user /` or a typo like `sudo chown -R user / var/www` (note the space) can break the entire system. Always double-check the path.

📸 Screenshot: `task5-recursive.png`

---

## 6. Task 6: Practice Challenge

```bash
$ sudo groupadd vault-team
$ sudo groupadd tech-team
$ mkdir bank-heist
$ touch bank-heist/access-codes.txt bank-heist/blueprints.pdf bank-heist/escape-plan.txt
$ ls -l bank-heist/                                       # before
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 access-codes.txt
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 blueprints.pdf
-rw-rw-r-- 1 devops devops 0 Nov 27 16:37 escape-plan.txt

$ sudo chown tokyo:vault-team    bank-heist/access-codes.txt
$ sudo chown berlin:tech-team    bank-heist/blueprints.pdf
$ sudo chown nairobi:vault-team  bank-heist/escape-plan.txt
$ ls -l bank-heist/                                       # after
-rw-rw-r-- 1 tokyo   vault-team 0 Nov 27 16:37 access-codes.txt
-rw-rw-r-- 1 berlin  tech-team  0 Nov 27 16:37 blueprints.pdf
-rw-rw-r-- 1 nairobi vault-team 0 Nov 27 16:37 escape-plan.txt
```
📝 Each file in one directory can have a **different** owner and group. Ownership is per file, not per folder.

📸 Screenshot: `task6-bank-heist.png`

---

## 7. Errors & Edge Cases

```bash
# A normal user can't give a file away
$ chown tokyo mine.txt
chown: changing ownership of 'mine.txt': Operation not permitted

# A normal user can't switch to a group they're not a member of
$ chgrp heist-team mine.txt
chgrp: changing group of 'mine.txt': Operation not permitted

# The user/group must exist
$ sudo chown ghost mine.txt
chown: invalid user: ‘ghost’
$ sudo chgrp ghost-team mine.txt
chgrp: invalid group: ‘ghost-team’

# Group-only change using chown
$ sudo chown :heist-team mine.txt
$ ls -l mine.txt
-rw-rw-r-- 1 devops heist-team 0 Nov 27 16:37 mine.txt
```

| Error | Cause | Fix |
|---|---|---|
| `Operation not permitted` (chown) | Only root can change a file's owner | `sudo chown ...` |
| `Operation not permitted` (chgrp) | The owner can only `chgrp` to groups they belong to | Join the group, or use `sudo` |
| `invalid user` | User doesn't exist | `sudo useradd <user>` first |
| `invalid group` | Group doesn't exist | `sudo groupadd <group>` first |

💡 **Why can't normal users give files away?** Otherwise someone could create a huge file and "gift" it to another user to fill their disk quota, or plant files that look like someone else made them.

---

## 8. Summary: Ownership Changes

### Files & Directories Created
`devops-file.txt` · `team-notes.txt` · `project-config.yaml` · `app-logs/` · `heist-project/` (`vault/gold.txt`, `plans/strategy.conf`) · `bank-heist/` (`access-codes.txt`, `blueprints.pdf`, `escape-plan.txt`)

### Before → After
| Item | Before | After | Command |
|---|---|---|---|
| `devops-file.txt` | `devops:devops` | `tokyo:devops` → `berlin:devops` | `chown tokyo` / `chown berlin` |
| `team-notes.txt` | `devops:devops` | `devops:heist-team` | `chgrp heist-team` |
| `project-config.yaml` | `devops:devops` | `professor:heist-team` | `chown professor:heist-team` |
| `app-logs/` | `devops:devops` | `berlin:heist-team` | `chown berlin:heist-team` |
| `heist-project/` (+ all inside) | `devops:devops` | `professor:planners` | `chown -R professor:planners` |
| `bank-heist/access-codes.txt` | `devops:devops` | `tokyo:vault-team` | `chown tokyo:vault-team` |
| `bank-heist/blueprints.pdf` | `devops:devops` | `berlin:tech-team` | `chown berlin:tech-team` |
| `bank-heist/escape-plan.txt` | `devops:devops` | `nairobi:vault-team` | `chown nairobi:vault-team` |

💡 `stat -c '%U:%G %n' *` prints `owner:group name` for quick checks.

---

## 9. Commands Used

| Purpose | Command |
|---|---|
| View ownership | `ls -l file` · `ls -ld dir` · `ls -lR dir` |
| Quick owner:group | `stat -c '%U:%G %n' file` |
| Create group | `sudo groupadd heist-team` |
| Change owner | `sudo chown tokyo file` |
| Change group | `sudo chgrp heist-team file` · `sudo chown :heist-team file` |
| Change both | `sudo chown professor:heist-team file` |
| Recursive | `sudo chown -R professor:planners dir/` |

---

## 10. What I Learned

1. **Ownership decides *which* permission set applies.** The owner uses the 1st `rwx`, group members the 2nd, everyone else the 3rd. `chmod` sets the rules, and `chown`/`chgrp` decide who the rules apply to.
2. **Only root can change a file's owner.** A normal owner can change the group, but only to a group they belong to. Changing just the owner doesn't remove access through the group.
3. **`-R` changes everything below a directory.** It's perfect for handing an app folder to a service account (`chown -R www-data:www-data /var/www/app`), but one wrong path can break a whole system.

**DevOps relevance:** web servers need their files owned by `www-data`/`nginx`, Docker bind mounts fail when the container's UID doesn't match the host files, CI/CD artifacts created as root break later jobs, and log directories must be owned by the service that writes to them.

---

## 11. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. Difference between owner and group?**
The owner is one user and the group is a set of users. Each has its own `rwx` set. New files get the creator as owner and the creator's primary group.

**Q2. How do you change both owner and group in one command?**
`sudo chown user:group file`

**Q3. How do you change ownership of a directory and everything in it?**
`sudo chown -R user:group dir/`

**Q4. `chown :group file` vs `chgrp group file`?**
They do the same thing: both change only the group.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. Why does a normal user get "Operation not permitted" with `chown`?**
Only root (or a process with `CAP_CHOWN`) can change a file's owner. This prevents users from giving files away to dodge quotas or fake who created something.

**Q6. Can a file's owner change its group?**
Yes, but only to a group the owner is a member of. Otherwise you need `sudo`.

**Q7. `chown` vs `chmod`?**
`chown` changes **who** owns the file (user/group). `chmod` changes **what** they can do (`rwx`).

**Q8. What does `chown user: file` (trailing colon) do?**
It sets the owner to `user` and the group to that user's primary group.

**Q9. Nginx returns 403 Forbidden for files in `/var/www/app`. What do you check?**
Ownership and permissions: `ls -l` on the files **and** every parent directory (each needs `x`), the user nginx runs as (`ps -o user= -C nginx`), and fix with something like `sudo chown -R www-data:www-data /var/www/app` plus 755 dirs / 644 files.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. A Docker container can't write to a bind-mounted folder. Why?**
The container process runs as a UID (e.g. 1000 or 101) that doesn't own the host folder. Linux checks numeric UIDs, not names. Fix: `chown` the host folder to that UID/GID, or run the container with `--user $(id -u):$(id -g)`.

**Q11. After a CI job ran as root, the next job (non-root) fails with "Permission denied" on the workspace. Why?**
The first job created files owned by root. Fix: run builds as a non-root user, or `chown -R` the workspace back before/after the job.

**Q12. What does `ls -l` show if a file's owner was deleted?**
A **number** (the UID) instead of a name, because the user is gone but the file still stores its UID. Clean up with `find / -nouser` / `-nogroup`.

**Q13. Does `chown -R` follow symbolic links?**
By default it changes the link itself, not the target, and doesn't traverse symlinked directories. `-L` follows all symlinks, `-H` follows only those given on the command line. Following links can accidentally change files outside the intended tree.

**Q14. Why might `chown` clear setuid/setgid bits?**
For security, changing ownership of an executable clears its setuid/setgid bits, so a non-privileged program can't suddenly become a root-owned setuid binary.

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

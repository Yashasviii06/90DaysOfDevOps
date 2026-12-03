# Day 09 – Linux User & Group Management Challenge

> **Goal:** Create users and groups, assign memberships, and build shared team directories where the right people (and only the right people) can work together.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 |
| **Users** | `tokyo`, `berlin`, `professor`, `nairobi` |
| **Groups** | `developers`, `admins`, `project-team` |
| **Shared dirs** | `/opt/dev-project`, `/opt/team-workspace` |

<!-- Replace the outputs with your own and add your screenshots. UID/GID numbers will differ on your machine (usually 1001, 1002, ...). -->

---

## 📑 Contents
1. [Core Concepts](#1-core-concepts)
2. [Task 1: Create Users](#2-task-1-create-users)
3. [Task 2: Create Groups](#3-task-2-create-groups)
4. [Task 3: Assign to Groups](#4-task-3-assign-to-groups)
5. [Task 4: Shared Directory](#5-task-4-shared-directory)
6. [Task 5: Team Workspace](#6-task-5-team-workspace)
7. [Summary](#7-summary)
8. [Commands Used](#8-commands-used)
9. [What I Learned](#9-what-i-learned)
10. [Troubleshooting & Cleanup](#10-troubleshooting--cleanup)
11. [Interview Questions](#11-interview-questions)

---

## 1. Core Concepts

| Term | Meaning |
|---|---|
| **User** | An account with a unique **UID** (user ID). Each person or service gets its own |
| **Group** | A collection of users with a **GID**. Permissions given to a group apply to all its members |
| **Primary group** | Every user has one (Ubuntu creates a group with the same name). New files get this group by default |
| **Secondary groups** | Extra groups a user belongs to (`developers`, `admins`, ...) |
| **root** | UID 0, the superuser. `sudo` lets permitted users act as root |

**Where Linux stores this:**

| File | Contains |
|---|---|
| `/etc/passwd` | One line per user: name, UID, GID, home, shell |
| `/etc/shadow` | Hashed passwords (root-only) |
| `/etc/group` | One line per group: name, GID, members |

**Why it matters in DevOps:** Least-privilege access, separate service accounts (`nginx`, `jenkins`, `docker`), shared deploy folders, and auditing who did what.

---

## 2. Task 1: Create Users

```bash
sudo useradd -m -s /bin/bash tokyo
sudo useradd -m -s /bin/bash berlin
sudo useradd -m -s /bin/bash professor

sudo passwd tokyo          # prompts for a new password (repeat for each user)
```
| Flag | Meaning |
|---|---|
| `-m` | Create the home directory `/home/<user>` |
| `-s /bin/bash` | Login shell (the default can be `/bin/sh`) |

💡 For scripts, passwords can be set non-interactively with `echo 'user:password' | sudo chpasswd`. Never commit real passwords to Git.

**Verify: `/etc/passwd`**
```bash
$ tail -n 3 /etc/passwd
tokyo:x:30033:30033::/home/tokyo:/bin/bash
berlin:x:30034:30034::/home/berlin:/bin/bash
professor:x:30035:30035::/home/professor:/bin/bash
```
| Field | `tokyo:x:30033:30033::/home/tokyo:/bin/bash` |
|---|---|
| 1 | username → `tokyo` |
| 2 | `x` = password is stored in `/etc/shadow` |
| 3 | UID → `30033` |
| 4 | primary GID → `30033` |
| 5 | comment / full name (empty) |
| 6 | home directory |
| 7 | login shell |

**Verify: `/home`**
```bash
$ ls -l /home
drwxr-x--- 2 berlin    berlin    4096 Nov 27 13:55 berlin
drwxr-x--- 2 professor professor 4096 Nov 27 13:55 professor
drwxr-x--- 2 tokyo     tokyo     4096 Nov 27 13:55 tokyo
```
📝 Each home is owned by its user, and `drwxr-x---` means other users can't look inside.

**Verify: password set**
```bash
$ sudo passwd -S tokyo
tokyo P 2026-11-27 0 99999 7 -1
```
📝 `P` = usable password set (`L` = locked, `NP` = no password).

📸 Screenshot: `task1-users.png`

---

## 3. Task 2: Create Groups

```bash
sudo groupadd developers
sudo groupadd admins
```
**Verify: `/etc/group`**
```bash
$ tail -n 2 /etc/group
developers:x:30036:
admins:x:30037:
```
📝 Format: `name:password:GID:members`. The members list is empty for now.

📸 Screenshot: `task2-groups.png`

---

## 4. Task 3: Assign to Groups

```bash
sudo usermod -aG developers tokyo
sudo usermod -aG developers,admins berlin
sudo usermod -aG admins professor
```
| Flag | Meaning |
|---|---|
| `-a` | **Append**: keep existing groups |
| `-G` | Supplementary group(s), comma-separated, no spaces |

⚠️ `usermod -G admins berlin` **without `-a`** would *replace* all of berlin's secondary groups, removing `developers`. Always use `-aG`.

**Verify membership**
```bash
$ groups tokyo berlin professor
tokyo : tokyo developers
berlin : berlin developers admins
professor : professor admins

$ id berlin
uid=30034(berlin) gid=30034(berlin) groups=30034(berlin),30036(developers),30037(admins)

$ getent group developers admins
developers:x:30036:tokyo,berlin
admins:x:30037:berlin,professor
```
📝 `groups` = quick view, `id` = numeric IDs + primary group, `getent group` = the group's point of view (who's inside).

📸 Screenshot: `task3-membership.png`

---

## 5. Task 4: Shared Directory

```bash
sudo mkdir -p /opt/dev-project
sudo chgrp developers /opt/dev-project
sudo chmod 775 /opt/dev-project
```
```bash
$ ls -ld /opt/dev-project
drwxrwxr-x 2 root developers 4096 Nov 27 13:55 /opt/dev-project
```
| Part | Meaning |
|---|---|
| `rwx` (owner: root) | full access |
| `rwx` (group: developers) | members can create, edit, delete files ✅ |
| `r-x` (others) | can only list and enter, **no writing** |

**Test file creation**
```bash
$ sudo -u tokyo touch /opt/dev-project/tokyo-file.txt
$ sudo -u berlin bash -c 'echo "hello from berlin" > /opt/dev-project/berlin-file.txt'
$ sudo -u professor touch /opt/dev-project/professor-file.txt
touch: cannot touch '/opt/dev-project/professor-file.txt': Permission denied

$ ls -l /opt/dev-project
-rw-rw-r-- 1 berlin berlin 18 Nov 27 13:55 berlin-file.txt
-rw-rw-r-- 1 tokyo  tokyo   0 Nov 27 13:55 tokyo-file.txt
```
✅ `tokyo` and `berlin` (developers) can write.
✅ `professor` (not a developer) is **denied**, which proves the permissions work.
📝 `sudo -u <user> <command>` runs a command as another user, a great way to test access.

### Bonus: setgid so files inherit the group
Notice that the files above belong to the users' **personal** groups (`tokyo tokyo`), not `developers`. In a real team folder, that causes "I can't edit my teammate's file" problems.
```bash
$ sudo chmod 2775 /opt/dev-project
$ ls -ld /opt/dev-project
drwxrwsr-x 2 root developers 4096 Nov 27 13:55 /opt/dev-project

$ sudo -u tokyo touch /opt/dev-project/after-setgid.txt
$ ls -l /opt/dev-project
-rw-rw-r-- 1 tokyo  developers  0 Nov 27 13:55 after-setgid.txt
-rw-rw-r-- 1 berlin berlin     18 Nov 27 13:55 berlin-file.txt
-rw-rw-r-- 1 tokyo  tokyo       0 Nov 27 13:55 tokyo-file.txt
```
📝 The `s` in `rwxrwsr-x` is the **setgid** bit (the leading `2` in `2775`). New files now inherit the directory's group (`developers`), so the whole team shares them.

📸 Screenshot: `task4-shared-dir.png`

---

## 6. Task 5: Team Workspace

```bash
sudo useradd -m -s /bin/bash nairobi
sudo passwd nairobi
sudo groupadd project-team
sudo usermod -aG project-team nairobi
sudo usermod -aG project-team tokyo
sudo mkdir -p /opt/team-workspace
sudo chgrp project-team /opt/team-workspace
sudo chmod 775 /opt/team-workspace
```
**Verify**
```bash
$ getent group project-team
project-team:x:30039:nairobi,tokyo

$ ls -ld /opt/team-workspace
drwxrwxr-x 2 root project-team 4096 Nov 27 13:55 /opt/team-workspace

$ sudo -u nairobi touch /opt/team-workspace/nairobi-file.txt
$ sudo -u tokyo   touch /opt/team-workspace/tokyo-file.txt
$ sudo -u berlin  touch /opt/team-workspace/berlin-file.txt
touch: cannot touch '/opt/team-workspace/berlin-file.txt': Permission denied

$ ls -l /opt/team-workspace
-rw-rw-r-- 1 nairobi nairobi 0 Nov 27 13:55 nairobi-file.txt
-rw-rw-r-- 1 tokyo   tokyo   0 Nov 27 13:55 tokyo-file.txt

$ id tokyo
uid=30033(tokyo) gid=30033(tokyo) groups=30033(tokyo),30036(developers),30039(project-team)
```
✅ `nairobi` and `tokyo` can write. `berlin` (not in `project-team`) is denied.
📝 `tokyo` is now in **two** teams, which is exactly how real people work across projects.

📸 Screenshot: `task5-team-workspace.png`

---

## 7. Summary

### Users & Groups Created
- **Users:** tokyo, berlin, professor, nairobi
- **Groups:** developers, admins, project-team

### Group Assignments
| User | developers | admins | project-team |
|---|:-:|:-:|:-:|
| tokyo | ✅ | | ✅ |
| berlin | ✅ | ✅ | |
| professor | | ✅ | |
| nairobi | | | ✅ |

### Directories Created
| Directory | Owner | Group | Permissions | Who can write |
|---|---|---|---|---|
| `/opt/dev-project` | root | developers | `2775` (`drwxrwsr-x`) | tokyo, berlin |
| `/opt/team-workspace` | root | project-team | `775` (`drwxrwxr-x`) | nairobi, tokyo |

---

## 8. Commands Used

| Purpose | Command |
|---|---|
| Create user + home + shell | `sudo useradd -m -s /bin/bash <user>` |
| Set password | `sudo passwd <user>` |
| Password status | `sudo passwd -S <user>` |
| Create group | `sudo groupadd <group>` |
| Add user to group(s) | `sudo usermod -aG <g1>,<g2> <user>` |
| Check membership | `groups <user>` · `id <user>` · `getent group <group>` |
| View user/group DB | `tail /etc/passwd` · `tail /etc/group` |
| Create directory | `sudo mkdir -p /opt/<dir>` |
| Change group owner | `sudo chgrp <group> <dir>` |
| Set permissions | `sudo chmod 775 <dir>` (or `2775` with setgid) |
| Check directory | `ls -ld <dir>` |
| Test as another user | `sudo -u <user> touch <dir>/file` |

---

## 9. What I Learned

1. **Groups scale access.** Give permissions to a *group*, then add or remove people. There's no need to touch file permissions every time someone joins or leaves.
2. **`-aG`, never just `-G`.** Without `-a`, `usermod` silently removes a user from their other groups, which is a classic production mistake.
3. **Test the "deny" case, not just the "allow" case.** `sudo -u professor touch ...` failing proved the setup is correct. The **setgid** bit (`2775`) keeps team folders consistent by making new files inherit the group.

**Real-world DevOps use:** service accounts (`jenkins`, `nginx`) with only the access they need, a shared `/opt/app` deploy folder for the `deploy` group, giving `sudo` only to the `admins`/`sudo` group, and removing access instantly when someone leaves (`gpasswd -d user group` or `userdel`).

---

## 10. Troubleshooting & Cleanup

| Problem | Check | Fix |
|---|---|---|
| `Permission denied` running commands | Am I root? | Use `sudo` |
| User can't write to shared dir | `groups <user>` · `ls -ld <dir>` | Add to the group, make sure the group has `w` |
| Added to group but still denied (in an open shell) | `id` in that shell | Group changes apply at **next login**: log out/in or `newgrp <group>` |
| Teammates can't edit each other's files | `ls -l` shows personal groups | `chmod g+s <dir>` (setgid) + `chgrp -R <group> <dir>` |
| `useradd: user already exists` | `getent passwd <user>` | Use a different name or `userdel` first |

**Cleanup (optional):**
```bash
sudo userdel -r tokyo        # -r also removes the home directory
sudo groupdel developers
sudo rm -r /opt/dev-project
```

---

## 11. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. How do you create a user with a home directory?**
`sudo useradd -m <user>` (add `-s /bin/bash` for a bash shell), then `sudo passwd <user>`.

**Q2. Where are users, groups, and passwords stored?**
`/etc/passwd` (users), `/etc/group` (groups), `/etc/shadow` (hashed passwords, root-only).

**Q3. How do you check which groups a user belongs to?**
`groups <user>` or `id <user>`.

**Q4. What does `chmod 775` mean on a directory?**
Owner `rwx`, group `rwx`, others `r-x`. The group can create and delete files, others can only read and enter.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. `useradd` vs `adduser`?**
`useradd` is the low-level tool, and you pass flags (`-m`, `-s`). `adduser` (Debian/Ubuntu) is an interactive wrapper that creates the home, asks for a password, and applies defaults.

**Q6. Why `usermod -aG` instead of `usermod -G`?**
`-G` alone **replaces** the user's supplementary groups. `-a` appends, so existing memberships are kept.

**Q7. Primary vs secondary group?**
The primary group (in `/etc/passwd`) is assigned to new files the user creates. Secondary groups grant extra access. A user has one primary group and can have many secondary ones.

**Q8. A user was added to a group but still gets "Permission denied". Why?**
Group membership is read at login. Existing sessions don't see it, so log out/in, use `newgrp <group>`, or start a new `sudo -u` session.

**Q9. `chown` vs `chgrp`?**
`chown user:group file` changes the owner (and optionally the group). `chgrp group file` changes only the group.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. What is the setgid bit on a directory, and why use it?**
`chmod g+s dir` (or `2775`): new files inherit the directory's group instead of the creator's primary group. It's essential for shared team folders.

**Q11. What is the sticky bit, and how is it different?**
`chmod +t dir` (`1777`, like `/tmp`): anyone can write, but users can delete only their own files. Setgid controls **group inheritance**, the sticky bit controls **who can delete**.

**Q12. How do you give a user sudo rights safely?**
Add them to the `sudo` group (Ubuntu) or `wheel` (RHEL): `usermod -aG sudo <user>`. For fine-grained rules, use `visudo` / a file in `/etc/sudoers.d/`. Never edit `/etc/sudoers` directly without `visudo`.

**Q13. An employee leaves. How do you remove their access?**
Lock first (`usermod -L user` or `passwd -l user`) and expire the account (`chage -E 0 user`). Remove their SSH keys and group memberships (`gpasswd -d user group`). Archive their data, then `userdel -r user` when approved.

**Q14. How would you create a service account for an app?**
`sudo useradd -r -s /usr/sbin/nologin -d /opt/myapp myapp`: `-r` = system account, and `nologin` = no interactive login. Run the app as that user with least privilege.

**Q15. New files show `-rw-rw-r--` on one system and `-rw-r--r--` on another. Why?**
`umask`. It subtracts permissions from the default (`666` files / `777` dirs). `umask 002` → `664`, `umask 022` → `644`. Check it with `umask`.

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

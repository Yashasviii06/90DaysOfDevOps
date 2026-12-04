# Day 10 – File Permissions & File Operations Challenge

> **Goal:** Create and read files with `touch`, `cat`, `echo`, and `vim`, then control **who can read, write, and execute** them with `chmod`, and see exactly what breaks when permissions are missing.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 |
| **Working folder** | `~/day10` |
| **User** | a normal (non-root) user. Root bypasses most permission checks, so tests must run as a regular user |

<!-- Replace usernames, dates, and outputs with your own, and add your screenshots. -->

---

## 📑 Contents
1. [Permissions in 60 Seconds](#1-permissions-in-60-seconds)
2. [Task 1: Create Files](#2-task-1-create-files)
3. [Task 2: Read Files](#3-task-2-read-files)
4. [Task 3: Understand Permissions](#4-task-3-understand-permissions)
5. [Task 4: Modify Permissions](#5-task-4-modify-permissions)
6. [Task 5: Test Permissions (Errors)](#6-task-5-test-permissions-errors)
7. [Summary: Files & Permission Changes](#7-summary-files--permission-changes)
8. [Commands Used](#8-commands-used)
9. [What I Learned](#9-what-i-learned)
10. [Interview Questions](#10-interview-questions)

---

## 1. Permissions in 60 Seconds

```
-  rw-  rw-  r--
│   │    │    └── others  (everyone else)
│   │    └─────── group   (members of the file's group)
│   └──────────── owner   (the user who owns it)
└──────────────── type:  - file · d directory · l link
```

| Letter | Value | On a **file** | On a **directory** |
|---|---|---|---|
| `r` | 4 | read the content | list the names inside (`ls`) |
| `w` | 2 | change the content | create / delete / rename files inside |
| `x` | 1 | run it as a program | enter it (`cd`) and access files inside |

**Octal = add the values per group:** `rwx` = 4+2+1 = **7** · `rw-` = **6** · `r-x` = **5** · `r--` = **4** · `---` = **0**

| Common | Symbolic | Typical use |
|---|---|---|
| `755` | `rwxr-xr-x` | scripts, directories |
| `644` | `rw-r--r--` | normal files |
| `640` | `rw-r-----` | files hidden from "others" |
| `600` | `rw-------` | secrets, SSH keys |
| `444` | `r--r--r--` | read-only for everyone |

---

## 2. Task 1: Create Files

```bash
mkdir -p ~/day10 && cd ~/day10

# 1. Empty file
touch devops.txt

# 2. File with content
echo "Day 10 - File permissions practice" > notes.txt
echo "r=4 w=2 x=1" >> notes.txt
echo "owner | group | others" >> notes.txt

# 3. Script with vim
vim script.sh
```
**Inside vim:** press `i` (insert mode) → type `echo "Hello DevOps"` → press `Esc` → type `:wq` → `Enter` (write + quit).

**Verify**
```bash
$ ls -l
total 8
-rw-rw-r-- 1 devops devops  0 Nov 27 14:03 devops.txt
-rw-rw-r-- 1 devops devops 70 Nov 27 14:03 notes.txt
-rw-rw-r-- 1 devops devops 20 Nov 27 14:03 script.sh
```
📝 `devops.txt` is 0 bytes (empty), and the others have content. All three start as `rw-rw-r--` (664). Note that `script.sh` is **not** executable yet.

📸 Screenshot: `task1-create.png`

---

## 3. Task 2: Read Files

```bash
$ cat notes.txt
Day 10 - File permissions practice
r=4 w=2 x=1
owner | group | others
```

```bash
$ vim -R script.sh        # or: view script.sh
```
📝 `-R` = **read-only mode**. Vim shows `[readonly]`, and trying `:w` gives `E45: 'readonly' option is set (add ! to override)`. Quit with `:q`.

```bash
$ head -n 5 /etc/passwd
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
bin:x:2:2:bin:/bin:/usr/sbin/nologin
sys:x:3:3:sys:/dev:/usr/sbin/nologin
sync:x:4:65534:sync:/bin:/bin/sync
```
📝 The first lines are **system accounts** (low UIDs, `nologin` shells).

```bash
$ tail -n 5 /etc/passwd
tokyo:x:1001:1001::/home/tokyo:/bin/bash
berlin:x:1002:1002::/home/berlin:/bin/bash
professor:x:1003:1003::/home/professor:/bin/bash
nairobi:x:1004:1004::/home/nairobi:/bin/bash
devops:x:1005:1005::/home/devops:/bin/bash
```
📝 The last lines are the **human users** I created on Day 09 (UID 1000+).

📸 Screenshot: `task2-read.png`

---

## 4. Task 3: Understand Permissions

```bash
$ ls -l devops.txt notes.txt script.sh
-rw-rw-r-- 1 devops devops  0 Nov 27 14:03 devops.txt
-rw-rw-r-- 1 devops devops 70 Nov 27 14:03 notes.txt
-rw-rw-r-- 1 devops devops 20 Nov 27 14:03 script.sh

$ stat -c '%A %a %n' devops.txt notes.txt script.sh
-rw-rw-r-- 664 devops.txt
-rw-rw-r-- 664 notes.txt
-rw-rw-r-- 664 script.sh
```
📝 `stat -c '%A %a %n'` prints the symbolic form, the **octal number**, and the name, which saves working out the math.

**Answer: current permissions = `664` for all three**

| Who | Read | Write | Execute |
|---|:-:|:-:|:-:|
| Owner (`devops`) | ✅ | ✅ | ❌ |
| Group (`devops`) | ✅ | ✅ | ❌ |
| Others | ✅ | ❌ | ❌ |

**Why 664?** New files start from `666` (no one gets execute by default), and the **umask** removes bits:
```bash
$ umask
0002
```
`666 − 002 = 664`. Directories start from `777`, so `777 − 002 = 775`. (On many servers `umask` is `022` → files `644`, directories `755`.)

---

## 5. Task 4: Modify Permissions

### 4.1 Make `script.sh` executable
```bash
$ ./script.sh
bash: ./script.sh: Permission denied         # before

$ chmod +x script.sh
$ ls -l script.sh
-rwxrwxr-x 1 devops devops 20 Nov 27 14:03 script.sh

$ ./script.sh
Hello DevOps                                 # after ✅
```
📝 `+x` adds execute for owner, group, and others (`664` → `775`). `chmod u+x` would add it for the owner only.

### 4.2 Make `devops.txt` read-only (remove write for all)
```bash
$ chmod a-w devops.txt          # same as: chmod -w devops.txt  or  chmod 444 devops.txt
$ ls -l devops.txt
-r--r--r-- 1 devops devops 0 Nov 27 14:03 devops.txt
```
📝 `a` = all (u+g+o), and `-w` removes write. `664` → `444`.

### 4.3 Set `notes.txt` to `640`
```bash
$ chmod 640 notes.txt
$ ls -l notes.txt
-rw-r----- 1 devops devops 70 Nov 27 14:03 notes.txt
```
📝 Owner `rw-` (6), group `r--` (4), others `---` (0). Others can't even read it now.

### 4.4 Create `project/` with `755`
```bash
$ mkdir project
$ chmod 755 project             # or in one step: mkdir -m 755 project
$ ls -ld project
drwxr-xr-x 2 devops devops 4096 Nov 27 14:03 project
```
📝 `-d` shows the directory **itself**, not its contents. Everyone can enter and list it, but only the owner can create files inside.

📸 Screenshot: `task4-chmod.png`

---

## 6. Task 5: Test Permissions (Errors)

### 5.1 Writing to a read-only file
```bash
$ echo "test" > devops.txt
bash: devops.txt: Permission denied
$ echo "test" >> devops.txt
bash: devops.txt: Permission denied
```
In vim:
```
E45: 'readonly' option is set (add ! to override)
```
📝 Both overwrite (`>`) and append (`>>`) are blocked. Vim warns too. As the **owner**, `:w!` can still force it, because the owner is allowed to change permissions.

### 5.2 Executing a file without execute permission
```bash
$ chmod -x script.sh
$ ./script.sh
bash: ./script.sh: Permission denied

$ bash script.sh
Hello DevOps
```
📝 `./script.sh` asks the kernel to **execute** the file, which needs `x`. `bash script.sh` runs **bash** (which is executable) and only **reads** the script, so `r` is enough.

### 5.3 Bonus: reading a file with no permissions
```bash
$ chmod 000 notes.txt
$ cat notes.txt
cat: notes.txt: Permission denied
$ chmod 640 notes.txt            # restore
```

### 5.4 Bonus: a directory without `x`
```bash
$ chmod 644 project
$ cd project
bash: cd: project: Permission denied
$ chmod 755 project              # restore
```
📝 On directories, **`x` means "can enter"**. Without it, `cd` fails even though `r` is present.

### 5.5 Bonus: root ignores read-only
```bash
$ sudo bash -c 'echo "root wrote this" >> devops.txt'
$ cat devops.txt
root wrote this
$ ls -l devops.txt
-r--r--r-- 1 devops devops 16 Nov 27 14:03 devops.txt
```
📝 Root **bypasses** read/write permission checks. That's why permission tests must be done as a normal user, and why everyday work shouldn't happen as root.

### Error messages documented
| Action | Error |
|---|---|
| Write to read-only file | `bash: devops.txt: Permission denied` |
| Save in vim (read-only) | `E45: 'readonly' option is set (add ! to override)` |
| Run without `x` | `bash: ./script.sh: Permission denied` |
| Read with no `r` | `cat: notes.txt: Permission denied` |
| Enter directory with no `x` | `bash: cd: project: Permission denied` |

📸 Screenshot: `task5-errors.png`

---

## 7. Summary: Files & Permission Changes

### Files Created
| Name | Type | Created with |
|---|---|---|
| `devops.txt` | empty file | `touch` |
| `notes.txt` | text file | `echo` + `>` / `>>` |
| `script.sh` | shell script | `vim` |
| `project/` | directory | `mkdir` |

### Permission Changes (before → after)
| File | Before | Command | After | Effect |
|---|---|---|---|---|
| `script.sh` | `-rw-rw-r--` (664) | `chmod +x` | `-rwxrwxr-x` (775) | can run with `./` |
| `devops.txt` | `-rw-rw-r--` (664) | `chmod a-w` | `-r--r--r--` (444) | nobody can write |
| `notes.txt` | `-rw-rw-r--` (664) | `chmod 640` | `-rw-r-----` (640) | others can't read |
| `project/` | `drwxrwxr-x` (775) | `chmod 755` | `drwxr-xr-x` (755) | only owner can add files |

---

## 8. Commands Used

| Purpose | Command |
|---|---|
| Empty file | `touch devops.txt` |
| File with content | `echo "text" > notes.txt` · `cat > notes.txt` (Ctrl+D to save) |
| Edit in vim | `vim script.sh` → `i` → type → `Esc` → `:wq` |
| Read-only vim | `vim -R script.sh` / `view script.sh` |
| Read | `cat` · `head -n 5` · `tail -n 5` |
| Show permissions | `ls -l` · `ls -ld dir` · `stat -c '%A %a %n' file` |
| Default mask | `umask` |
| Add execute | `chmod +x script.sh` |
| Remove write for all | `chmod a-w devops.txt` |
| Exact permissions | `chmod 640 notes.txt` · `chmod 755 project` |
| Run script | `./script.sh` (needs `x`) · `bash script.sh` (needs `r`) |

**vim survival kit:** `i` insert · `Esc` normal mode · `:w` save · `:q` quit · `:wq` save+quit · `:q!` quit without saving

---

## 9. What I Learned

1. **Permissions are three sets of `rwx`** (owner, group, others), and the octal form is just addition: `r=4, w=2, x=1`, so `640` = `rw-` / `r--` / `---`.
2. **`x` means different things.** On a file it means "can run". On a directory it means "can enter". `./script.sh` needs `x`, but `bash script.sh` only needs `r`.
3. **Defaults come from `umask`, and root ignores the rules.** New files were `664` because of `umask 002`, and root could write to a `444` file. Always test permissions as a normal user.

**DevOps relevance:** `chmod +x` on deploy scripts, `600` on SSH keys and `.env` secrets (Day 08's `chmod 400`), `755` on web directories, and "Permission denied" being one of the most common CI/CD failures.

---

## 10. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. What does `chmod 755 file` mean?**
Owner `rwx` (7), group `r-x` (5), others `r-x` (5).

**Q2. How do you make a script executable?**
`chmod +x script.sh` (or `chmod u+x` for the owner only), then run it with `./script.sh`.

**Q3. What do `r`, `w`, `x` mean on a directory?**
`r` = list names, `w` = create/delete/rename entries, `x` = enter and access items inside.

**Q4. Symbolic vs numeric `chmod`?**
Symbolic changes specific bits relative to the current ones (`u+x`, `g-w`, `a=r`). Numeric sets all bits at once (`640`).

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. Why are new files `644`/`664` and not `777`?**
Files start from `666` (execute is never on by default) and directories from `777`, then the **umask** is removed: `umask 022` → 644/755, `umask 002` → 664/775.

**Q6. `./script.sh` says Permission denied, but `bash script.sh` works. Why?**
`./` needs the execute bit. `bash script.sh` executes `/bin/bash` and only reads the file.

**Q7. Can you delete a read-only file?**
Yes, if you have write + execute permission on the **directory**. Deleting changes the directory, not the file. (`rm` asks for confirmation on write-protected files.)

**Q8. What permissions should an SSH private key have?**
`600` or `400`. SSH refuses keys that group/others can read.

**Q9. What does `chmod -R 755 dir` do, and what's the risk?**
It applies `755` recursively to everything inside, which makes every **file** executable too. Better: `find dir -type d -exec chmod 755 {} +` and `find dir -type f -exec chmod 644 {} +`.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. A CI pipeline fails with `./deploy.sh: Permission denied`. How do you fix it permanently?**
Add the execute bit **in Git**: `git update-index --chmod=+x deploy.sh` (or `chmod +x` locally and commit). Git tracks the execute bit, so the fix travels with the repo.

**Q11. Why is `chmod 777` a bad fix for permission errors?**
It gives everyone write and execute, so any user or compromised process can modify or replace the file. Fix ownership (`chown`) or group access instead.

**Q12. Root wrote to a `444` file. Is that a bug?**
No. Root bypasses DAC read/write checks (it still needs at least one `x` bit to execute). That's why least privilege and not working as root matter.

**Q13. A user has `rw` on a file but still gets "Permission denied". What else could it be?**
A parent directory missing `x`, the file being owned by a different user/group than expected, an immutable attribute (`lsattr`, `chattr +i`), ACLs (`getfacl`), a read-only mount, or SELinux/AppArmor.

**Q14. What's the difference between `chmod a-w` and `chmod 444`?**
`a-w` only removes write and keeps any existing `x`. `444` sets exactly `r--r--r--`, removing `x` too.

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

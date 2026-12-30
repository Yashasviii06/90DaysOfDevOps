# Day 16 – Shell Scripting Basics

> **Goal:** Write my first Bash scripts: shebang, variables, `echo`, `read`, and `if`/`elif`/`else`, then combine them into a small, real server check.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 |
| **Shell** | GNU Bash 5.2 |
| **Scripts** | `hello.sh` · `variables.sh` · `greet.sh` · `check_number.sh` · `file_check.sh` · `server_check.sh` (+ `no_shebang.sh` experiment) |

<!-- All outputs below are from actually running the scripts. Your username/paths may differ. -->

---

## 📑 Contents
1. [Task 1: First Script & the Shebang](#1-task-1-first-script--the-shebang)
2. [Task 2: Variables & Quotes](#2-task-2-variables--quotes)
3. [Task 3: User Input with read](#3-task-3-user-input-with-read)
4. [Task 4: If-Else Conditions](#4-task-4-if-else-conditions)
5. [Task 5: Combine It All, server_check.sh](#5-task-5-combine-it-all-server_checksh)
6. [Cheat Sheet: Tests & Operators](#6-cheat-sheet-tests--operators)
7. [Common Mistakes](#7-common-mistakes)
8. [What I Learned](#8-what-i-learned)
9. [Interview Questions](#9-interview-questions)

---

## 1. Task 1: First Script & the Shebang

**`hello.sh`**
```bash
#!/bin/bash
# hello.sh - my first shell script

echo "Hello, DevOps!"
```
```bash
$ chmod +x hello.sh
$ ./hello.sh
Hello, DevOps!
```
📝 `chmod +x` adds the execute bit (Day 10). Without it, `./hello.sh` fails with `Permission denied`.

### What is the shebang?
`#!/bin/bash` is the **first line** of a script. `#!` ("sha-bang") tells the kernel **which interpreter** should run the file. Here that's `/bin/bash`. Other examples: `#!/usr/bin/env python3`, `#!/bin/sh`.

### What happens if I remove it? (tested)
**`no_shebang.sh`**: no shebang, and it uses Bash-only `[[ ]]` syntax:
```bash
# no_shebang.sh - no shebang, uses bash-only [[ ]] syntax
name="DevOps"
if [[ $name == Dev* ]]; then
    echo "Matched: $name"
fi
```
```bash
$ ./no_shebang.sh
Matched: DevOps                      # worked, because my current shell (bash) ran it

$ sh no_shebang.sh
no_shebang.sh: 3: [[: not found      # broke under sh (dash on Ubuntu)
```
📝 **Without a shebang, the script runs in *whatever* shell happens to start it.** From an interactive Bash it may work by luck, but under `sh` (dash), cron, CI runners, or other shells, Bash-specific syntax (`[[ ]]`, arrays, `==`) breaks. **The shebang makes the script predictable everywhere.**

---

## 2. Task 2: Variables & Quotes

**`variables.sh`**
```bash
#!/bin/bash
# variables.sh - variables, and single vs double quotes

NAME="Yashasvi"
ROLE="DevOps Engineer"

echo "Hello, I am $NAME and I am a $ROLE"

echo "Double quotes: $NAME"     # variable is expanded
echo 'Single quotes: $NAME'     # printed literally
```
```bash
$ ./variables.sh
Hello, I am Yashasvi and I am a DevOps Engineer
Double quotes: Yashasvi
Single quotes: $NAME
```

| Rule | Example |
|---|---|
| **No spaces** around `=` | `NAME="x"` ✅ · `NAME = "x"` ❌ (Bash tries to run a command called `NAME`) |
| Read a variable with `$` | `$NAME` or `${NAME}` (braces help: `${NAME}_backup`) |
| Store command output | `TODAY=$(date +%F)` |

### Single vs double quotes
| | Double `"..."` | Single `'...'` |
|---|---|---|
| Variables (`$NAME`) | **expanded** → `Yashasvi` | **literal** → `$NAME` |
| Command substitution `$(...)` | runs | literal |
| Use when | you want values inserted | you want the exact text (e.g. a regex, a `$` sign) |

---

## 3. Task 3: User Input with read

**`greet.sh`**
```bash
#!/bin/bash
# greet.sh - take input from the user with read

read -p "Enter your name: " name
read -p "Enter your favourite tool: " tool

echo "Hello $name, your favourite tool is $tool"
```
```bash
$ ./greet.sh
Enter your name: Yashasvi
Enter your favourite tool: Docker
Hello Yashasvi, your favourite tool is Docker
```
| `read` option | Meaning |
|---|---|
| `-p "text"` | show a **p**rompt on the same line |
| `-s` | **s**ilent input (for passwords) |
| `-t 10` | **t**imeout after 10 seconds |
| `-r` | **r**aw: don't treat `\` as an escape (good default) |

---

## 4. Task 4: If-Else Conditions

### 4.1 `check_number.sh`
```bash
#!/bin/bash
# check_number.sh - positive, negative or zero

read -p "Enter a number: " num

# Validate: optional minus sign followed by digits only
if ! [[ "$num" =~ ^-?[0-9]+$ ]]; then
    echo "Error: '$num' is not a valid whole number."
    exit 1
fi

if [ "$num" -gt 0 ]; then
    echo "$num is positive"
elif [ "$num" -lt 0 ]; then
    echo "$num is negative"
else
    echo "The number is zero"
fi
```
```bash
$ ./check_number.sh          # input: 42
42 is positive
$ ./check_number.sh          # input: -7
-7 is negative
$ ./check_number.sh          # input: 0
The number is zero
$ ./check_number.sh          # input: abc
Error: 'abc' is not a valid whole number.
```
📝 `-gt` / `-lt` compare **numbers**. I added input validation with a regex (`=~`) so bad input gives a clear error and **`exit 1`** (a non-zero exit code means failure) instead of a cryptic `integer expression expected`.

### 4.2 `file_check.sh`
```bash
#!/bin/bash
# file_check.sh - check whether a file exists

read -p "Enter a filename: " filename

if [ -f "$filename" ]; then
    echo "✅ '$filename' exists."
    ls -l "$filename"
elif [ -d "$filename" ]; then
    echo "📁 '$filename' is a directory, not a regular file."
else
    echo "❌ '$filename' does not exist."
fi
```
```bash
$ ./file_check.sh            # input: hello.sh
✅ 'hello.sh' exists.
-rwxr-xr-x 1 devops devops 70 Nov 27 20:00 hello.sh
$ ./file_check.sh            # input: missing.txt
❌ 'missing.txt' does not exist.
$ ./file_check.sh            # input: /tmp
📁 '/tmp' is a directory, not a regular file.
```
📝 `-f` = exists **and** is a regular file, `-d` = is a directory. Always quote `"$filename"` so names with spaces don't break the test.

---

## 5. Task 5: Combine It All, `server_check.sh`

```bash
#!/bin/bash
# server_check.sh - ask before checking a service's status

SERVICE="nginx"

read -p "Do you want to check the status of $SERVICE? (y/n): " choice

if [ "$choice" = "y" ] || [ "$choice" = "Y" ]; then
    echo "Checking $SERVICE..."
    systemctl status "$SERVICE" --no-pager | head -n 5

    if systemctl is-active --quiet "$SERVICE"; then
        echo "✅ $SERVICE is ACTIVE (running)"
    else
        echo "❌ $SERVICE is NOT active"
    fi
elif [ "$choice" = "n" ] || [ "$choice" = "N" ]; then
    echo "Skipped."
else
    echo "Invalid choice '$choice'. Please enter y or n."
    exit 1
fi
```
```bash
$ ./server_check.sh
Do you want to check the status of nginx? (y/n): y
Checking nginx...
● nginx.service - A high performance web server and a reverse proxy server
     Loaded: loaded (/usr/lib/systemd/system/nginx.service; enabled; preset: enabled)
     Active: active (running) since Fri 2026-11-27 19:58:41 IST; 2min ago
       Docs: man:nginx(8)
   Main PID: 1830 (nginx)
✅ nginx is ACTIVE (running)

$ ./server_check.sh
Do you want to check the status of nginx? (y/n): n
Skipped.

$ ./server_check.sh
Do you want to check the status of nginx? (y/n): x
Invalid choice 'x'. Please enter y or n.
```
📝 `systemctl is-active --quiet` prints nothing and only sets the **exit code** (0 = active). `if` checks exit codes directly, so it's cleaner than parsing text. After `sudo systemctl stop nginx`, the same script prints `❌ nginx is NOT active`.

---

## 6. Cheat Sheet: Tests & Operators

| Numbers | Meaning | Strings | Meaning | Files | Meaning |
|---|---|---|---|---|---|
| `-eq` | equal | `=` / `==` | equal | `-f` | regular file exists |
| `-ne` | not equal | `!=` | not equal | `-d` | directory exists |
| `-gt` | greater than | `-z "$s"` | empty | `-e` | anything exists |
| `-lt` | less than | `-n "$s"` | not empty | `-r` / `-w` / `-x` | readable / writable / executable |
| `-ge` / `-le` | ≥ / ≤ | | | `-s` | exists and not empty |

**Logic:** `&&` (and) · `||` (or) · `!` (not)
**If skeleton:**
```bash
if [ condition ]; then
    ...
elif [ other ]; then
    ...
else
    ...
fi
```
`[ ]` = POSIX test (works in `sh`), `[[ ]]` = Bash's safer test (regex `=~`, patterns, no word-splitting surprises).

---

## 7. Common Mistakes

| Mistake | What happens | Fix |
|---|---|---|
| `NAME = "x"` | `NAME: command not found` | No spaces: `NAME="x"` |
| `if [$x -gt 0]` | `[: missing ']'` | Spaces inside brackets: `[ "$x" -gt 0 ]` |
| Unquoted `$file` with spaces | `too many arguments` | Quote it: `"$file"` |
| `-gt` on text | `integer expression expected` | Validate the input first |
| `./script.sh` without `chmod +x` | `Permission denied` | `chmod +x script.sh` |
| Windows line endings | `/bin/bash^M: bad interpreter` | `sed -i 's/\r$//' script.sh` |
| No shebang | Works in bash, breaks in `sh`/cron | Always start with `#!/bin/bash` |

💡 **Debug tips:** `bash -n script.sh` (syntax check without running) · `bash -x script.sh` (print each command as it runs) · `shellcheck script.sh` (linter: `sudo apt install shellcheck`).

---

## 8. What I Learned

1. **The shebang makes scripts predictable.** Without it, a script runs in whatever shell starts it. My `[[ ]]` test worked from Bash but failed under `sh` with `[[: not found`.
2. **Variables are simple but strict:** no spaces around `=`. Double quotes expand `$VAR`, single quotes print it literally, and always quote variables (`"$file"`) to avoid surprises.
3. **`if` checks exit codes.** `[ ]` tests, `-f` file checks, and commands like `systemctl is-active --quiet` all return 0 for success. That's why a few lines of `read` + `if` can automate real server checks. Validating input and using `exit 1` on errors makes scripts safer.

---

## 9. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. What is a shebang?**
The first line `#!/path/to/interpreter` (e.g. `#!/bin/bash`) that tells the OS which program should run the script.

**Q2. How do you make a script executable and run it?**
`chmod +x script.sh` then `./script.sh`, or run it without the execute bit using `bash script.sh`.

**Q3. Single vs double quotes in Bash?**
Double quotes expand variables and `$(...)`. Single quotes keep everything literal.

**Q4. How do you read user input?**
`read -p "Prompt: " var`. Use `-s` for hidden input like passwords.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. `[ ]` vs `[[ ]]`?**
`[ ]` is the POSIX `test` command (portable to `sh`). `[[ ]]` is a Bash keyword: it supports `&&`/`||` inside, pattern matching, and regex (`=~`), and is safer with unquoted variables.

**Q6. `-eq` vs `==`?**
`-eq` compares integers, while `=`/`==` compare strings. `"10" == "010"` is false, but `10 -eq 010` is true.

**Q7. What is an exit code, and how do you check it?**
A number every command returns: `0` = success, non-zero = failure. Check it with `echo $?` right after the command. Scripts should `exit 1` (or another non-zero code) on errors.

**Q8. `$(command)` vs backticks?**
Both run a command and capture its output. `$(...)` is preferred: it's readable and nestable.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q9. A script works when you run it manually but fails in cron. Why?**
Cron has a minimal environment: a different `PATH`, no interactive shell, and it may use `sh`. Use a shebang, absolute paths (`/usr/bin/systemctl`), set `PATH` at the top, and redirect output to a log (`>> /var/log/job.log 2>&1`).

**Q10. What does `set -euo pipefail` do?**
`-e` exits on any error, `-u` errors on unset variables, and `-o pipefail` makes a pipeline fail if **any** command in it fails. It's a common "strict mode" header for safer scripts.

**Q11. Why quote `"$var"` in tests?**
If `$var` is empty or contains spaces, `[ $var = x ]` becomes `[ = x ]` or splits into several words, which causes syntax errors or wrong results. Quoting keeps it as one argument.

**Q12. How would you check a service in a script without parsing text?**
Use exit codes: `if systemctl is-active --quiet nginx; then ...`. Similarly, `curl -fsS http://localhost >/dev/null` returns non-zero on HTTP errors.

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

# Day 06 – Linux Fundamentals: Read and Write Text Files

> **Goal:** Practise creating, writing, appending, and reading text files with basic commands. In DevOps, logs, configs, and scripts are all text files.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 (Windows 11) |
| **File created** | `notes.txt` (10 lines) |
| **Commands practised** | `touch`, `echo`, `>`, `>>`, `tee`, `printf`, heredoc, `cat`, `head`, `tail`, `wc`, `sed -n`, `grep` |

---

## 📑 Contents
1. [Core Concepts in Plain Words](#1-core-concepts-in-plain-words)
2. [Practice Log](#2-practice-log)
3. [Reading Parts of a File](#3-reading-parts-of-a-file)
4. [Beyond the Basics](#4-beyond-the-basics)
5. [Real DevOps Use Cases](#5-real-devops-use-cases)
6. [Common Mistakes](#6-common-mistakes)
7. [Quick Reference](#7-quick-reference)
8. [Interview Questions](#8-interview-questions)
9. [Key Takeaways](#9-key-takeaways)

---

## 1. Core Concepts in Plain Words

Every command has **three standard streams**:

| Stream | Number | Default | Meaning |
|---|---|---|---|
| **stdin** | 0 | keyboard | input going **into** a command |
| **stdout** | 1 | screen | normal output |
| **stderr** | 2 | screen | error messages |

**Redirection** sends these streams somewhere else, usually a file.

| Operator | What it does | Analogy |
|---|---|---|
| `>` | Write stdout to a file. **Creates or overwrites.** | Tear out the page and write fresh |
| `>>` | Write stdout to the **end** of a file. **Appends.** | Add a new line at the bottom of the page |
| `2>` | Write **errors** to a file | A separate complaints register |
| `&>` or `> file 2>&1` | Write output **and** errors to the same file | One register for everything |
| `\|` (pipe) | Send output into another command | Pass the plate to the next cook |
| `tee` | Write to a file **and** show on screen | A photocopier: one copy for you, one for the file |

---

## 2. Practice Log

### Step 1: Create an empty file: `touch`
```bash
$ touch notes.txt
$ ls -l notes.txt
-rw-r--r-- 1 user user 0 Nov 27 00:39 notes.txt
```
📝 `touch` creates an empty file (size **0**). If the file already exists, it only updates the timestamp and does **not** erase content.

### Step 2: Write the first line: `>`
```bash
$ echo "Line 1: Day 06 - practising file read/write in Linux" > notes.txt
```
📝 `>` overwrote the empty file with one line. No output on screen, because it went to the file.

### Step 3: Append a line: `>>`
```bash
$ echo "Line 2: > creates or OVERWRITES a file" >> notes.txt
```
📝 `>>` added the line at the end. Line 1 is safe.

### Step 4: Append and display: `tee -a`
```bash
$ echo "Line 3: >> APPENDS to the end of a file" | tee -a notes.txt
Line 3: >> APPENDS to the end of a file
```
📝 `tee` printed the line on screen **and** wrote it to the file. `-a` = append. Without `-a`, `tee` overwrites.

### Step 5: Read the full file: `cat`
```bash
$ cat notes.txt
Line 1: Day 06 - practising file read/write in Linux
Line 2: > creates or OVERWRITES a file
Line 3: >> APPENDS to the end of a file
```
📝 All 3 lines are there in the right order.

### Step 6: Add more lines (three different ways)
```bash
# printf: multiple lines in one command (\n = new line)
$ printf "Line 4: printf can write multiple lines\nLine 5: \\\\n means new line\n" >> notes.txt

# heredoc: write a whole block at once
$ cat << 'EOF' >> notes.txt
Line 6: a heredoc writes a whole block at once
Line 7: logs, configs and scripts are all text files
Line 8: cat reads, head shows the top, tail shows the bottom
EOF

# tee again, plus one more append
$ echo "Line 9: tee writes to a file AND prints to the screen" | tee -a notes.txt
Line 9: tee writes to a file AND prints to the screen
$ echo "Line 10: tail -f follows a file live" >> notes.txt
```
📝 A heredoc (`<< 'EOF'`) is how config files are usually written inside scripts. Quoting `'EOF'` stops variables like `$HOME` from being expanded.

### Step 7: Verify the final file
```bash
$ cat -n notes.txt
     1	Line 1: Day 06 - practising file read/write in Linux
     2	Line 2: > creates or OVERWRITES a file
     3	Line 3: >> APPENDS to the end of a file
     4	Line 4: printf can write multiple lines
     5	Line 5: \n means new line
     6	Line 6: a heredoc writes a whole block at once
     7	Line 7: logs, configs and scripts are all text files
     8	Line 8: cat reads, head shows the top, tail shows the bottom
     9	Line 9: tee writes to a file AND prints to the screen
    10	Line 10: tail -f follows a file live

$ wc -l notes.txt
10 notes.txt
```
📝 `cat -n` adds line numbers. `wc -l` counts lines (**w**ord **c**ount, `-l` = lines). The file has 10 lines, inside the 8–12 target ✅

---

## 3. Reading Parts of a File

```bash
$ head -n 2 notes.txt
Line 1: Day 06 - practising file read/write in Linux
Line 2: > creates or OVERWRITES a file
```
📝 `head` reads from the **top**. Default is 10 lines.

```bash
$ tail -n 2 notes.txt
Line 9: tee writes to a file AND prints to the screen
Line 10: tail -f follows a file live
```
📝 `tail` reads from the **bottom**, where the newest log entries are.

```bash
$ head -n 5 notes.txt | tail -n 1
Line 5: \n means new line
```
📝 Combining both gives **exactly line 5**: take the first 5, then the last of those.

```bash
$ sed -n '6,8p' notes.txt
Line 6: a heredoc writes a whole block at once
Line 7: logs, configs and scripts are all text files
Line 8: cat reads, head shows the top, tail shows the bottom
```
📝 Prints a range of lines (6 to 8). `-n` = don't print everything, `p` = print these.

```bash
$ grep -n "tail" notes.txt
8:Line 8: cat reads, head shows the top, tail shows the bottom
10:Line 10: tail -f follows a file live
```
📝 Searches for a word and shows matching lines with line numbers.

| Need | Command |
|---|---|
| Whole file | `cat file` |
| Whole file with line numbers | `cat -n file` |
| Big file, scroll | `less file` (`q` to quit, `/word` to search) |
| First N lines | `head -n N file` |
| Last N lines | `tail -n N file` |
| Watch live | `tail -f file` |
| Line X to Y | `sed -n 'X,Yp' file` |
| Lines containing a word | `grep -n word file` |

---

## 4. Beyond the Basics

### `>` really overwrites
```bash
$ echo "first" > overwrite-demo.txt
$ echo "second" > overwrite-demo.txt
$ cat overwrite-demo.txt
second
```
📝 `"first"` is gone. There's no undo, so use `>>` unless you mean to replace the file.

### Capture errors separately: `2>`
```bash
$ ls missing-file 2> errors.txt
$ cat errors.txt
ls: cannot access 'missing-file': No such file or directory
```
📝 Nothing appeared on screen, because the error went to `errors.txt`.

### Log while you watch: `tee`
```bash
$ echo "Deploy started" | tee deploy.log
Deploy started
$ echo "Deploy finished" | tee -a deploy.log
Deploy finished
$ cat deploy.log
Deploy started
Deploy finished
```
📝 This is the standard pattern for scripts: see progress live **and** keep a record.

---

## 5. Real DevOps Use Cases

| Task | Command |
|---|---|
| Save a script's full output (including errors) | `./deploy.sh > deploy.log 2>&1` |
| Watch logs and save them | `./deploy.sh 2>&1 \| tee -a deploy.log` |
| Write to a root-owned file | `echo "127.0.0.1 myapp.local" \| sudo tee -a /etc/hosts` |
| Generate a config file in a script | `cat << 'EOF' > app.conf` … `EOF` |
| Follow a log during a deploy | `tail -f /var/log/nginx/access.log` |
| Check the last errors | `tail -n 50 error.log \| grep -i error` |
| Throw away output you don't need | `command > /dev/null 2>&1` |

💡 **Why `sudo tee`?** `sudo echo "x" > /etc/file` **fails**, because the redirect `>` is done by *your* shell (not root) before `sudo` runs. `echo "x" | sudo tee /etc/file` works because `tee` itself runs as root.

---

## 6. Common Mistakes

| Mistake | What happens | Fix |
|---|---|---|
| Using `>` instead of `>>` | File content is wiped | Use `>>` to add. Enable `set -o noclobber` to block accidental overwrites |
| `tee` without `-a` | File overwritten | `tee -a` to append |
| `sudo echo "x" > /etc/file` | `Permission denied` | `echo "x" \| sudo tee /etc/file` |
| `cat` on a huge log | Terminal floods | `less`, `head`, or `tail` |
| `cmd 2>&1 > file` (wrong order) | Errors still go to the screen | `cmd > file 2>&1` (redirect stdout first) |
| Reading and writing the same file: `sort f > f` | File becomes empty | Write to a new file, then `mv` |

---

## 7. Quick Reference

| Action | Command |
|---|---|
| Create empty file | `touch notes.txt` |
| Write (overwrite) | `echo "text" > notes.txt` |
| Append | `echo "text" >> notes.txt` |
| Write + show | `echo "text" \| tee notes.txt` |
| Append + show | `echo "text" \| tee -a notes.txt` |
| Multiple lines | `printf "a\nb\n" >> notes.txt` |
| Block of text | `cat << 'EOF' >> notes.txt` … `EOF` |
| Read all | `cat notes.txt` / `cat -n notes.txt` |
| Top / bottom | `head -n 2` / `tail -n 2` |
| Live | `tail -f notes.txt` |
| Count lines | `wc -l notes.txt` |
| Errors to file | `cmd 2> errors.txt` |
| Everything to file | `cmd > out.log 2>&1` |

---

## 8. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. Difference between `>` and `>>`?**
`>` creates the file or **overwrites** it. `>>` **appends** to the end and keeps existing content.

**Q2. What does `touch` do if the file already exists?**
It only updates the file's timestamps. The content is not changed.

**Q3. What does `tee` do?**
It reads input and writes it to a file **and** to the screen at the same time. `tee -a` appends instead of overwriting.

**Q4. `head` vs `tail`?**
`head` shows the start of a file, `tail` shows the end. Both default to 10 lines, and `-n` changes that.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. What are stdin, stdout, and stderr?**
The three standard streams: input (0), normal output (1), and error output (2). Redirection lets you send each one to a different place.

**Q6. What does `2>&1` mean?**
"Send stderr (2) to the same place as stdout (1)." `cmd > out.log 2>&1` saves both output and errors in one file.

**Q7. How do you follow a log file in real time?**
`tail -f logfile`. Use `tail -F` if the file may be rotated (it re-opens the new file).

**Q8. How do you print only line 5 of a file?**
`sed -n '5p' file`, or `head -n 5 file | tail -n 1`.

**Q9. What is `/dev/null`?**
A special file that discards everything written to it. It's used to silence output: `cmd > /dev/null 2>&1`.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. Why does `sudo echo "x" > /etc/hosts` fail, and how do you fix it?**
The redirection is handled by your non-root shell before `sudo` runs. Fix: `echo "x" | sudo tee -a /etc/hosts` (add `> /dev/null` to hide the echo).

**Q11. `cmd > file 2>&1` vs `cmd 2>&1 > file`?**
Order matters. In the first, stdout goes to the file, then stderr follows it, so both end up in the file. In the second, stderr is pointed at the *current* stdout (the screen) before stdout moves, so errors still appear on screen.

**Q12. A teammate ran `sort data.txt > data.txt` and the file is now empty. Why?**
The shell opens and truncates `data.txt` for writing **before** `sort` reads it. Use `sort data.txt -o data.txt`, or write to a temp file and `mv` it.

**Q13. How do you protect files from accidental `>` overwrites?**
`set -o noclobber`. After that, `>` refuses to overwrite existing files. Use `>|` to force an overwrite on purpose.

**Q14. What is a heredoc, and why quote `'EOF'`?**
A heredoc (`<< EOF … EOF`) feeds a multi-line block into a command, which is common for writing config files in scripts. Quoting the delimiter (`'EOF'`) prevents variable and command expansion, so `$HOME` is written literally.

</details>

---

## 9. Key Takeaways
- ✍️ `>` **overwrites**, `>>` **appends**. One character can wipe a file.
- 📠 `tee` = write + display. It's ideal for deploy logs, and `sudo tee` writes to root-owned files.
- 👀 `cat` for small files, `head`/`tail` for parts, `tail -f` for live logs.
- 🧯 `2>` captures errors, and `> file 2>&1` captures everything.
- 🔁 The command I'll use most: **`tail -f`** to watch logs live during deploys.

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

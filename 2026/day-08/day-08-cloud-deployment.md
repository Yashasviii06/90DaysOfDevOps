# Day 08 – Cloud Server Setup: Docker, Nginx & Web Deployment

> **Goal:** Launch a real server on AWS, connect to it securely, deploy Nginx (natively and in Docker), open it to the internet, and collect its logs.

| | |
|---|---|
| **Cloud** | AWS EC2 (Free plan) |
| **Instance** | Ubuntu Server 24.04 LTS · `t3.micro` · 8 GB gp3 |
| **Local machine** | Windows 11 + WSL2 (Ubuntu) |
| **Deployed** | Nginx on port **80** (native) + Nginx in Docker on port **8080** |
| **Public URL** | `http://<your-instance-ip>` |

<!-- Replace <your-instance-ip> and all sample outputs with your own. Keep only the challenges you actually faced. -->

---

## 📑 Contents
1. [Architecture](#1-architecture)
2. [Part 1: Launch Instance & SSH](#2-part-1-launch-instance--ssh)
3. [Part 2: Install Nginx & Docker](#3-part-2-install-nginx--docker)
4. [Part 3: Security Group](#4-part-3-security-group)
5. [Part 4: Extract Nginx Logs](#5-part-4-extract-nginx-logs)
6. [Screenshots](#6-screenshots)
7. [Commands Used](#7-commands-used)
8. [Challenges Faced](#8-challenges-faced)
9. [What I Learned](#9-what-i-learned)
10. [Cleanup & Cost Safety](#10-cleanup--cost-safety)
11. [Interview Questions](#11-interview-questions)

---

## 1. Architecture

```
 My laptop (Windows + WSL)                     AWS Cloud (ap-south-1 / Mumbai)
┌──────────────────────┐                ┌──────────────────────────────────────┐
│ ssh -i key.pem  ─────┼── port 22 ────▶│  Security Group (virtual firewall)    │
│                      │                │   ├─ 22   ← My IP only                │
│ Browser ─────────────┼── port 80 ────▶│   ├─ 80   ← 0.0.0.0/0 (everyone)      │
│ Browser ─────────────┼── port 8080 ──▶│   └─ 8080 ← 0.0.0.0/0                 │
└──────────────────────┘                │                                       │
                                        │  EC2: Ubuntu 24.04 (t3.micro)         │
                                        │   ├─ nginx (systemd)    → :80         │
                                        │   └─ docker: nginx      → :8080 → :80 │
                                        │   logs → /var/log/nginx/*.log         │
                                        └──────────────────────────────────────┘
```

---

## 2. Part 1: Launch Instance & SSH

### Step 1: Create the EC2 instance
AWS Console → **EC2** → **Launch instance**

| Setting | Value | Why |
|---|---|---|
| Name | `day08-web-server` | Easy to identify |
| AMI | **Ubuntu Server 24.04 LTS** | Same OS as my local practice |
| Instance type | **t3.micro** (Free tier eligible) | Enough for Nginx, no cost on the Free plan |
| Key pair | New → `day08-key` · **RSA** · **.pem** | Used to log in over SSH (downloaded once, can't be re-downloaded) |
| Network | Allow SSH from **My IP**, allow **HTTP** from the internet | Opens only what's needed |
| Storage | 8 GB gp3 | Default, Free tier eligible |

**Instance → Running** ✅ and I copied the **Public IPv4 address**.

### Step 2: Connect via SSH (from WSL)
```bash
# Copy the key into WSL (Linux permissions don't work on /mnt/c)
mkdir -p ~/.ssh
cp /mnt/c/Users/<windows-user>/Downloads/day08-key.pem ~/.ssh/
chmod 400 ~/.ssh/day08-key.pem

# Connect
ssh -i ~/.ssh/day08-key.pem ubuntu@<your-instance-ip>
```
```
The authenticity of host '<your-instance-ip>' can't be established.
ED25519 key fingerprint is SHA256:...
Are you sure you want to continue connecting (yes/no)? yes
Welcome to Ubuntu 24.04.3 LTS (GNU/Linux 6.14.0-1015-aws x86_64)
ubuntu@ip-172-31-5-42:~$
```
📝 `chmod 400` = owner read-only. SSH **refuses** keys that other users can read. The prompt changed to `ubuntu@ip-172-31-...`, so I'm inside the cloud server. That hostname is its **private** IP.

📸 **Screenshot:** `ssh-connection.png`

---

## 3. Part 2: Install Nginx & Docker

### Step 1: Update the system
```bash
sudo apt update && sudo apt upgrade -y
```
📝 `update` refreshes the package list, and `upgrade -y` installs updates with no prompts.

### Step 2: Install Docker
```bash
sudo apt install -y docker.io
sudo systemctl enable --now docker
sudo usermod -aG docker $USER
newgrp docker            # apply the new group without logging out
docker --version
```
```
Docker version 27.5.1, build 27.5.1-0ubuntu3
```
📝 `usermod -aG docker $USER` lets me run `docker` without `sudo` (`-a` append, `-G` group).

### Step 3: Install Nginx
```bash
sudo apt install -y nginx
```

### Verify Nginx is running
```bash
$ systemctl status nginx --no-pager
● nginx.service - A high performance web server and a reverse proxy server
     Loaded: loaded (/usr/lib/systemd/system/nginx.service; enabled; preset: enabled)
     Active: active (running) since Fri 2026-11-27 08:21:14 UTC; 12s ago
   Main PID: 2843 (nginx)

$ curl -I http://localhost
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
```
📝 It's active, enabled (survives a reboot), and answers locally. The server works **inside** the machine, and the next step is making it reachable from **outside**.

### Bonus: Nginx in Docker
```bash
$ docker run -d --name docker-nginx -p 8080:80 nginx
$ docker ps
CONTAINER ID   IMAGE   COMMAND                  STATUS         PORTS                                     NAMES
3f9c1a2b7d4e   nginx   "/docker-entrypoint.…"   Up 8 seconds   0.0.0.0:8080->80/tcp, [::]:8080->80/tcp   docker-nginx
```
📝 `-d` runs it in the background, and `-p 8080:80` maps **host port 8080 → container port 80**. Port 80 is already taken by the native Nginx, so the container gets 8080.

📸 **Screenshot:** `docker-nginx.png` (`docker ps` + browser at `http://<your-instance-ip>:8080`)

---

## 4. Part 3: Security Group

A **Security Group** is AWS's virtual firewall around the instance. By default, **all inbound traffic is blocked**.

EC2 → Instance → **Security** tab → Security group → **Edit inbound rules**

| Type | Port | Source | Purpose |
|---|---|---|---|
| SSH | 22 | **My IP** (`x.x.x.x/32`) | Only I can log in |
| HTTP | 80 | `0.0.0.0/0` | Anyone can see the website |
| Custom TCP | 8080 | `0.0.0.0/0` | Docker Nginx demo |

### Test web access
Browser → `http://<your-instance-ip>` → **"Welcome to nginx!"** 🎉

```bash
# From my laptop (WSL), test from the outside
$ curl -I http://<your-instance-ip>
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
```
📝 Use **`http://`**, not `https://`. Port 443 isn't open and there's no SSL certificate, so `https` just times out.

📸 **Screenshot:** `nginx-webpage.png`

---

## 5. Part 4: Extract Nginx Logs

### Step 1: View Nginx logs
```bash
$ sudo tail -n 5 /var/log/nginx/access.log
49.36.xx.xx - - [27/Nov/2026:08:25:02 +0000] "GET / HTTP/1.1" 200 615 "-" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) ..."
49.36.xx.xx - - [27/Nov/2026:08:25:02 +0000] "GET /favicon.ico HTTP/1.1" 404 196 "http://<your-instance-ip>/" "Mozilla/5.0 ..."
185.xx.xx.xx - - [27/Nov/2026:08:31:47 +0000] "GET /.env HTTP/1.1" 404 196 "-" "Mozilla/5.0 ..."
45.xx.xx.xx - - [27/Nov/2026:08:33:10 +0000] "GET /wp-login.php HTTP/1.1" 404 196 "-" "Mozilla/5.0 ..."
104.xx.xx.xx - - [27/Nov/2026:08:40:22 +0000] "GET / HTTP/1.1" 200 615 "-" "Mozilla/5.0 (compatible; Odin; ...)"

$ sudo tail -n 5 /var/log/nginx/error.log
2026/11/27 08:25:02 [error] 2845#2845: *3 open() "/var/www/html/favicon.ico" failed (2: No such file or directory), client: 49.36.xx.xx, ...
```
📝 Line 1 is **my browser** (200). The `favicon.ico` 404 is normal, since browsers always ask for the tab icon. Within minutes, **unknown bots** started probing for `/.env` and `/wp-login.php`, looking for leaked secrets or WordPress. The internet scans every public IP automatically. All of them got **404**.

### Step 2: Save logs to a file
```bash
{
  echo "===== Nginx logs from $(hostname) at $(date -u) ====="
  echo; echo "===== ACCESS LOG ====="
  sudo cat /var/log/nginx/access.log
  echo; echo "===== ERROR LOG ====="
  sudo cat /var/log/nginx/error.log
  echo; echo "===== DOCKER NGINX LOG ====="
  docker logs docker-nginx 2>&1
} > ~/nginx-logs.txt

$ wc -l ~/nginx-logs.txt
42 /home/ubuntu/nginx-logs.txt
```
📝 `{ ... } > file` groups several commands into **one** output file. `2>&1` is needed because `docker logs` sends some output to stderr.

**Quick analysis:**
```bash
$ sudo awk '{print $9}' /var/log/nginx/access.log | sort | uniq -c | sort -rn
     18 200
     11 404
$ sudo awk '{print $1}' /var/log/nginx/access.log | sort | uniq -c | sort -rn | head -3
     14 49.36.xx.xx
      4 185.xx.xx.xx
      3 45.xx.xx.xx
```
📝 This gives requests per status code, and the top client IPs (mine is first).

### Step 3: Download the log file to my laptop
```bash
# On my local machine (new WSL terminal)
scp -i ~/.ssh/day08-key.pem ubuntu@<your-instance-ip>:~/nginx-logs.txt .
```
```
nginx-logs.txt                    100% 6312    42.1KB/s   00:00
```
📝 `scp` = **s**ecure **c**o**p**y over SSH. The syntax is `scp <from> <to>`, and `.` means "here".

---

## 6. Screenshots

| File | Shows |
|---|---|
| `ssh-connection.png` | Terminal logged in as `ubuntu@ip-172-31-...` |
| `nginx-webpage.png` | Browser at `http://<your-instance-ip>` → "Welcome to nginx!" |
| `docker-nginx.png` | `docker ps` + browser at `:8080` |

![SSH connection](ssh-connection.png)
![Nginx webpage](nginx-webpage.png)
![Docker Nginx](docker-nginx.png)

---

## 7. Commands Used

| Purpose | Command |
|---|---|
| Fix key permissions | `chmod 400 ~/.ssh/day08-key.pem` |
| Connect | `ssh -i ~/.ssh/day08-key.pem ubuntu@<ip>` |
| Update system | `sudo apt update && sudo apt upgrade -y` |
| Install Docker | `sudo apt install -y docker.io` |
| Docker without sudo | `sudo usermod -aG docker $USER && newgrp docker` |
| Install Nginx | `sudo apt install -y nginx` |
| Check service | `systemctl status nginx` · `systemctl is-enabled nginx` |
| Test locally | `curl -I http://localhost` |
| Run Nginx in Docker | `docker run -d --name docker-nginx -p 8080:80 nginx` |
| List containers | `docker ps` |
| Check listening ports | `sudo ss -tulpn \| grep -E ':80\|:8080'` |
| View logs | `sudo tail -n 50 /var/log/nginx/access.log` |
| Save logs | `{ ...; } > ~/nginx-logs.txt` |
| Status code summary | `awk '{print $9}' access.log \| sort \| uniq -c` |
| Download file | `scp -i key.pem ubuntu@<ip>:~/nginx-logs.txt .` |

---

## 8. Challenges Faced

| # | Problem | Cause | Fix |
|---|---|---|---|
| 1 | `WARNING: UNPROTECTED PRIVATE KEY FILE!` → `Permission denied (publickey)` | The `.pem` was readable by others. On `/mnt/c`, Linux `chmod` has no effect | Copied the key into WSL `~/.ssh/` and ran `chmod 400` |
| 2 | Browser kept loading → **timeout** | Port 80 was not allowed in the Security Group | Added an inbound rule: HTTP, 80, `0.0.0.0/0` |
| 3 | Browser tried `https://` and timed out | Browser auto-upgrade; no SSL on port 443 | Typed `http://` explicitly |
| 4 | `permission denied ... docker.sock` | My user wasn't in the `docker` group yet | `sudo usermod -aG docker $USER` then `newgrp docker` |
| 5 | Docker container couldn't use port 80: `address already in use` | Native Nginx already owns port 80 | Mapped the container to **8080** (`-p 8080:80`) and opened 8080 in the SG |
| 6 | SSH stopped working the next day | Instance was stopped/started, so the **public IP changed** (and my home IP changed too, blocking the "My IP" rule) | Used the new public IP and updated the SSH rule to my current IP |

💡 **Timeout vs refused:** *timeout* usually means a **firewall/Security Group** is blocking you. *Connection refused* means you reached the server but **nothing is listening** on that port.

---

## 9. What I Learned

- ☁️ **Provisioning a server takes minutes.** The real work is configuring it securely: key pair, Security Group, and least access.
- 🔐 **SSH keys > passwords.** The private key never leaves my machine, and SSH rejects keys with loose permissions (`chmod 400`).
- 🧱 **Two layers decide reachability:** the service must be **listening** (`ss -tulpn`) **and** the firewall must **allow** the port (Security Group). `curl localhost` working ≠ website public.
- 🐳 **Docker port mapping** (`-p host:container`) lets several web servers share one machine on different ports.
- 📒 **Logs tell the real story:** within minutes of going public, bots were scanning for `/.env` and `/wp-login.php`. Every public server is a target, so expose only what you need.

---

## 10. Cleanup & Cost Safety

```bash
docker stop docker-nginx && docker rm docker-nginx   # remove container
```
- AWS Console → EC2 → Instance → **Instance state → Stop** (keeps the disk) or **Terminate** (deletes everything)
- On the AWS Free plan, usage is deducted from free credits. Still **terminate** what I don't need, because credits are limited and expire
- Delete unused **Elastic IPs**, which cost money when not attached to a running instance
- Remove the `8080` inbound rule when the demo is done

---

## 11. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. What is an EC2 instance?**
A virtual server in AWS. You choose the OS image (AMI), size (instance type), storage, network, and firewall (Security Group).

**Q2. What is a Security Group?**
A virtual, **stateful** firewall attached to an instance. It controls inbound and outbound traffic by port, protocol, and source. Inbound is deny-all by default.

**Q3. How do you SSH into an EC2 Ubuntu instance?**
`ssh -i key.pem ubuntu@<public-ip>`. The default user is `ubuntu` for Ubuntu AMIs and `ec2-user` for Amazon Linux.

**Q4. What does `scp` do?**
It copies files over SSH: `scp -i key.pem user@host:/remote/path ./local-path` (or the reverse).

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. Why does SSH say "UNPROTECTED PRIVATE KEY FILE"?**
The key is readable by other users. SSH refuses it for security. Fix: `chmod 400 key.pem`.

**Q6. Nginx works with `curl localhost` on the server, but not from the browser. What do you check?**
1) `ss -tulpn` (listening on `0.0.0.0:80`, not just `127.0.0.1`), 2) Security Group inbound rule for port 80, 3) OS firewall (`sudo ufw status`), 4) the correct **public** IP and `http://` (not `https`).

**Q7. Public IP vs Private IP vs Elastic IP?**
Private IP = used inside the VPC, and it stays the same. Public IP = auto-assigned and **changes on stop/start**. Elastic IP = a static public IP you reserve and attach.

**Q8. Stateful Security Group vs stateless NACL?**
Security Groups are stateful: return traffic is allowed automatically, and they only have allow rules. Network ACLs are stateless, work at the subnet level, and support allow **and** deny rules.

**Q9. What does `-p 8080:80` mean in `docker run`?**
Host port 8080 forwards to container port 80. Format: `-p <host>:<container>`.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. Why restrict SSH to "My IP" instead of `0.0.0.0/0`?**
Port 22 open to the world gets constant brute-force attempts. Restricting the source shrinks the attack surface. Better still: AWS Systems Manager Session Manager (no open port 22) or a bastion host.

**Q11. Your access log shows requests for `/.env` and `/wp-login.php` you never made. What's happening and what do you do?**
Automated bots scan every public IP for leaked secrets or vulnerable apps. Make sure no secrets live in the web root, keep the software updated, return 404/444 for unknown paths, and consider rate limiting, fail2ban, or a WAF.

**Q12. Browser shows a timeout vs "connection refused". What's the difference?**
Timeout = packets dropped, usually by a firewall/Security Group. Refused = the host answered, but nothing is listening on that port (service down or wrong port).

**Q13. How would you make this deployment production-ready?**
HTTPS (Let's Encrypt/certbot + port 443), an Elastic IP + domain name, SSH via keys only (password login disabled), regular updates, log rotation (`logrotate`) and shipping logs to central storage, monitoring/alerts, backups/AMIs, and infrastructure as code (Terraform) instead of console clicks.

**Q14. How do you get logs from a Docker container vs from Nginx on the host?**
Container: `docker logs <name>` (the official nginx image sends logs to stdout/stderr). Host: `/var/log/nginx/access.log` and `error.log`.

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

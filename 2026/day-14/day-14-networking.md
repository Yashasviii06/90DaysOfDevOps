# Day 14 – Networking Fundamentals & Hands-on Checks

> **Goal:** Understand where things sit in the network stack, and practise the exact commands I'd run when "the site is down" or "the server can't reach X".

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 (Windows 11) |
| **Target host** | `google.com` (external) + `localhost:80` nginx (local, from Day 05) |
| **Tools** | `ip`, `ping`, `traceroute`, `ss`, `dig`, `curl`, `netstat`, `nc` |

<!-- Replace every output with your own run. IPs, hops and latencies will differ on your network. -->

**Setup (if tools are missing):**
```bash
sudo apt install -y iputils-ping traceroute dnsutils netcat-openbsd net-tools
```

---

## 📑 Contents
1. [Quick Concepts: OSI vs TCP/IP](#1-quick-concepts-osi-vs-tcpip)
2. [Hands-on Checklist](#2-hands-on-checklist)
3. [Mini Task: Port Probe & Interpret](#3-mini-task-port-probe--interpret)
4. [Reflection](#4-reflection)
5. [Network Troubleshooting Flow](#5-network-troubleshooting-flow)
6. [Commands Used](#6-commands-used)
7. [Interview Questions](#7-interview-questions)

---

## 1. Quick Concepts: OSI vs TCP/IP

### The two models side by side
| # | OSI layer | What it does (my words) | TCP/IP layer | Examples |
|---|---|---|---|---|
| 7 | Application | What the user/app actually wants | **Application** | HTTP, HTTPS, DNS, SSH, FTP |
| 6 | Presentation | Format, encrypt, compress the data | **Application** | TLS/SSL, JSON, gzip |
| 5 | Session | Open, keep, and close conversations | **Application** | sessions, sockets |
| 4 | Transport | Port-to-port delivery, reliable (TCP) or fast (UDP) | **Transport** | **TCP**, **UDP**, ports |
| 3 | Network | Find a path between networks using IP addresses | **Internet** | **IP**, ICMP (ping), routing |
| 2 | Data Link | Deliver frames on the local network using MAC addresses | **Link** | Ethernet, Wi-Fi, ARP, switches |
| 1 | Physical | Bits as signals: cable, radio, light | **Link** | cables, fibre, NIC |

- **OSI (7 layers)** is the *teaching* model: it splits responsibilities finely, which helps during troubleshooting ("is it L3 or L7?").
- **TCP/IP (4 layers)** is the *real* model the internet runs on: OSI 5–7 → Application, 4 → Transport, 3 → Internet, 1–2 → Link.

### Where the common protocols sit
| Protocol | Layer | Notes |
|---|---|---|
| **IP** | Internet / L3 | addresses + routing (`192.168.1.10`) |
| **ICMP** | Internet / L3 | used by `ping` and `traceroute` (no ports) |
| **TCP** | Transport / L4 | reliable, ordered, handshake (SYN → SYN-ACK → ACK) |
| **UDP** | Transport / L4 | fast, no handshake (DNS, video, games) |
| **HTTP / HTTPS** | Application / L7 | web. HTTPS = HTTP + **TLS** encryption, port 443 |
| **DNS** | Application / L7 | name → IP, mostly **UDP 53** (TCP 53 for large replies) |
| **SSH** | Application / L7 | remote login on TCP 22 |

### One real example
**`curl https://example.com`** =
1. **DNS** (L7, over UDP) resolves `example.com` → an IP
2. **TCP** (L4) opens a connection to that IP on port **443** (3-way handshake)
3. **IP** (L3) routes the packets hop by hop across the internet
4. **Ethernet/Wi-Fi** (L1–L2) physically moves the bits
5. **TLS** encrypts the channel, then **HTTP** sends `GET /` and gets a response

> In one line: *HTTP (app) over TLS over TCP (transport) over IP (internet) over Wi-Fi (link).*

---

## 2. Hands-on Checklist

### 2.1 Identity: what's my IP?
```bash
$ hostname -I
172.24.198.37

$ ip -brief addr show
lo               UNKNOWN        127.0.0.1/8 ::1/128
eth0             UP             172.24.198.37/20 fe80::215:5dff:fe3a:7c21/64
```
📝 My WSL IP is `172.24.198.37` on `eth0`. It's a **private** NAT address behind Windows. `lo` (`127.0.0.1`) is loopback, i.e. "this machine".

### 2.2 Reachability: `ping`
```bash
$ ping -c 4 google.com
PING google.com (142.250.193.206) 56(84) bytes of data.
64 bytes from del12s08-in-f14.1e100.net (142.250.193.206): icmp_seq=1 ttl=116 time=21.4 ms
64 bytes from del12s08-in-f14.1e100.net (142.250.193.206): icmp_seq=2 ttl=116 time=19.8 ms
64 bytes from del12s08-in-f14.1e100.net (142.250.193.206): icmp_seq=3 ttl=116 time=20.6 ms
64 bytes from del12s08-in-f14.1e100.net (142.250.193.206): icmp_seq=4 ttl=116 time=19.9 ms

--- google.com ping statistics ---
4 packets transmitted, 4 received, 0% packet loss, time 3005ms
rtt min/avg/max/mdev = 19.812/20.425/21.402/0.630 ms
```
📝 **0% packet loss, ~20 ms average latency.** The host is reachable at L3. `ttl=116` means the reply passed through about 12 routers (it started at 128).

### 2.3 Path: `traceroute`
```bash
$ traceroute google.com
traceroute to google.com (142.250.193.206), 30 hops max, 60 byte packets
 1  172.24.192.1 (172.24.192.1)  0.412 ms  0.371 ms  0.355 ms
 2  192.168.1.1 (192.168.1.1)  2.913 ms  2.874 ms  3.102 ms
 3  10.120.0.1 (10.120.0.1)  6.551 ms  6.498 ms  6.910 ms
 4  * * *
 5  * * *
 6  142.250.168.214 (142.250.168.214)  18.772 ms  19.104 ms  18.955 ms
 7  142.250.193.206 (142.250.193.206)  20.211 ms  19.998 ms  20.402 ms
```
📝 Hop 1 = WSL's virtual gateway, hop 2 = my home router, hop 3 = my ISP. **Hops 4–5 show `* * *`**, but the trace still reaches Google at hop 7. Those routers just don't reply to traceroute probes, so `* * *` in the middle is **not** a failure. The biggest jump is ISP → Google (~6 ms → ~19 ms).

### 2.4 Ports: `ss -tulpn`
```bash
$ sudo ss -tulpn
Netid State  Recv-Q Send-Q Local Address:Port  Peer Address:Port Process
udp   UNCONN 0      0       127.0.0.54:53         0.0.0.0:*     users:(("systemd-resolve",pid=152,fd=16))
udp   UNCONN 0      0    127.0.0.53%lo:53         0.0.0.0:*     users:(("systemd-resolve",pid=152,fd=14))
tcp   LISTEN 0      511        0.0.0.0:80         0.0.0.0:*     users:(("nginx",pid=1830,fd=5))
tcp   LISTEN 0      4096 127.0.0.53%lo:53         0.0.0.0:*     users:(("systemd-resolve",pid=152,fd=15))
tcp   LISTEN 0      511           [::]:80            [::]:*     users:(("nginx",pid=1830,fd=6))
```
📝 **nginx is listening on TCP port 80** on all interfaces (`0.0.0.0`). `systemd-resolved` is the local DNS stub on `127.0.0.53:53` (UDP + TCP).

### 2.5 Name resolution: `dig`
```bash
$ dig google.com

;; QUESTION SECTION:
;google.com.                    IN      A

;; ANSWER SECTION:
google.com.             187     IN      A       142.250.193.206

;; Query time: 12 msec
;; SERVER: 10.255.255.254#53(10.255.255.254) (UDP)

$ dig +short google.com
142.250.193.206
```
📝 `google.com` → **`142.250.193.206`**. `187` is the TTL (seconds the answer can be cached), `A` = IPv4 record, and the query went over **UDP port 53**.

### 2.6 HTTP check: `curl -I`
```bash
$ curl -I https://google.com
HTTP/2 301
location: https://www.google.com/
content-type: text/html; charset=UTF-8
server: gws

$ curl -I https://www.google.com
HTTP/2 200
content-type: text/html; charset=ISO-8859-1
server: gws
```
📝 **Interesting finding:** `google.com` returns **301 Moved Permanently** and redirects to `www.google.com`, which returns **200**. `curl -I` doesn't follow redirects; `curl -IL` would. It also negotiated **HTTP/2** over TLS.

### 2.7 Connections snapshot: `netstat -an`
```bash
$ netstat -an | head -12
Active Internet connections (servers and established)
Proto Recv-Q Send-Q Local Address           Foreign Address         State
tcp        0      0 127.0.0.53:53           0.0.0.0:*               LISTEN
tcp        0      0 0.0.0.0:80              0.0.0.0:*               LISTEN
tcp        0      0 172.24.198.37:51834     142.250.193.206:443     TIME_WAIT
tcp        0      0 172.24.198.37:43120     140.82.112.4:443        ESTABLISHED
tcp6       0      0 :::80                   :::*                    LISTEN
udp        0      0 127.0.0.53:53           0.0.0.0:*

$ netstat -an | grep -c ESTABLISHED ; netstat -an | grep -c LISTEN
1
3
```
📝 Roughly **3 LISTEN, 1 ESTABLISHED** (a Git connection to GitHub on 443). `TIME_WAIT` is a recently closed connection, which is normal.

---

## 3. Mini Task: Port Probe & Interpret

```bash
# 1. Listening port picked from ss: nginx on 80

# 2. Probe it
$ nc -zv localhost 80
Connection to localhost (127.0.0.1) 80 port [tcp/http] succeeded!

$ curl -I http://localhost
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)

# Bonus: a port nothing listens on
$ nc -zv localhost 8081
nc: connect to localhost (127.0.0.1) port 8081 (tcp) failed: Connection refused
```
| Flag | Meaning |
|---|---|
| `-z` | zero-I/O mode: just check if the port is open, send no data |
| `-v` | verbose: print the result |

✅ **Port 80 is reachable** (TCP connect succeeded and HTTP returned 200).
❌ **Port 8081 is refused** → nothing is listening there. **Next check:** `ss -tulpn | grep 8081` → `systemctl status <service>` → the app's config/logs. If it were a **timeout** instead of "refused", I'd check the **firewall** (`sudo ufw status`, cloud Security Group).

---

## 4. Reflection

**Which command gives the fastest signal when something is broken?**
`curl -I <url>`. In one shot it exercises **DNS + TCP + TLS + HTTP** and returns a status code. If it fails, the error message itself tells me which layer broke (`Could not resolve host` = DNS, `Connection refused` = port/service, `timed out` = firewall/route, `500` = the app).

**What layer would I inspect next if…**
| Symptom | Layer | Next checks |
|---|---|---|
| **DNS fails** (`Could not resolve host`) | Application (DNS) → then L3 | `dig <domain>`, `dig @8.8.8.8 <domain>` (is it my resolver?), `cat /etc/resolv.conf`, then `ping 8.8.8.8` (is the network itself up?) |
| **HTTP 500** | Application / L7 (the app itself) | The network is **fine**, since the request reached the server. Check app/web logs (`tail -f /var/log/nginx/error.log`, `journalctl -u <app>`), recent deploys, the DB connection |

**Two follow-up checks in a real incident:**
1. **Compare inside vs outside:** `curl -I http://localhost` on the server vs `curl -I http://<public-ip>` from my laptop. If inside works and outside doesn't → firewall / Security Group / bind address (`127.0.0.1` vs `0.0.0.0`).
2. **Check the service and its logs:** `systemctl status <svc>` + `journalctl -u <svc> -n 50`, plus `ss -tulpn` to confirm it's listening on the expected port.

---

## 5. Network Troubleshooting Flow

```
Can't reach a service?
│
├─ 1. Is my network up?          ip addr · ping <gateway> · ping 8.8.8.8
├─ 2. Does the name resolve?     dig <domain>  (fails? → DNS problem)
├─ 3. Is the host reachable?     ping <ip> · traceroute <ip>
├─ 4. Is the port open?          nc -zv <host> <port>
│      refused → service down / wrong port   timeout → firewall
├─ 5. Is the service listening?  ss -tulpn (on the server)
└─ 6. Does the app respond?      curl -I <url> → 2xx/3xx ok · 4xx client · 5xx app
```
⚠️ `ping` failing doesn't always mean the host is down. Many servers (and AWS Security Groups by default) block ICMP. Test the real port with `nc` or `curl`.

---

## 6. Commands Used

| Purpose | Command |
|---|---|
| My IP | `hostname -I` · `ip -brief addr show` |
| Reachability + latency | `ping -c 4 google.com` |
| Route / hops | `traceroute google.com` · `tracepath google.com` |
| Listening ports | `sudo ss -tulpn` |
| DNS lookup | `dig google.com` · `dig +short google.com` · `nslookup google.com` |
| HTTP status | `curl -I https://google.com` · `curl -IL` (follow redirects) |
| Connection states | `netstat -an \| head` · `ss -tan` |
| Port probe | `nc -zv localhost 80` |
| Default gateway | `ip route` |
| DNS config | `cat /etc/resolv.conf` |

---

## 7. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. TCP vs UDP?**
TCP is connection-oriented, reliable, and ordered, with a 3-way handshake (web, SSH, DBs). UDP is connectionless and fast with no guarantees (DNS, streaming, gaming).

**Q2. Which ports do HTTP, HTTPS, SSH, and DNS use?**
80, 443, 22, 53.

**Q3. What does `ping` test, and which protocol does it use?**
Basic L3 reachability and round-trip latency, using ICMP echo (no ports).

**Q4. What is DNS?**
The internet's phonebook: it resolves names (`google.com`) to IPs (`142.250.x.x`). It mostly uses UDP 53.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. Explain the TCP 3-way handshake.**
The client sends **SYN** → the server replies **SYN-ACK** → the client sends **ACK**, and the connection is established.

**Q6. `traceroute` shows `* * *` for some hops. Is the path broken?**
Not necessarily. Those routers may simply not answer probes. If later hops (or the destination) respond, the path works. Only a run of `* * *` **until the end** suggests a block.

**Q7. "Connection refused" vs "connection timed out"?**
Refused = the host answered, but nothing listens on that port. Timed out = no answer at all, usually a firewall/Security Group dropping packets or a routing problem.

**Q8. What does `0.0.0.0:80` mean in `ss -tulpn`?**
The service accepts connections on **all** interfaces on port 80. `127.0.0.1:80` means local connections only.

**Q9. What happens when you type a URL in the browser?**
DNS lookup → TCP handshake → TLS handshake (HTTPS) → HTTP request → server processes it → HTTP response → browser renders the page.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. `curl` says "Could not resolve host" but `ping 8.8.8.8` works. What's wrong?**
The network is up, but DNS is broken. Check `/etc/resolv.conf`, test `dig @8.8.8.8 domain` (works → your resolver is the problem), and check `systemd-resolved`.

**Q11. The site returns 502 Bad Gateway behind nginx. Which layer and what next?**
Application layer: nginx (the proxy) couldn't get a valid response from the backend. Check that the backend is running (`systemctl status app`), that it listens on the port nginx proxies to (`ss -tulpn`), and the nginx `error.log` (`connect() failed (111: Connection refused) while connecting to upstream`).

**Q12. App works on the server (`curl localhost`) but not from outside. Checklist?**
Bind address (`0.0.0.0` vs `127.0.0.1`), OS firewall (`ufw`/`iptables`), cloud Security Group / NACL, the correct public IP/DNS, and `http` vs `https`.

**Q13. What is TTL in `ping` vs TTL in `dig`?**
In `ping`, TTL is the IP **hop limit**: each router decrements it, which helps prevent loops. In `dig`, TTL is how many **seconds** a DNS answer may be cached.

**Q14. Many connections stuck in `TIME_WAIT` / `CLOSE_WAIT`. What does each suggest?**
`TIME_WAIT` = normal after an active close, but a huge number points to high churn (use keep-alive/connection pooling). `CLOSE_WAIT` piling up = the **app isn't closing** sockets after the peer closed: an application bug or leak.

</details>

---

## Key Takeaways
- 🧱 OSI (7) is for **thinking**, TCP/IP (4) is what **runs**. Map each problem to a layer.
- 🔎 `curl -I` gives the fastest end-to-end signal (DNS + TCP + TLS + HTTP in one shot).
- 🚪 **Refused = nothing listening**, **timeout = something blocking**.
- 🧭 `* * *` in traceroute ≠ broken, and ping blocked ≠ host down. Test the real port.
- 📒 DNS fails → resolver/L3 checks. HTTP 500 → the network is fine, read the **app logs**.

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

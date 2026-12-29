# Day 15 – Networking Concepts: DNS, IP, Subnets & Ports

> **Goal:** Understand the building blocks behind every connection: how names become IPs, how IPs and subnets are structured, and how ports route traffic to the right service.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS on WSL2 |
| **Commands** | `dig`, `ip addr show`, `ss -tulpn` |
| **Subnet math** | verified with Python's `ipaddress` module |

<!-- Replace the dig / ip / ss outputs with your own. -->

---

## 📑 Contents
1. [Task 1: DNS – How Names Become IPs](#1-task-1-dns--how-names-become-ips)
2. [Task 2: IP Addressing](#2-task-2-ip-addressing)
3. [Task 3: CIDR & Subnetting](#3-task-3-cidr--subnetting)
4. [Task 4: Ports – The Doors to Services](#4-task-4-ports--the-doors-to-services)
5. [Task 5: Putting It Together](#5-task-5-putting-it-together)
6. [What I Learned](#6-what-i-learned)
7. [Interview Questions](#7-interview-questions)

---

## 1. Task 1: DNS – How Names Become IPs

### What happens when I type `google.com` in a browser?
1. The browser checks its **cache**, then the OS cache and `/etc/hosts`. If the answer is there, it's done.
2. If not, the OS asks the configured **DNS resolver** (ISP, `8.8.8.8`, or the local stub `127.0.0.53`).
3. The resolver walks the hierarchy: **root servers (`.`)** → **TLD servers (`.com`)** → google.com's **authoritative nameservers**, which return the IP.
4. The resolver caches the answer for its **TTL** and returns the IP. The browser then opens a TCP/TLS connection to that IP on port 443.

```
Browser ─▶ OS cache / /etc/hosts ─▶ Resolver ─▶ Root (.) ─▶ .com TLD ─▶ google.com NS
                                       ◀──────────── 142.250.193.206 (cached for TTL) ◀──┘
```

### Record types
| Record | One line |
|---|---|
| **A** | Maps a name to an **IPv4** address (`google.com → 142.250.193.206`) |
| **AAAA** | Maps a name to an **IPv6** address (`google.com → 2404:6800:...`) |
| **CNAME** | An **alias** that points one name to another name (`www.myapp.com → myapp.netlify.app`) |
| **MX** | **Mail server** for the domain, with a priority (`gmail.com → gmail-smtp-in.l.google.com`) |
| **NS** | The **authoritative nameservers** for the domain (who holds the official records) |

Also useful: **TXT** (verification, SPF/DKIM), **PTR** (reverse lookup: IP → name), **SOA** (zone info).

### `dig google.com`
```bash
$ dig google.com

; <<>> DiG 9.18.39-0ubuntu0.24.04.2-Ubuntu <<>> google.com
;; global options: +cmd
;; Got answer:
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 41277
;; flags: qr rd ra; QUERY: 1, ANSWER: 1, AUTHORITY: 0, ADDITIONAL: 1

;; QUESTION SECTION:
;google.com.                    IN      A

;; ANSWER SECTION:
google.com.             187     IN      A       142.250.193.206

;; Query time: 12 msec
;; SERVER: 10.255.255.254#53(10.255.255.254) (UDP)
;; WHEN: Fri Nov 27 19:55:10 IST 2026
;; MSG SIZE  rcvd: 55
```
| Field | Value | Meaning |
|---|---|---|
| **A record** | `142.250.193.206` | the IPv4 address |
| **TTL** | `187` | seconds this answer may be cached |
| `status: NOERROR` | | the lookup succeeded (`NXDOMAIN` = the name doesn't exist) |
| `SERVER ... (UDP)` | `#53` | DNS uses **UDP port 53** |

**Other record types:**
```bash
$ dig +short AAAA google.com
2404:6800:4002:82d::200e
$ dig +short MX google.com
10 smtp.google.com.
$ dig +short NS google.com
ns1.google.com.
ns2.google.com.
ns3.google.com.
ns4.google.com.
$ dig +short CNAME www.github.com
github.com.
```

---

## 2. Task 2: IP Addressing

### What is an IPv4 address?
A **32-bit number** that identifies a device on a network, written as **4 octets** (8 bits each, 0–255) separated by dots.

```
192    .  168    .  1      .  10
11000000.10101000.00000001.00001010      ← 4 × 8 = 32 bits
└───── network part ─────┘└─ host ─┘     (for a /24 network)
```
- Total possible IPv4 addresses: 2³² ≈ **4.3 billion**, which isn't enough. That's why **private IPs + NAT** and **IPv6** (128-bit) exist.
- Every IP has a **network part** (which network) and a **host part** (which device). The subnet mask/CIDR decides where the split is.

### Public vs private
| | **Public IP** | **Private IP** |
|---|---|---|
| Reachable from the internet? | ✅ Yes, globally unique | ❌ No, only inside a local network |
| Assigned by | ISP / cloud provider | your router / VPC (DHCP) |
| Example | `142.250.193.206` (Google), an EC2 public IP | `192.168.1.10` (home Wi-Fi), `172.24.198.37` (WSL), `10.0.1.50` (AWS VPC) |
| How it reaches the internet | directly | through **NAT** (router/NAT gateway translates it to a public IP) |

### Private IP ranges (RFC 1918)
| Range | CIDR | Typical use |
|---|---|---|
| `10.0.0.0` – `10.255.255.255` | `10.0.0.0/8` | large networks, **AWS VPCs** |
| `172.16.0.0` – `172.31.255.255` | `172.16.0.0/12` | Docker (`172.17.0.0/16`), WSL |
| `192.168.0.0` – `192.168.255.255` | `192.168.0.0/16` | home / office routers |

**Special addresses:** `127.0.0.1` (loopback = "this machine") · `0.0.0.0` (all interfaces / "any") · `169.254.x.x` (link-local, e.g. AWS metadata `169.254.169.254`) · `255.255.255.255` (broadcast).

### `ip addr show`
```bash
$ ip addr show
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN group default qlen 1000
    inet 127.0.0.1/8 scope host lo
    inet6 ::1/128 scope host
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq state UP group default qlen 1000
    link/ether 00:15:5d:3a:7c:21 brd ff:ff:ff:ff:ff:ff
    inet 172.24.198.37/20 brd 172.24.207.255 scope global eth0
    inet6 fe80::215:5dff:fe3a:7c21/64 scope link
```
| IP | Private? | Why |
|---|---|---|
| `127.0.0.1/8` | special (loopback) | only reaches this machine |
| `172.24.198.37/20` | ✅ **private** | inside `172.16.0.0/12` (WSL's NAT network) |
| `fe80::...` | link-local IPv6 | only valid on the local link |

📝 `link/ether 00:15:5d:...` is the **MAC address** (Layer 2). `brd` is the broadcast address of the subnet.

---

## 3. Task 3: CIDR & Subnetting

### What does `/24` mean in `192.168.1.0/24`?
The **first 24 bits are the network part**, and the remaining **8 bits are for hosts**. So every address from `192.168.1.0` to `192.168.1.255` is in the same network. The equivalent subnet mask is `255.255.255.0`.

```
/24 → 11111111.11111111.11111111.00000000 = 255.255.255.0
      └──── 24 network bits ────┘└ 8 host bits ┘ → 2⁸ = 256 addresses
```

### Usable hosts
**Formula:** total = 2^(32 − prefix), usable = total − 2. One address is the **network address** (all host bits 0) and one is the **broadcast address** (all host bits 1).

### Filled CIDR table
| CIDR | Subnet Mask | Total IPs | Usable Hosts | Range example |
|---|---|---|---|---|
| **/24** | `255.255.255.0` | **256** | **254** | `192.168.1.0` – `192.168.1.255` |
| **/16** | `255.255.0.0` | **65,536** | **65,534** | `10.0.0.0` – `10.0.255.255` |
| **/28** | `255.255.255.240` | **16** | **14** | `192.168.1.0` – `192.168.1.15` |

**More for reference:**
| CIDR | Mask | Total | Usable | Common use |
|---|---|---|---|---|
| /8 | 255.0.0.0 | 16,777,216 | 16,777,214 | `10.0.0.0/8` private block |
| /26 | 255.255.255.192 | 64 | 62 | small subnet |
| /30 | 255.255.255.252 | 4 | 2 | point-to-point links |
| /32 | 255.255.255.255 | 1 | 1 (single host) | Security Group "My IP" |
| /0 | 0.0.0.0 | all | all | "anywhere" (`0.0.0.0/0`) |

💡 **AWS reserves 5 IPs per subnet** (network, VPC router, DNS, future use, broadcast), so a `/24` subnet in AWS gives **251** usable IPs, not 254.

### Splitting a network: `192.168.1.0/24` → four `/26`
| Subnet | Range | Usable hosts |
|---|---|---|
| `192.168.1.0/26` | .0 – .63 | .1 – .62 (62) |
| `192.168.1.64/26` | .64 – .127 | .65 – .126 (62) |
| `192.168.1.128/26` | .128 – .191 | .129 – .190 (62) |
| `192.168.1.192/26` | .192 – .255 | .193 – .254 (62) |

📝 Adding 2 bits to the prefix (/24 → /26) makes 2² = **4** subnets, each a quarter of the size.

### Why do we subnet? (in my own words)
- **Organisation:** separate web servers, databases, and office devices into their own "neighbourhoods".
- **Security:** put the database in a **private subnet** with no direct internet access, and control traffic between subnets with firewalls/Security Groups.
- **Performance:** smaller networks mean less broadcast noise.
- **Efficient IP use:** give each team or environment just the size it needs (`/28` for 10 servers, not a `/16`).

**Real example (AWS VPC `10.0.0.0/16`):** `10.0.1.0/24` = public subnet (load balancer, bastion) and `10.0.2.0/24` = private subnet (app servers, DB).

---

## 4. Task 4: Ports – The Doors to Services

### What is a port and why do we need it?
An IP address gets traffic to the right **machine**. A **port** (a number from 0 to 65535) gets it to the right **service/application** on that machine. One server can run SSH, a web server, and a database at the same time, each listening on its own port.

> **IP = the building address, port = the apartment number.**

| Range | Name | Example |
|---|---|---|
| 0–1023 | **Well-known** (need root to bind) | 22, 80, 443 |
| 1024–49151 | **Registered** | 3306, 5432, 8080 |
| 49152–65535 | **Ephemeral** (temporary client-side ports) | `172.24.198.37:51834` |

### Common ports
| Port | Service | Protocol |
|---|---|---|
| **22** | **SSH**: secure remote login / `scp` | TCP |
| **80** | **HTTP**: unencrypted web | TCP |
| **443** | **HTTPS**: web over TLS | TCP |
| **53** | **DNS**: name resolution | UDP (+TCP) |
| **3306** | **MySQL / MariaDB** | TCP |
| **6379** | **Redis**: in-memory cache / queue | TCP |
| **27017** | **MongoDB** | TCP |

Also worth knowing: `21` FTP · `25` SMTP · `5432` PostgreSQL · `8080` alternate HTTP / app servers · `3000` Node/Grafana · `9090` Prometheus · `6443` Kubernetes API.

### `ss -tulpn`: matching ports to services
```bash
$ sudo ss -tulpn
Netid State  Recv-Q Send-Q Local Address:Port  Peer Address:Port Process
udp   UNCONN 0      0    127.0.0.53%lo:53         0.0.0.0:*     users:(("systemd-resolve",pid=152,fd=14))
tcp   LISTEN 0      4096 127.0.0.53%lo:53         0.0.0.0:*     users:(("systemd-resolve",pid=152,fd=15))
tcp   LISTEN 0      511        0.0.0.0:80         0.0.0.0:*     users:(("nginx",pid=1830,fd=5))
tcp   LISTEN 0      511           [::]:80            [::]:*     users:(("nginx",pid=1830,fd=6))
```
| Port | Service | Listening on |
|---|---|---|
| **80/tcp** | **nginx** (HTTP) | `0.0.0.0`, all interfaces |
| **53/udp + tcp** | **systemd-resolved** (local DNS stub) | `127.0.0.53`, local only |

---

## 5. Task 5: Putting It Together

### `curl http://myapp.com:8080`: which concepts are involved?
1. **DNS:** `myapp.com` is resolved to an IP (A record) via the resolver on UDP 53, and cached for its TTL.
2. **IP addressing + routing:** the packets travel from my private IP through NAT and routers to the server's **public IP**, and inside the server's network a **subnet**/firewall decides if it's allowed.
3. **Ports + TCP:** a TCP handshake happens to **port 8080** (not the default 80, because it's specified explicitly), where the app must be **listening**. Then an HTTP request goes over plain **HTTP** (no TLS).

### The app can't reach a database at `10.0.1.50:3306`: what do I check first?
1. **Can I reach the port?** From the app server: `nc -zv 10.0.1.50 3306`
   - **Timed out** → network/firewall: Security Group / NACL (is 3306 allowed **from the app's subnet**?), route tables, and whether both are in the same VPC / subnets that can talk.
   - **Connection refused** → the host is reachable but MySQL isn't listening: `systemctl status mysql`, and in `mysqld.cnf` a `bind-address = 127.0.0.1` means local-only. Change it to the private IP or `0.0.0.0`.
   - **Connects** → the network is fine, so it's the app side: wrong host/port in the config, credentials, or MySQL user grants (`'user'@'10.0.2.%'`).
2. `10.0.1.50` is a **private IP**, so the app must be inside the same VPC/network (or connected by VPN/peering). It will never work from the public internet.

---

## 6. What I Learned

1. **DNS is a cached, hierarchical phonebook:** root → TLD → authoritative, with each answer cached for its TTL. A/AAAA map to IPs, CNAME is an alias, MX handles mail, and NS says who's in charge.
2. **CIDR is just "how many bits are the network".** /24 = 256 IPs (254 usable), /16 = 65,536, /28 = 16 (14 usable). Smaller prefix = bigger network. Subnets keep things organised and secure (public vs private).
3. **IP finds the machine, the port finds the service.** When something can't connect, check **DNS → IP/route → firewall → port listening → app**, and the error type (timeout vs refused) tells me where to look.

---

## 7. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. Difference between an A record and a CNAME?**
An A record maps a name directly to an IPv4 address. A CNAME maps a name to **another name**, which is then resolved. You can't put a CNAME at the zone apex (`example.com`) alongside other records.

**Q2. Private IP ranges?**
`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`.

**Q3. How many usable hosts in a /24, and why not 256?**
254: the network address and the broadcast address can't be assigned to hosts.

**Q4. What are ports 22, 443, 3306, 6379?**
SSH, HTTPS, MySQL, Redis.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q5. What is TTL in DNS, and why does it matter during a migration?**
How long resolvers cache a record. Lower it (e.g. to 60 seconds) **before** changing an IP so clients pick up the new IP quickly, then raise it again.

**Q6. Public vs private IP, and how does a private IP reach the internet?**
Private IPs aren't routable on the internet. Outbound traffic goes through **NAT** (a home router, or an AWS NAT Gateway / Internet Gateway with a public IP), which translates the source address.

**Q7. What does `0.0.0.0/0` mean in a Security Group?**
Any IPv4 address, i.e. the whole internet. Fine for HTTP/HTTPS, dangerous for SSH or databases.

**Q8. How many /26 subnets fit in a /24?**
4 (2²), each with 64 IPs (62 usable).

**Q9. What is `/etc/hosts` used for?**
Static, local name → IP mappings that are checked **before** DNS. It's handy for testing (`127.0.0.1 myapp.local`).

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q10. You changed a DNS A record, but some users still hit the old server. Why?**
Their resolvers or browsers have the old answer cached until the TTL expires. Check with `dig @8.8.8.8 domain` and `dig +trace domain`, and wait for or lower the TTL next time.

**Q11. Design subnets for a VPC `10.0.0.0/16` with public and private tiers in 2 AZs.**
For example: public `10.0.1.0/24` + `10.0.2.0/24` (ALB, NAT, bastion), private app `10.0.11.0/24` + `10.0.12.0/24`, and private DB `10.0.21.0/24` + `10.0.22.0/24`. Leave room to grow.

**Q12. An app connects to the DB by IP but fails by hostname. What's wrong?**
DNS: the record is missing or wrong, a private hosted zone isn't associated with the VPC, or `/etc/resolv.conf` is wrong. Test with `dig db.internal` / `getent hosts db.internal`.

**Q13. Why might MySQL be "listening" but still refuse remote connections?**
`bind-address = 127.0.0.1` makes it local-only (`ss -tulpn` shows `127.0.0.1:3306`). Or the MySQL user is only allowed from `localhost`. Or the firewall blocks it.

**Q14. Why do DNS queries use UDP but sometimes TCP?**
UDP is fast for small queries. TCP is used when responses are larger than UDP allows (they arrive truncated, with the TC flag) and for zone transfers (AXFR).

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

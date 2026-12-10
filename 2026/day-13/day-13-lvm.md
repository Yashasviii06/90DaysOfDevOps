# Day 13 – Linux Volume Management (LVM)

> **Goal:** Use LVM to create flexible storage: turn a disk into a Physical Volume, pool it into a Volume Group, carve out a Logical Volume, format and mount it, then **grow it while it's still mounted**.

| | |
|---|---|
| **System** | Ubuntu 24.04 LTS (WSL2 / AWS EC2) |
| **Disk used** | 1 GB virtual disk (`/tmp/disk1.img` → `/dev/loop0`) |
| **Result** | `devops-vg` → `app-data` LV, mounted at `/mnt/app-data`, extended 500M → 700M online |

<!-- Replace the outputs with your own and add your screenshots. Your loop device may be /dev/loop0, /dev/loop1, ... -->

---

## 📑 Contents
1. [What is LVM (and Why)?](#1-what-is-lvm-and-why)
2. [Setup: Root + Virtual Disk](#2-setup-root--virtual-disk)
3. [Task 1: Check Current Storage](#3-task-1-check-current-storage)
4. [Task 2: Create Physical Volume](#4-task-2-create-physical-volume)
5. [Task 3: Create Volume Group](#5-task-3-create-volume-group)
6. [Task 4: Create Logical Volume](#6-task-4-create-logical-volume)
7. [Task 5: Format and Mount](#7-task-5-format-and-mount)
8. [Task 6: Extend the Volume](#8-task-6-extend-the-volume)
9. [Bonus: Persist & Clean Up](#9-bonus-persist--clean-up)
10. [Commands Used](#10-commands-used)
11. [What I Learned](#11-what-i-learned)
12. [Interview Questions](#12-interview-questions)

---

## 1. What is LVM (and Why)?

**Without LVM:** a partition has a fixed size. If `/var` fills up, resizing means downtime, repartitioning, and risk.
**With LVM:** disks go into a **pool**, and you cut flexible volumes from it. You can grow them later, even while mounted, and add new disks to the pool.

```
  Physical disks         /dev/sdb        /dev/sdc         (or /dev/loop0)
        │                   │               │
  [ PV ] Physical Volume   PV              PV             ← pvcreate
        └─────────┬─────────┴───────────────┘
  [ VG ] Volume Group   devops-vg  (one big pool)          ← vgcreate
        ┌─────────┴──────────┐
  [ LV ] Logical Volumes   app-data     db-data            ← lvcreate
        │                    │
  Filesystem (ext4)     mkfs.ext4                          ← mkfs
        │
  Mount point          /mnt/app-data                       ← mount
```

| Layer | Simple meaning | Commands |
|---|---|---|
| **PV** (Physical Volume) | A disk prepared for LVM | `pvcreate`, `pvs`, `pvdisplay` |
| **VG** (Volume Group) | A pool made from one or more PVs | `vgcreate`, `vgs`, `vgextend` |
| **LV** (Logical Volume) | A flexible "partition" cut from the pool | `lvcreate`, `lvs`, `lvextend` |
| **PE** (Physical Extent) | The unit LVM allocates in (default **4 MiB**) | shown in `vgdisplay` |

**Where it's used:** growing `/var/log` or database volumes without downtime, cloud servers (attach a new EBS disk → `vgextend` → `lvextend`), and the default Ubuntu Server install (`ubuntu-vg/ubuntu-lv`).

---

## 2. Setup: Root + Virtual Disk

```bash
sudo -i                                   # become root (prompt changes to #)
apt install -y lvm2                       # if pvcreate is missing

dd if=/dev/zero of=/tmp/disk1.img bs=1M count=1024
losetup -fP /tmp/disk1.img
losetup -a
```
```
/dev/loop0: []: (/tmp/disk1.img)
```
| Command | Meaning |
|---|---|
| `dd if=/dev/zero of=... bs=1M count=1024` | Write 1024 × 1 MiB of zeros → a 1 GB file |
| `losetup -fP file` | Attach the file as a block device (`-f` first free loop device, `-P` scan partitions) |
| `losetup -a` | List attached loop devices → **note the name** (`/dev/loop0`) |

📝 A **loop device** makes a normal file behave like a real disk, so I can practise without a spare disk.

---

## 3. Task 1: Check Current Storage

```bash
# lsblk
NAME  MAJ:MIN RM  SIZE RO TYPE MOUNTPOINTS
loop0   7:0    0    1G  0 loop
sda     8:0    0  256G  0 disk /

# pvs ; vgs ; lvs
(no output, no LVM yet)

# df -h /
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda        252G   14G  226G   6% /
```
📝 `lsblk` shows the new 1 GB `loop0` with no mount point. `pvs`/`vgs`/`lvs` are empty, so there's no LVM on this system yet.

📸 Screenshot: `task1-storage.png`

---

## 4. Task 2: Create Physical Volume

```bash
# pvcreate /dev/loop0
  Physical volume "/dev/loop0" successfully created.

# pvs
  PV         VG Fmt  Attr PSize PFree
  /dev/loop0    lvm2 ---  1.00g 1.00g
```
📝 The disk is now an LVM **PV**: 1 GB in size, all of it free, and not yet in any VG (the `VG` column is empty).

📸 Screenshot: `task2-pv.png`

---

## 5. Task 3: Create Volume Group

```bash
# vgcreate devops-vg /dev/loop0
  Volume group "devops-vg" successfully created

# vgs
  VG        #PV #LV #SN Attr   VSize    VFree
  devops-vg   1   0   0 wz--n- 1020.00m 1020.00m
```
| Column | Meaning |
|---|---|
| `#PV` / `#LV` / `#SN` | number of PVs / LVs / snapshots |
| `wz--n-` | **w**riteable, resi**z**able, **n**ormal allocation |
| `VSize` / `VFree` | pool size / unallocated space |

📝 Why **1020M** and not 1024M? LVM keeps ~4 MiB for its metadata and allocates in 4 MiB extents (255 × 4 MiB = 1020 MiB).

📸 Screenshot: `task3-vg.png`

---

## 6. Task 4: Create Logical Volume

```bash
# lvcreate -L 500M -n app-data devops-vg
  Logical volume "app-data" created.

# lvs
  LV       VG        Attr       LSize   Pool Origin Data%  Meta%  Move Log Cpy%Sync Convert
  app-data devops-vg -wi-a----- 500.00m

# vgs
  VG        #PV #LV #SN Attr   VSize    VFree
  devops-vg   1   1   0 wz--n- 1020.00m 520.00m
```
| Flag | Meaning |
|---|---|
| `-L 500M` | size (absolute) |
| `-n app-data` | name of the LV |
| `devops-vg` | which pool to take it from |

📝 `-wi-a-----` = **w**riteable, **i**nherited allocation, **a**ctive. The pool now has 520M free. The LV is reachable as `/dev/devops-vg/app-data` (also `/dev/mapper/devops--vg-app--data`).

📸 Screenshot: `task4-lv.png`

---

## 7. Task 5: Format and Mount

```bash
# mkfs.ext4 /dev/devops-vg/app-data
mke2fs 1.47.0 (5-Feb-2023)
Discarding device blocks: done
Creating filesystem with 128000 4k blocks and 32000 inodes
Superblock backups stored on blocks:
	32768, 98304
Allocating group tables: done
Writing inode tables: done
Creating journal (4096 blocks): done
Writing superblocks and filesystem accounting information: done

# mkdir -p /mnt/app-data
# mount /dev/devops-vg/app-data /mnt/app-data

# df -h /mnt/app-data
Filesystem                        Size  Used Avail Use% Mounted on
/dev/mapper/devops--vg-app--data  469M   24K  434M   1% /mnt/app-data
```
📝 `mkfs.ext4` puts a filesystem on the raw LV (128000 × 4 KiB = 500 MiB). `mount` attaches it to a folder. `df` shows ~469M usable, because ext4 reserves space for the journal, inode tables, and 5% for root.
💡 In `/dev/mapper/`, every `-` in a VG or LV name is **doubled** (`devops--vg-app--data`), because a single `-` separates the VG from the LV.

```bash
# echo "hello LVM" > /mnt/app-data/test.txt && cat /mnt/app-data/test.txt
hello LVM
```

📸 Screenshot: `task5-mount.png`

---

## 8. Task 6: Extend the Volume

```bash
# lvextend -L +200M /dev/devops-vg/app-data
  Size of logical volume devops-vg/app-data changed from 500.00 MiB (125 extents) to 700.00 MiB (175 extents).
  Logical volume devops-vg/app-data successfully resized.

# df -h /mnt/app-data                 # filesystem doesn't know yet!
/dev/mapper/devops--vg-app--data  469M   24K  434M   1% /mnt/app-data

# resize2fs /dev/devops-vg/app-data
resize2fs 1.47.0 (5-Feb-2023)
Filesystem at /dev/devops-vg/app-data is mounted on /mnt/app-data; on-line resizing required
old_desc_blocks = 1, new_desc_blocks = 1
The filesystem on /dev/devops-vg/app-data is now 179200 (4k) blocks long.

# df -h /mnt/app-data
Filesystem                        Size  Used Avail Use% Mounted on
/dev/mapper/devops--vg-app--data  659M   24K  618M   1% /mnt/app-data

# cat /mnt/app-data/test.txt
hello LVM
```
📝 **Two steps:** `lvextend` grows the **volume** (the container), and `resize2fs` grows the **filesystem** inside it. Until `resize2fs` runs, `df` still shows the old size. It all happened **online**: still mounted, and the data is intact ✅
💡 Shortcut: `lvextend -r -L +200M ...` (`-r` = resize the filesystem too). Use all remaining space with `lvextend -r -l +100%FREE ...`.

| Filesystem | Grow command | Can shrink? |
|---|---|---|
| ext4 | `resize2fs` | ✅ only when **unmounted** |
| xfs | `xfs_growfs /mount/point` | ❌ never |

📸 Screenshot: `task6-extend.png`

---

## 9. Bonus: Persist & Clean Up

**Mount automatically on boot (`/etc/fstab`):**
```bash
# blkid /dev/devops-vg/app-data
/dev/devops-vg/app-data: UUID="3f6c1e2a-...-9b7d" BLOCK_SIZE="4096" TYPE="ext4"

# echo '/dev/devops-vg/app-data  /mnt/app-data  ext4  defaults,nofail  0 2' >> /etc/fstab
# mount -a          # test fstab, with no errors = safe to reboot
```
⚠️ A wrong `/etc/fstab` line can stop a server from booting. Always test with `mount -a`, and use `nofail` for non-critical disks. (Not needed for a temporary loop device.)

**Add more space to the pool later:**
```bash
pvcreate /dev/loop1 && vgextend devops-vg /dev/loop1
```

**Clean up (reverse order):**
```bash
umount /mnt/app-data
lvremove -y /dev/devops-vg/app-data
vgremove devops-vg
pvremove /dev/loop0
losetup -d /dev/loop0
rm /tmp/disk1.img
```

---

## 10. Commands Used

| Purpose | Command |
|---|---|
| Become root | `sudo -i` |
| Virtual disk | `dd if=/dev/zero of=/tmp/disk1.img bs=1M count=1024` |
| Attach as device | `losetup -fP /tmp/disk1.img` · `losetup -a` |
| Inspect | `lsblk` · `df -h` · `pvs` · `vgs` · `lvs` |
| Physical volume | `pvcreate /dev/loop0` |
| Volume group | `vgcreate devops-vg /dev/loop0` |
| Logical volume | `lvcreate -L 500M -n app-data devops-vg` |
| Filesystem | `mkfs.ext4 /dev/devops-vg/app-data` |
| Mount | `mkdir -p /mnt/app-data && mount /dev/devops-vg/app-data /mnt/app-data` |
| Grow LV | `lvextend -L +200M /dev/devops-vg/app-data` |
| Grow filesystem | `resize2fs /dev/devops-vg/app-data` |
| Details | `pvdisplay` · `vgdisplay` · `lvdisplay` |

---

## 11. What I Learned

1. **LVM adds a flexible layer between disks and filesystems:** PV (disk) → VG (pool) → LV (volume) → filesystem → mount point.
2. **Growing storage is two steps:** `lvextend` grows the volume, and `resize2fs` (ext4) or `xfs_growfs` (xfs) grows the filesystem. Both work **online**, with no unmount and no downtime.
3. **Storage problems are solved by adding to the pool:** a new disk → `pvcreate` → `vgextend` → `lvextend -r`. No repartitioning, no data migration. This is how a full `/var` is fixed on real servers.

---

## 12. Interview Questions

<details>
<summary><b>Basic</b></summary>

**Q1. What are PV, VG, and LV?**
PV = a disk/partition initialized for LVM. VG = a pool of one or more PVs. LV = a flexible volume carved from a VG, which you format and mount.

**Q2. Why use LVM instead of plain partitions?**
Resize volumes online, span multiple disks, add disks to a pool without downtime, and take snapshots.

**Q3. How do you see LVM information quickly?**
`pvs`, `vgs`, `lvs` (summary) or `pvdisplay`, `vgdisplay`, `lvdisplay` (details). Plus `lsblk` for the device tree.

</details>

<details>
<summary><b>Intermediate</b></summary>

**Q4. You ran `lvextend` but `df -h` still shows the old size. Why?**
The filesystem wasn't resized. Run `resize2fs` (ext4) or `xfs_growfs` (xfs), or use `lvextend -r` next time.

**Q5. What is a Physical Extent?**
The smallest allocation unit in a VG (default 4 MiB). LV sizes are rounded to whole extents.

**Q6. `-L` vs `-l` in `lvcreate`/`lvextend`?**
`-L` = size in units (`500M`, `+200M`). `-l` = extents or percentages (`100%FREE`, `+50%VG`).

**Q7. How do you make a mount permanent?**
Add it to `/etc/fstab` (preferably by UUID from `blkid`), then test with `mount -a` before rebooting.

</details>

<details>
<summary><b>Advanced / Scenario</b></summary>

**Q8. `/var` is 100% full on a production server using LVM. Walk through the fix.**
Check `vgs` for free space. If there's none, attach a new disk → `pvcreate /dev/sdX` → `vgextend <vg> /dev/sdX`. Then `lvextend -r -L +10G /dev/<vg>/<lv>` and verify with `df -h`. It's all online. Also find and clean what filled it (`du -sh /var/*`).

**Q9. Can you shrink an LV?**
For ext4: yes, but **offline**: unmount → `e2fsck -f` → `resize2fs` to the smaller size → `lvreduce`. The order matters (filesystem first), or you lose data. XFS can't be shrunk at all.

**Q10. What is an LVM snapshot used for?**
A point-in-time copy-on-write image of an LV (`lvcreate -s -L 1G -n snap /dev/vg/lv`). Useful for consistent backups or as a quick rollback before risky upgrades.

**Q11. How does this map to the cloud?**
On EC2 you can grow an EBS volume or attach a new one, then grow the partition/PV (`growpart`, `pvresize`) or `vgextend`, then `lvextend -r`. LVM gives the same flexibility on any disk.

</details>

---
*Part of my #90DaysOfDevOps journey · TrainWithShubham*

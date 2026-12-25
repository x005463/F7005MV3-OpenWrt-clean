# 新机开箱核对（同型号、不同批次）

> 这份是给“又买了一台 F7005MV3，到了准备刷”这种情况用的。
> 目标：**先证明这台能被安全刷，再动手**。所有判断依据都写在这页，不靠记忆、不靠聊天记录。

## 0. 到货当天只做三件事

1. 采一份硬件报告（第 1 节，5 分钟）
2. 做一份全片备份并传回电脑（第 2 节，10 分钟）
3. 把报告发我，我按第 3 节判能不能刷；说可以，再刷

**1 和 2 没做完，不要刷。**

## 1. 采硬件报告

前提：新机只接电源 + 一根网线到电脑（LAN 口）。出厂管理地址 `192.168.1.1`（root 无密码）。
进 shell 的方式见 README「路径 B」（telnet）。进去后，把下面**整段**粘进去，一次回车：

```sh
{
echo "=== report start ==="
echo "--- model"; cat /proc/device-tree/model 2>/dev/null; echo
echo "--- cpuinfo"; head -14 /proc/cpuinfo
echo "--- cmdline"; cat /proc/cmdline
echo "--- mtd"; cat /proc/mtd
echo "--- partitions"; cat /proc/partitions
echo "--- nand"; dmesg | grep -iE "nand|spi|flash|ubi|bad block|bbt" | head -60
echo "--- mtdsysfs"; for m in /sys/class/mtd/mtd*; do echo "$m name=$(cat $m/name 2>/dev/null) size=$(cat $m/size 2>/dev/null) erase=$(cat $m/erasesize 2>/dev/null) ecc=$(cat $m/ecc_strength 2>/dev/null)"; done
echo "--- fingerprint"; dd if=/dev/mtd0 bs=1024 count=128 2>/dev/null | sha256sum
echo "--- mem"; head -3 /proc/meminfo
echo "--- release"; cat /etc/openwrt_release 2>/dev/null; cat /etc/version 2>/dev/null
echo "=== report end ==="
} > /tmp/nd-report.txt 2>&1; cat /tmp/nd-report.txt
```

如果 `/dev/mtd0` 不存在（报错 ⬜ Cannot open），不用重跑，直接把 `cat /proc/mtd` 的原样输出发我。

然后把终端里 `=== report start ===` 到 `=== report end ===` 之间的内容整段复制，存成 `新机报告.txt`。

## 2. 全片备份（必须，只做一次）

```sh
dd if=/dev/mtd0 of=/tmp/whole.bin bs=1M
md5sum /tmp/whole.bin
ls -l /tmp/whole.bin
```

- 大小必须正好 256MiB（268435456 字节）；不够就是没备份成功，重来。
- 传回电脑，任选一种：
  - 有 scp：`scp -O root@192.168.1.1:/tmp/whole.bin .`
  - 只有 tftp：电脑开 tftpd 指向当前目录，设备上 `tftp -p -l /tmp/whole.bin -r whole.bin 【电脑IP】`
  - 都不行：先按第 3 节判为绿线、刷成 OpenWrt 后再用 scp 拉（仅限绿线）
- 电脑上再核一遍：Windows `certutil -hashfile whole.bin MD5`，两边 md5 必须一致。
- 备份存两份（电脑 + U 盘/网盘）。颗粒不同，**只有这台自己的备份能原样写回**，别人的备份不能通用。

## 3. 判定表

### 红线：命中任一条 = 不能用现成 bin

| 检查项 | 红线表现 | 含义 |
| --- | --- | --- |
| 分区段数 | 不是 5 段 | 颗粒/u-boot 不同，偏移不可照拄 |
| kernel 段 | 不是 size 0x1000000 @0x700000 | 同上 |
| ubi 段 | 不是 size 0xE900000 @0x1700000 | 同上 |
| erasesize | 不是 0x20000（128KiB） | 擦除粒度不同，算地址会错 |
| bootweb 指纹 | mtd0 前 128K 的 sha256 不在白名单 | bootweb 不认这台 |
| 坏块 | 落在 kernel 区（0x700000 到 0x1700000） | 写了就起不来 |
| 备份 | 大小/md5/文件不齐 | 没后路 |

已知 bootweb 白名单里有一个指纹前缀：`becab8d8baae720bfd80600863f9272bf2431632aa5245935bc27df86153`（旧机的），新机不一定等于它。

### 绿线：全部满足才能直接刷

- 5 段布局一致：u-boot 3M @0、others 2M @0x300000、parameter tags 2M @0x500000、kernel 16M @0x700000、ubi 233M @0x1700000
- erasesize = 0x20000
- kernel 区无坏块（ubi 区少量坏块可接受）
- 全片备份完成且 md5 两边一致
- bootweb 可用，或系统已是能 SSH 的 OpenWrt

## 4. 结论只可能是三种

- **A 可刷**：红线全无、绿线全中 → 刷 `F7005MV3-clean-install.bin`，勾上“不保留配置”；刷完把 WAN 的 PPPoE 账号改成新位置的。
- **B 需改造**：段数/偏移/erasesize 不同 → 不套现成偏移，按实测 mtd 重算擦写地址；或只用 initramfs/kexec 引导，不碰 u-boot。
- **C 只能 TTL**：bootweb 指纹不在白名单、或系统起不来 → TTL（115200 8N1）连上去 tftpboot 引导 `initramfs.itb`，再 sysupgrade。

## 5. 给助手（下一个我）的执行规则

拿到 `新机报告.txt` 后严格按下列顺序判，不出感觉：

1. `--- mtd`：数段数，逐段把 size 累加，验 offsets 是否为 3M/2M/2M/16M/233M。不一致 → 直接 B。
2. `--- mtdsysfs`：erasesize 不是 0x20000 → B；ecc_strength 与旧机差很多也要记录并说明。
3. `--- fingerprint`：与白名单比，不在 → C（此时不要提“装 bootweb”）。
4. `--- nand`：出现 bad block 且地址落在 0x700000–0x1700000 → B 或 C，不给 A。
5. 备份三项（文件存在 / 256MiB / md5 一致）不齐 → 一律不给 A，先让用户补齐。
6. 1–5 全绿才能输出 A，且必须同时给出三件事：用哪个 Release 文件、勾不勾“不保留配置”、刷完改 PPPoE 账号。
7. 数据缺项、或自己拿不准 → 输出 C（最保守），并点名缺哪一条。

## 6. 报告发我时按这个格式（复制改数字）

```
机型：ZXHN F7005MV3（第二台）
出厂固件：
mtd 段数：
kernel 偏移/大小：
ubi 偏移/大小：
erasesize：
mtd0 前128K sha256：
dmesg 坏块：无 / 有（地址）
全片备份：whole.bin 256MiB md5=
```

最后一句：这台机刷不刷，不看型号，只看上面这份报告。

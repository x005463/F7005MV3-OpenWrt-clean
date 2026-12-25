# 刷机速查（ZXHN F7005MV3 · 本仓库当前版本）

> 只会看这一页就够。下面的地址、口位、密码就是刷完开箱的状态。

## 1. 这台设备刷完是什么样

| 项目 | 值 |
| --- | --- |
| 机型 | 中兴 ZXHN F7005MV3（ZX279133，2×Cortex-A53，512MB RAM / 256MB NAND，无内置 WiFi） |
| 固件 | ImmortalWrt 25.12-SNAPSHOT（本仓库自编译，基线 fxfall/ZWRT），内核 7.3.x |
| 管理地址 | `http://192.168.31.253`（LuCI 80） |
| 登录 | 用户 `root`，密码 `password` |
| WAN | **4 号口（lan4）**，默认 **DHCP**（改成 PPPoE 或静态都行） |
| LAN | lan1（2.5G）/ lan2 / lan3，桥接成 `br-lan` |
| IPv6 | `wan6` 绑 `@wan` + DHCPv6（`reqaddress try` / `reqprefix auto`），LAN 下发 RA + DHCPv6；DHCP / PPPoE / 静态三种 WAN 都能自动跟 |
| 已装服务 | OpenClash（预设 **Redir-Host TUN 混合**）、Lucky（服务菜单里，与兆能 M2 同款页面）、Tailscale、vlmcsd |
| 已移除 | PassWall / PassWall2、AdGuardHome、动态DNS、OpenVPN、SMB/CIFS 与网络共享、FTP、PON 光口接入、IPTV 专网、NPU 智能流控、flowproxy、prism、lumen |

判断现在是不是本固件：`ssh root@192.168.31.253 uname -r`，返回 7.3.x 就是。

## 2. Release 里的文件怎么选

| 文件 | 用途 |
| --- | --- |
| F7005MV3-keep-config.bin | **日常升级**：已经在跑本固件的设备，升级后保留你改过的所有配置 |
| F7005MV3-clean-install.bin | **一键重刷**：新设备或想回出厂状态，刷完直接是这套完整配置 |
| immortalwrt-zte-zx279133-zte_f7005mv3-squashfs-sysupgrade.bin | 原始包，和上面两个**是同一个镜像**，脚本/自动化用 |
| immortalwrt-zte-zx279133-zte_f7005mv3-initramfs.itb | 救砖用，U-Boot tftpboot 起来后再 sysupgrade |
| sha256sums | 校验用，刷前必须对一遍 |

两个 bin 内容完全一样（sha256 相同），**区别只在刷的时候勾不勾“不保留配置”**。

## 3. 刷之前必须做的 3 件事

1. 导出一份配置备份：LuCI → 系统 → 备份/升级 → 生成备份（或 `cfg-export`）。
2. 记下 WAN 的拨号账号密码（如果用 PPPoE）。
3. 核对 sha256：下载后与 Release 的 sha256sums 比对，一致才刷。

## 4. 三种刷法

**A. LuCI 网页刷（最省事）**
1. 电脑接 lan1，打开 `http://192.168.31.253`，root / password。
2. 系统 → 备份/升级 → 刷写新的固件 → 选 bin。
3. 日常升级不勾“不保留配置”；想回出厂就勾上。
4. 等 2~4 分钟自动重启，中途断页正常，别断电。

**B. SSH 命令行**
```
scp -O 固件.bin root@192.168.31.253:/tmp/fw.bin
ssh root@192.168.31.253 'sysupgrade -v /tmp/fw.bin'      # 保留配置
ssh root@192.168.31.253 'sysupgrade -n -v /tmp/fw.bin'   # 清空重刷
```
设备没有 sftp-server，`scp` 必须加 `-O`。

**C. bootweb（救砖 / 新机）**
1. 电脑网口设 `192.168.9.2/24`，网线接设备，上电按住 Reset 3~4 秒。
2. 浏览器开 `http://192.168.9.1`，选 sysupgrade.bin 上传 → 确认 → 等写完重启。
3. bootweb 只写 `kernel(16M) + ubi(233M)`，不动 u-boot / env / others / parameter tags，所以能反复救。

## 5. 固件内恢复（不用电脑也能回去）

- **原地重刷**：LuCI → 系统 → 备份/升级 → 上传任意本仓库 bin，勾“不保留配置”即恢复出厂状态。
- **在线升级**：`ssh root@192.168.31.253 'fw-update -c'` 查最新版；`fw-update` 直接升级并保留配置。
- **回到原厂**：用你自己的全片备份按分区回写（备份里带 `SHA256SUMS.txt`，mtd 表见 README）。
- **配置搬家**：`cfg-export` 导出，刷完后 `cfg-import /tmp/f7005-config-xxx.tar.gz` 还原。

## 6. 刷完验收 5 条

```
ssh root@192.168.31.253 'uname -r; cat /proc/loadavg; uci get network.wan.proto; uci get network.wan.device'
ssh root@192.168.31.253 'ifstatus wan6 | grep -E "up|address" | head -5'
ssh root@192.168.31.253 'nslookup www.baidu.com 127.0.0.1 | head -6'
ssh root@192.168.31.253 'ping -6 -c 2 2400:3200::1'
ssh root@192.168.31.253 'ls /usr/lib/lua/luci/controller/lucky.lua && uci get openclash.config.en_mode'
```
期望：内核 7.3.x；load 1 分钟 < 2.0；wan.proto=dhcp、wan.device=lan4；wan6 有 v6 地址（`up:true`）；百度能解析；IPv6 ping 通；`openclash.config.en_mode` 为 `redir-host-mix`。

## 7. OpenClash 首次使用（三步）

1. LuCI → 服务 → OpenClash → 配置文件订阅：填订阅地址并更新。
2. 版本更新 → 一键更新（拉 mihomo 内核；镜像里**没有**内置 60MB 核心，rootfs 只有 22MB）。
3. 全局设置里确认「运行模式 = Redir-Host（TUN-混合）」，启用。

## 8. 已知坑（实测）

1. 自愈脚本 `net-doctor` / `health-log` 判断 WAN 地址时**先看 pppoe-wan 再看 lan4**；只看 lan4 会在 PPPoE 下误判“WAN 没地址”，反复重拨 → 断网。
2. 换 WAN 协议后如果 v6 没了，先看 `uci get network.wan6.device` 是不是 `@wan`；写成 `lan4` 在 PPPoE 下必然丢 v6。
3. 镜像 rootfs 只有 22MB，装不下 mihomo 核心和顺手塞的软件包；要加东西只能改构建配置重编。
4. 别在设备上 `grep -r /`：CPU 弱，一跑就假死。
5. bootweb 的 mesh 指纹只认已知机型，自绘镜像要用环境变量 `F7005_BASE_SHA256` 覆盖。

## 9. 报障时给这三样

1. 现在能不能上网 / 能不能 SSH 进 `192.168.31.253` / 有没有动过 WAN 协议或 wan6。
2. `cat /root/health.log | tail -20`（每 2 分钟一行，load / 内存 / WAN / DNS / clash 状态）。
3. `cat /tmp/net-doctor.log | tail -20`。

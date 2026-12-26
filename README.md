# F7005MV3-OpenWrt（干净构建仓）

中兴 F7005MV3（ZXIC ZX279133，aarch64）ImmortalWrt 自编译工程。上游为 [fxfall/ZWRT](https://github.com/fxfall/ZWRT)。

**本仓不含任何账号、密码、订阅链接、密钥、现网配置**——可以随时公开，公开编译也不会泄露任何东西。

## 默认值

| 项目 | 默认 |
|---|---|
| LAN | `192.168.101.253`，网口 lan1/lan2/lan3（改网段只需动 `files/etc/uci-defaults/98-f7005-net` 里的 `LAN_IP`） |
| WAN | lan4（4 号口），DHCP |
| IPv6 | `wan6` 绑 `@wan` + DHCPv6，DHCP/PPPoE/静态三种 WAN 都能自动跟随 |
| 登录 | `root` / `password`（首次启动由 `files/etc/uci-defaults/99-root-password` 写入，登录后请 `passwd` 改掉） |
| OpenClash | 已预置 fake-ip 运行模式、不代理路由器自身流量、开启自定义 fake-ip 过滤；**不含 mihomo 内核与 Geo 库**，刷完用 `f7005-setup core` 装核心 |
| Tailscale | 防火墙已内置 `tailscale` 区域与 lan↔tailscale 双向转发；**登录态与节点密钥不进固件** |
| 包清单 | `zte.config`（唯一真源） |

## 编译

Actions → **ZXIC全系** → Run workflow。

- 只在手动触发时编译（`workflow_dispatch`）；定时编译已注释，需要时自己打开。
- 已开 ccache 缓存 + 同分支并发取消，二次编译省一半以上时间。
- 私有仓库消耗 Actions 免费额度（2000 分钟/月），公开仓库免费不限量；本仓内容无凭据，可临时公开编译再转回私有。

## 刷完还差什么

固件已经把「无状态」的部分都带上了：LAN 地址、firewall 的 tailscale 区域、OpenClash 的 fake-ip 参数、fake-ip 过滤名单里的 Tailscale 域名。剩下四步必须人工做，因为都带密钥或体积过大：

1. **装 mihomo 内核**：`f7005-setup core /tmp/mihomo.gz`（内核 60 MB 左右，放不进 squashfs）
2. **导入订阅并启动 OpenClash**：机场配置含账号密码，不入仓库
3. **登录 Tailscale**：`f7005-setup ts <一次性 authkey> 192.168.101.0/24`
4. **控制台点两下**：批准子网路由、关闭该节点的 key expiry

`f7005-setup status` 可一次看完内核、OpenClash、Tailscale、Lucky 的状态。

## 私有配置怎么进固件

真实宽带账号、无线密码、订阅、证书等**不进仓库**：

1. 本地建 `backup-overlay/`，目录结构与固件根目录一致（如 `backup-overlay/etc/config/network`）；
2. `.gitignore` 已忽略它，不会被提交；
3. 需要打进固件时，本地构建或临时代码叠加，云端 Actions **默认不含**。

## 刷机

bootweb：断电 → 按住 Reset 上电 4 秒 → 浏览器打开 `192.168.9.1` → 上传 `*-squashfs-sysupgrade.bin`。详见 `FLASH-GUIDE.md`。

> 注意：本仓固件**不再**把 192.168.3.253 的现网配置打进去；原 `backup-overlay/` 与 `docs/` 里的配置导出、记录文档已移出仓库，仅在本地留存。

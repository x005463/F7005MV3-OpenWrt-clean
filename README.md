# F7005MV3-OpenWrt（干净构建仓）

中兴 F7005MV3（ZXIC ZX279133，aarch64）ImmortalWrt 自编译工程。上游为 [fxfall/ZWRT](https://github.com/fxfall/ZWRT)。

**本仓不含任何账号、密码、订阅链接、密钥、现网配置**——可以随时公开，公开编译也不会泄露任何东西。

## 默认值

| 项目 | 默认 |
|---|---|
| LAN | `192.168.31.253`，网口 lan1/lan2/lan3 |
| WAN | lan4（4 号口），DHCP |
| IPv6 | `wan6` 绑 `@wan` + DHCPv6，DHCP/PPPoE/静态三种 WAN 都能自动跟随 |
| 登录 | `root` / `password`（首次启动由 `files/etc/uci-defaults/99-root-password` 写入，登录后请 `passwd` 改掉） |
| OpenClash | 已预置 Redir-Host + TUN 混合模式；**不含 mihomo 内核与 Geo 库**，刷完在页面点"一键更新核心" |
| 包清单 | `zte.config`（唯一真源） |

## 编译

Actions → **ZXIC全系** → Run workflow。

- 只在手动触发时编译（`workflow_dispatch`）；定时编译已注释，需要时自己打开。
- 已开 ccache 缓存 + 同分支并发取消，二次编译省一半以上时间。
- 私有仓库消耗 Actions 免费额度（2000 分钟/月），公开仓库免费不限量；本仓内容无凭据，可临时公开编译再转回私有。

## 私有配置怎么进固件

真实宽带账号、无线密码、订阅、证书等**不进仓库**：

1. 本地建 `backup-overlay/`，目录结构与固件根目录一致（如 `backup-overlay/etc/config/network`）；
2. `.gitignore` 已忽略它，不会被提交；
3. 需要打进固件时，本地构建或临时代码叠加，云端 Actions **默认不含**。

## 刷机

bootweb：断电 → 按住 Reset 上电 4 秒 → 浏览器打开 `192.168.9.1` → 上传 `*-squashfs-sysupgrade.bin`。详见 `FLASH-GUIDE.md`。

> 注意：本仓固件**不再**把 192.168.3.253 的现网配置打进去；原 `backup-overlay/` 与 `docs/` 里的配置导出、记录文档已移出仓库，仅在本地留存。

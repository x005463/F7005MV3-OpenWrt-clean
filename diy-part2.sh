#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Modify default IP
#sed -i 's/192.168.1.1/192.168.50.5/g' package/base-files/files/bin/config_generate

# Modify default theme
#sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate

# ===== USB WiFi / 随身 WiFi：本构建不再包含 =====
# 精简版：不编译 RNDIS 随身 WiFi 与 AIC8800/RT2800 USB 无线网卡，
# 对应的内核补丁与驱动补丁不再注入。

# ===== Lucky（gdy666 官方源；ZWRT 默认 feeds 不含此包）=====
if [ ! -d package/luci-app-lucky ]; then
  git clone --depth 1 https://github.com/gdy666/luci-app-lucky package/luci-app-lucky || true
fi

# ===== Ruby：关闭 YJIT，切断 host rust 依赖 =====
# aarch64 上 RUBY_ENABLE_YJIT 默认 y，会把 rust/host 拉进 PKG_BUILD_DEPENDS；
# rust 1.96 构建时要下载 ci-artifacts 上的 LLVM 预编译包（已 404），必然失败。
# OpenClash 只把 ruby 当脚本解释器，用不到 JIT。
if [ -f feeds/packages/lang/ruby/Makefile ]; then
  sed -i 's#RUBY_ENABLE_YJIT:rust/host##' feeds/packages/lang/ruby/Makefile
  sed -i '/^[[:space:]]*CONFIGURE_ARGS += --disable-jit-support$/a CONFIGURE_ARGS += --disable-yjit' feeds/packages/lang/ruby/Makefile
  grep -q '^CONFIGURE_ARGS += --disable-yjit' feeds/packages/lang/ruby/Makefile || \
    sed -i 's#^PKG_BUILD_DEPENDS:=#CONFIGURE_ARGS += --disable-yjit\nPKG_BUILD_DEPENDS:=#' feeds/packages/lang/ruby/Makefile
  echo "ruby: YJIT 已关闭，host rust 依赖已移除"
fi

# ===== 精简 PON 光口接入 / NPU 智能流控 =====
# 用户明确不要 luci-app-zte-pon（PON 光口接入）与 npu-qos/sqm-npu-policy（NPU 智能流控）。
# 仅改 .config 无效：这两个由 target/linux/zte/image/*.mk 的 DEVICE_PACKAGES
# （ZTE_ONU_COMMON_PACKAGES）强制选中，make defconfig 一定会把它们拉回来，
# 所以必须从设备包列表源头摘掉。
for mk in target/linux/zte/image/*.mk; do
  sed -i -e 's/ luci-app-zte-pon luci-i18n-zte-pon-zh-cn//g' \
         -e 's/ luci-app-zte-sqm luci-i18n-zte-sqm-zh-cn//g' \
         -e '/npu-qos sqm-npu-policy/d' "$mk"
done
if grep -rq "luci-app-zte-pon\|luci-app-zte-sqm\|npu-qos" target/linux/zte/image/; then
  echo "!! 设备包列表仍有 PON/NPU 残留"; grep -rn "luci-app-zte-pon\|luci-app-zte-sqm\|npu-qos" target/linux/zte/image/
else
  echo "PON 光口接入 / NPU 智能流控 已从设备包列表移除"
fi

# ===== 同上：Config.in 里还有 select 强制把 PON/NPU 包重新拽回来 =====
# ZTE_ZX279133_ONU_PON_DEPS 默认由 DEFAULT_kmod-zte-npu-pon 打开，会 select
# luci-app-zte-pon；SQM_DEPS 同理 select npu-qos / sqm-npu-policy / luci-app-zte-sqm。
# Kconfig 的 select 优先级高于 .config 里的 "is not set"，只能从源头删掉这几行。
CI=target/linux/zte/image/Config.in
if [ -f "$CI" ]; then
  sed -i -e '/select PACKAGE_luci-app-zte-pon/d' \
         -e '/select PACKAGE_luci-app-zte-sqm/d' \
         -e '/select PACKAGE_npu-qos/d' \
         -e '/select PACKAGE_sqm-npu-policy/d' "$CI"
  echo "Config.in: PON 光口接入 / NPU 流控 select 已删除"
  grep -n "zte-pon\|npu-qos\|zte-sqm" "$CI" || true
fi

#!/bin/sh
# ============================================================
# install-apt.sh — Cloud LTE OS 安装 apt 支持 (Ubuntu chroot)
# ============================================================
# 用法: sh install-apt.sh [rootfs.tar.gz]
# 作用:
#   1. 解压 Ubuntu rootfs 到 /opt/ubuntu-rootfs
#   2. 安装 apt 命令 (chroot 封装) 到 /usr/bin/apt
#   3. 保留 deep 管理器 (不动)
# ============================================================

set -e
SRC="${1:-/tmp/cloudlte-apt-rootfs.tar.gz}"
UBUNTU_ROOT=/opt/ubuntu-rootfs

echo "=== ☁️ Cloud LTE OS + apt (Ubuntu chroot) ==="

# 1. 解压 Ubuntu rootfs
if [ -x "$UBUNTU_ROOT/usr/bin/apt" ]; then
    echo "✅ Ubuntu rootfs 已存在, 跳过解压"
else
    echo "[1/3] 解压 Ubuntu rootfs..."
    mkdir -p "$UBUNTU_ROOT"
    # 解到临时目录，校验通过后整体替换：解压中断不会留下半个 rootfs，
    # 也绝不会写到运行中的 /（旧版本这里有一个 -C / 的分支，会覆盖宿主系统）
    TMP_ROOT="$UBUNTU_ROOT.tmp.$$"
    rm -rf "$TMP_ROOT"; mkdir -p "$TMP_ROOT"
    tar xzf "$SRC" -C "$TMP_ROOT" --strip-components=1 --wildcards 'cloudlte-ubuntu-rootfs/*' 2>/dev/null || \
    tar xzf "$SRC" -C "$TMP_ROOT" --strip-components=1 2>/dev/null || true
    if [ -x "$TMP_ROOT/usr/bin/apt" ]; then
        rm -rf "$UBUNTU_ROOT"
        mv "$TMP_ROOT" "$UBUNTU_ROOT"
        echo "✅ rootfs: $(du -sh $UBUNTU_ROOT | cut -f1)"
    else
        rm -rf "$TMP_ROOT"
        echo "❌ 解压失败（或 tarball 不含 usr/bin/apt），未改动现有系统"
        exit 1
    fi
fi

# 2. 安装 apt 命令
echo "[2/3] 安装 apt 命令 (chroot 封装)..."
install -m 755 /tmp/apt "$UBUNTU_ROOT/../../usr/bin/apt" 2>/dev/null || \
install -m 755 /tmp/apt /usr/bin/apt
ln -sf /usr/bin/apt /usr/bin/apt-get 2>/dev/null
ln -sf /usr/bin/apt /usr/bin/apt-cache 2>/dev/null
ln -sf /usr/bin/apt /usr/bin/apt-mark 2>/dev/null
echo "✅ apt 命令已安装"

# 3. 验证
echo "[3/3] 验证..."
chmod +x /usr/bin/apt 2>/dev/null || true
if [ -x "$UBUNTU_ROOT/usr/bin/apt-get" ]; then
    echo "✅ apt 就绪! 用法:"
    echo "   apt update          # 刷新软件源"
    echo "   apt install curl    # 安装软件 (Ubuntu 生态)"
    echo "   apt shell           # 进入 Ubuntu chroot"
    echo "   deep install htop   # deep 管理器照常使用"
else
    echo "⚠️  rootfs 的 apt 缺失, 请检查"
fi

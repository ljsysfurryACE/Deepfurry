# ⚠️ 旧镜像安全警告

## 结论

2026-11-28 之前构建的所有 Cloud LTE / Deepfurry 镜像，**都带有一个会破坏宿主系统的 bug**。
不要在有数据分区的机器上直接启动它们。

## 问题是什么

`init.sh` 里的这段：

```sh
if [ -f /mnt/data/apt/ubuntu-rootfs.tar.gz ] && [ ! -d "$APT_ROOT/usr/bin" ]; then
    mkdir -p "$APT_ROOT"
    tar xzf /mnt/data/apt/ubuntu-rootfs.tar.gz -C / --strip-components=1 ...
fi
```

两处错误叠加：

1. `-C /` 把 rootfs 解到**正在运行的根文件系统**，而不是 `$APT_ROOT`
2. 因为解到了 `/`，`$APT_ROOT/usr/bin` 永远不会存在，判据永远成立

后果：只要数据分区上有 `apt/ubuntu-rootfs.tar.gz`，**每次开机都会重刷一遍宿主系统**，
表现是系统文件被替换、包管理混乱、配置被覆盖，严重时无法启动。

`apt-ubuntu/install-apt.sh` 里有同一个问题的第二个副本（兜底分支也是 `-C /`）。

## 受影响的文件（本仓库内）

| 文件 | 说明 |
|---|---|
| `initrd.img` | 内含旧 `init.sh`，**影响最大** |
| `deepfurry_uefi.img` | 旧 UEFI 镜像 |
| `deepfurry_uefi_v2.img` … `v7.img` | 旧 UEFI 镜像各版本 |
| `deepfurry_v8.1.img` / `deepfurry_v8.2.img` | 旧 BIOS/整盘镜像 |
| `cloudlte_v8.2.img` | 旧镜像 |
| `deepfurry-7.1.5-installer.iso` | 旧安装 ISO |
| `deepfurry-7.1.5-v8.1-installer.iso` | 旧安装 ISO |

## 已修复

- `d0a127e` — `init.sh`：解压目标改为 `$APT_ROOT`，先解临时目录校验 `usr/bin/apt` 再整体替换，
  并拒绝 `APT_ROOT` 为空或 `/` 的情况
- `a0ca347` — `apt-ubuntu/install-apt.sh`：删掉 `-C /` 的兜底分支，同样改为临时目录 + 校验

**修复只在源码里。上面列出的镜像文件本身没有变化，仍然是坏的。**

## 现在该怎么做

```
一、要重新分发 → 用修复后的源码重新构建，不要发旧文件
二、手上已有旧镜像 → 不要再插到有数据分区的机器上启动
三、已经被覆盖过的机器 → 重新安装系统，不要尝试在原系统上修补
四、只是要试用 → 用没有数据分区的裸盘、或虚拟机，且不要放 ubuntu-rootfs.tar.gz 进去
```

## 复核方式

```sh
# 解出 initrd 里的 init.sh 检查是否还有 -C /
mkdir -p /tmp/chk && cd /tmp/chk
zcat /path/to/initrd.img | cpio -idmv 2>/dev/null
grep -n 'tar .*-C /' init || echo "OK: 没有 -C /"
```

# fmwrt-build

通过 GitHub Actions 从 **FanchmWrt 25.12.6**（`fanchmwrt/fanchmwrt` 分支 `fanchmwrt-25.12.6`）自动编译小米路由器固件。**一个仓库，两条独立的编译工作流**，互不影响，可单独触发、单独发版。

> 由原 `fmwrt-r1c-build` 与 `fmwrt-r3g-build` 两个仓库合并而来；两条工作流的编译步骤、配置和发布 tag 均保持不变。

## 两条编译脚本

| 设备 | 工作流文件 | 设备配置文件 | feeds | 目标平台 / 设备 | Release tag | 产物匹配 |
|---|---|---|---|---|---|---|
| 小米 R1C / MiWiFi Mini（MT7620A + MT7612EN，128MB RAM / 16MB Flash） | `.github/workflows/build-r1c.yml` | `config/r1c.config` | `config/feeds.conf.default`（GitHub 镜像 + 锁定 commit） | `ramips/mt7620` · `xiaomi_miwifi-mini` | `r1c-25.12.6` | `*xiaomi_miwifi-mini*` |
| 小米 R3G 一代（MT7621A + MT7603E + MT7612E，256MB RAM / 128MB NAND） | `.github/workflows/build-r3g.yml` | `r3g.config` | `feeds-r3g.conf`（immortalwrt 25.12 + openwrt 25.12 + fanchmwrt-packages） | `ramips/mt7621` · `xiaomi_mi-router-3g` | `r3g-25.12.6` | `*xiaomi_mi-router-3g*` |

R3G 工作流额外会把仓库根目录的 `relay-*` 扁平文件组装成 `openwrt/package/luci-app-opassistant-relay` 随固件编入，并在 `dist/` 里额外产出 `luci-app-opassistant-relay-*.apk`。

## 目录结构

```text
.
├── .github/workflows/
│   ├── build-r1c.yml              # R1C 编译脚本（独立并发组 build-r1c）
│   └── build-r3g.yml              # R3G 编译脚本（独立并发组 build-r3g）
├── config/
│   ├── r1c.config                 # R1C .config 种子
│   └── feeds.conf.default         # R1C feeds
├── r3g.config                     # R3G .config 种子
├── feeds-r3g.conf                 # R3G feeds
├── relay-Makefile                 # ↓ OPAssistant 云中转插件源码（R3G 编入固件）
├── relay-config-opassistant-relay
├── relay-initd-opassistant-relay
├── relay-bin-opassistant-relay-agent
├── relay-controller-opassistant_relay.lua
└── relay-cbi-opassistant_relay.lua
```

## 触发方式

**只编其中一台**：Actions 页面 → 左侧选对应工作流 → `Run workflow`。

| 工作流 | 触发条件 |
|---|---|
| Build Xiaomi R1C FanchmWrt | 手动触发；或推送改动到 `.github/workflows/build-r1c.yml`、`config/**` 时自动触发 |
| Build Xiaomi R3G FanchmWrt | 手动触发；或推送改动到 `.github/workflows/build-r3g.yml`、`r3g.config`、`feeds-r3g.conf`、`relay-*` 时自动触发 |

> 推送 R1C 的文件只会触发 R1C，推送 R3G 的文件只会触发 R3G（两条工作流 `paths` 互不重叠，`concurrency.group` 各自独立，不会互相取消）。

## 编译流程（两条工作流一致）

1. 清理 runner 磁盘（删 Android SDK / .NET / GHC 等预装大目录），安装 OpenWrt 编译依赖
2. 浅克隆 `fanchmwrt/fanchmwrt`（`fanchmwrt-25.12.6`），写入对应 feeds（R3G 另外拷入 `relay-*` 组装插件包）
3. `./scripts/feeds update -a && ./scripts/feeds install -a`
4. 写入对应 `.config` 种子并 `make defconfig`，打印关键配置校验
5. `make download` 下载源码 tarball（并发失败自动串行重试）
6. `make -j$(nproc) V=s` 编译固件
7. 收集 `dist/`：固件镜像、`sha256sums`、`.manifest`（R3G 含插件 apk、`build.log`、`r3g.config.resolved`）
8. 上传 workflow artifact（保留 30 天）并发布/更新 GitHub Release（R1C → `r1c-25.12.6`，R3G → `r3g-25.12.6`）

## 产物（Releases）

统一 Release 页面：`https://github.com/free412946999-1/fmwrt-build/releases`

- **R1C**（tag `r1c-25.12.6`）：`openwrt-ramips-mt7620-xiaomi_miwifi-mini-squashfs-sysupgrade.bin` 等 `*xiaomi_miwifi-mini*` 镜像 + `sha256sums`
- **R3G**（tag `r3g-25.12.6`）：
  - `openwrt-ramips-mt7621-xiaomi_mi-router-3g-squashfs-sysupgrade.bin`（系统内升级用）
  - `openwrt-ramips-mt7621-xiaomi_mi-router-3g-initramfs-kernel.bin`（过渡/救砖用）
  - `openwrt-ramips-mt7621-xiaomi_mi-router-3g.manifest`、`sha256sums`
  - `luci-app-opassistant-relay-*.apk`（单独插件包，可给已装 FanchmWrt 的 R3G 补装）

## 刷写提示（风险自负）

- **已在 OpenWrt / FanchmWrt 系统**：LuCI → 系统 → 备份/升级 → 刷写 sysupgrade 镜像（跨版本或从原厂切换时不要勾选保留配置）；或 SSH：`sysupgrade -n /tmp/xxx-squashfs-sysupgrade.bin`
- **R1C**：已装 Breed（`breed-mt7620-xiaomi-mini.bin`）可进 Breed Web 控制台刷写；原厂固件需先开 SSH 再刷 Breed；16MB 闪存紧张，rootfs 超过 15872k 会在打包阶段报错，需要裁剪默认包
- **R3G**：原厂固件需先开启 SSH（开发版固件/漏洞脚本）再 `mtd` 写入或刷 Breed；仅适用于 R3G 一代（NAND 128MB，`xiaomi_mi-router-3g`），R3G v2 是 16MB NOR（`xiaomi_mi-router-3g-v2`），固件不通用
- 首次启动默认管理地址 `192.168.1.1`，root 无密码（R3G）

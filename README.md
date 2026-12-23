# fmwrt-build

通过 GitHub Actions 从 **FanchmWrt 25.12.6**（`fanchmwrt/fanchmwrt` 分支 `fanchmwrt-25.12.6`）自动编译路由器固件（小米 R1C / R3G、360 C301）。**一个仓库，三条独立的编译工作流**，互不影响，可单独触发、单独发版。

> 由原 `fmwrt-r1c-build` 与 `fmwrt-r3g-build` 两个仓库合并而来；两条工作流的编译步骤、配置和发布 tag 均保持不变。

## 三条编译脚本

| 设备 | 工作流文件 | 设备配置文件 | feeds | 目标平台 / 设备 | Release tag | 产物匹配 |
|---|---|---|---|---|---|---|
| 小米 R1C / MiWiFi Mini（MT7620A + MT7612EN，128MB RAM / 16MB Flash） | `.github/workflows/build-r1c.yml` | `config/r1c.config` | `config/feeds.conf.default`（GitHub 镜像 + 锁定 commit） | `ramips/mt7620` · `xiaomi_miwifi-mini` | `r1c-25.12.6` | `*xiaomi_miwifi-mini*` |
| 小米 R3G 一代（MT7621A + MT7603E + MT7612E，256MB RAM / 128MB NAND） | `.github/workflows/build-r3g.yml` | `r3g.config` | `feeds-r3g.conf`（immortalwrt 25.12 + openwrt 25.12 + fanchmwrt-packages） | `ramips/mt7621` · `xiaomi_mi-router-3g` | `r3g-25.12.6` | `*xiaomi_mi-router-3g*` |

| 360 安全路由器 C301（AR9344 + QCA988x 5G + 2.4G ath9k，128MB RAM / 16MB Flash） | `.github/workflows/build-c301.yml` | `c301.config` | `feeds-c301.conf`（GitHub 镜像 + 锁定 commit，含 fanchmwrt-packages 锁定） | `ath79/generic` · `qihoo_c301` | `c301-25.12.6` | `*qihoo_c301*` |

R3G 工作流额外会把仓库根目录的 `relay-*` 扁平文件组装成 `openwrt/package/luci-app-opassistant-relay` 随固件编入，并在 `dist/` 里额外产出 `luci-app-opassistant-relay-*.apk`。

**C301 工作流**是「去审计 + 精简扩展」版：

- **去掉上网审计**：不编译 `luci-app-fwx-record`、`luci-app-fwx-record-whitelist`；编译前打补丁把 fwxd 的 `fwx.config` 里 `record.enable` 默认置 `0`、`rule_manager.lua` 强制 `record_enable=0`、`set_record_base` 接口强制 `enable=0`、不再安装 `/etc/config/fwx_record`；仪表盘 `Online App` 磁贴改为跳转「应用过滤」（不再 404）
- **精简版额外功能**（只保留 4 项）：ksmbd 网络共享（SMB）、p910nd（USB 打印机共享）、wifischedule 无线定时开关、luci-app-commands（网页执行命令）；其余保持 FanchmWrt 默认 router 包集（含 fwx 防火墙/应用过滤/流量统计等）

## 目录结构

```text
.
├── .github/workflows/
│   ├── build-r1c.yml              # R1C 编译脚本（独立并发组 build-r1c）
│   ├── build-r3g.yml              # R3G 编译脚本（独立并发组 build-r3g）
│   ├── build-c301.yml             # C301 编译脚本（独立并发组 build-c301，去审计 + 精简扩展）
│   └── check-c301-upstream.yml    # C301 上游更新定时检查（每天 01:23 北京时间）
├── config/
│   ├── r1c.config                 # R1C .config 种子
│   └── feeds.conf.default         # R1C feeds
├── r3g.config                     # R3G .config 种子
├── feeds-r3g.conf                 # R3G feeds
├── c301.config                    # C301 .config 种子（去审计 + 扩展功能包）
├── feeds-c301.conf                # C301 feeds（锁定 commit）
├── upstream-c301.txt              # 最近一次成功编译的 fanchmwrt-25.12.6 上游 commit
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
| Build Qihoo C301 FanchmWrt (No-Audit Slim) | 手动触发；或推送改动到 `.github/workflows/build-c301.yml`、`c301.config`、`feeds-c301.conf` 时自动触发 |
| Check FanchmWrt upstream update (C301) | 每天 UTC 17:23（北京时间 01:23）定时用 `git ls-remote` 比对 `fanchmwrt/fanchmwrt` 的 `fanchmwrt-25.12.6` 分支与 `upstream-c301.txt`；有更新则自动 `gh workflow run build-c301.yml` 重编，等到构建成功后把新 commit 写回 `upstream-c301.txt`（失败则下次重试） |

> 推送 R1C / R3G / C301 的文件只会触发对应那一台（三条工作流 `paths` 互不重叠，`concurrency.group` 各自独立，不会互相取消）。

## 编译流程（R1C / R3G 一致，C301 多两步补丁）

1. 清理 runner 磁盘（删 Android SDK / .NET / GHC 等预装大目录），安装 OpenWrt 编译依赖
2. 浅克隆 `fanchmwrt/fanchmwrt`（`fanchmwrt-25.12.6`），写入对应 feeds（R3G 另外拷入 `relay-*` 组装插件包；C301 在此之后给 fwxd 打「去审计」补丁，feeds 安装后再改仪表盘链接）
3. `./scripts/feeds update -a && ./scripts/feeds install -a`
4. 写入对应 `.config` 种子并 `make defconfig`，打印关键配置校验（C301 会断言两个审计包必须未选中，否则直接失败）
5. `make download` 下载源码 tarball（并发失败自动串行重试）
6. `make -j$(nproc) V=s` 编译固件
7. 收集 `dist/`：固件镜像、`sha256sums`、`.manifest`（R3G 含插件 apk、`build.log`、`r3g.config.resolved`）
8. 上传 workflow artifact（保留 30 天）并发布/更新 GitHub Release（R1C → `r1c-25.12.6`，R3G → `r3g-25.12.6`，C301 → `c301-25.12.6`）

## 产物（Releases）

统一 Release 页面：`https://github.com/free412946999-1/fmwrt-build/releases`

- **R1C**（tag `r1c-25.12.6`）：`openwrt-ramips-mt7620-xiaomi_miwifi-mini-squashfs-sysupgrade.bin` 等 `*xiaomi_miwifi-mini*` 镜像 + `sha256sums`
- **R3G**（tag `r3g-25.12.6`）：
  - `openwrt-ramips-mt7621-xiaomi_mi-router-3g-squashfs-sysupgrade.bin`（系统内升级用）
  - `openwrt-ramips-mt7621-xiaomi_mi-router-3g-initramfs-kernel.bin`（过渡/救砖用）
  - `openwrt-ramips-mt7621-xiaomi_mi-router-3g.manifest`、`sha256sums`
  - `luci-app-opassistant-relay-*.apk`（单独插件包，可给已装 FanchmWrt 的 R3G 补装）
- **C301**（tag `c301-25.12.6`）：
  - `openwrt-ath79-generic-qihoo_c301-squashfs-sysupgrade.bin`（系统内升级用）
  - `openwrt-ath79-generic-qihoo_c301-squashfs-factory.bin`（原厂固件 Web 刷写，seama 签名）
  - `openwrt-ath79-generic-qihoo_c301-initramfs-kernel.bin`、`.manifest`、`sha256sums`、`c301.config.resolved`

## 刷写提示（风险自负）

- **已在 OpenWrt / FanchmWrt 系统**：LuCI → 系统 → 备份/升级 → 刷写 sysupgrade 镜像（跨版本或从原厂切换时不要勾选保留配置）；或 SSH：`sysupgrade -n /tmp/xxx-squashfs-sysupgrade.bin`
- **R1C**：已装 Breed（`breed-mt7620-xiaomi-mini.bin`）可进 Breed Web 控制台刷写；原厂固件需先开 SSH 再刷 Breed；16MB 闪存紧张，rootfs 超过 15872k 会在打包阶段报错，需要裁剪默认包
- **R3G**：原厂固件需先开启 SSH（开发版固件/漏洞脚本）再 `mtd` 写入或刷 Breed；仅适用于 R3G 一代（NAND 128MB，`xiaomi_mi-router-3g`），R3G v2 是 16MB NOR（`xiaomi_mi-router-3g-v2`），固件不通用
- **C301（360 安全路由器）**：原厂固件可在 360 Web 管理页直接刷 `factory.bin`（seama 签名 `wrgac26_qihoo360_360rg`）或先刷 initramfs；已经在 OpenWrt/FanchmWrt 上则刷 `sysupgrade.bin`；16MB 闪存（IMAGE_SIZE 15744k），如果加了插件超出会在打包阶段报错，从 `c301.config` 里删包即可
- 首次启动默认管理地址 `192.168.1.1`，root 无密码

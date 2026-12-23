# fmwrt-build

通过 GitHub Actions 编译 **FanchmWrt** 系列路由器固件：小米 R1C / R3G、360 C301、中兴 ZTE G100S-17N3（**四条独立编译工作流**，互不影响，可单独触发、单独发版），外加一条每天自动检查 FanchmWrt 上游库更新并自动更新锁定 + 触发重编的工作流。

## 四条编译脚本

| 设备 | 工作流文件 | 设备配置 | feeds | 目标平台 / 设备 | Release tag | 产物匹配 |
|---|---|---|---|---|---|---|
| 小米 R1C / MiWiFi Mini（MT7620A + MT7612EN，128MB RAM / 16MB Flash） | `.github/workflows/build-r1c.yml` | `config/r1c.config` | `config/feeds.conf.default` | `ramips/mt7620` · `xiaomi_miwifi-mini` | `r1c-<版本>`（当前 25.12.6） | `*xiaomi_miwifi-mini*` |
| 小米 R3G 一代（MT7621A + MT7603E + MT7612E，256MB RAM / 128MB NAND） | `.github/workflows/build-r3g.yml` | `r3g.config` | `feeds-r3g.conf`（immortalwrt 25.12 + openwrt 25.12 + fanchmwrt-packages） | `ramips/mt7621` · `xiaomi_mi-router-3g` | `r3g-<版本>`（当前 25.12.6） | `*xiaomi_mi-router-3g*` |
| 360 安全路由器 C301（AR9344 + QCA988x 5G + 2.4G ath9k，128MB RAM / 16MB Flash） | `.github/workflows/build-c301.yml` | `c301.config` | `feeds-c301.conf` | `ath79/generic` · `qihoo_c301` | `c301-<版本>`（当前 25.12.6） | `*qihoo_c301*` |
| 中兴 ZXEN G100S-17N3（ZXIC ZX279133，aarch64 Cortex-A53，464MiB UBI） | `.github/workflows/build-g100s.yml` | `g100s.config` | `feeds-g100s.conf`（destan19/zwrt-g100s-fcm 锁定的 feeds） | `zte/zx279133` · `zte_g100s-17n3` | `g100s-zwrt-fcm-25.12` | `*g100s*` |

- R1C / R3G / C301 的源码是 `fanchmwrt/fanchmwrt`，**分支不再写死在 workflow 里**，统一从根目录 `source-branch.txt` 读取（当前 `fanchmwrt-25.12.6`），Release tag / 标题 / 简介按分支号自动生成（`r1c-25.12.7`、`FanchmWrt 25.12.7 - ...`）。
- **G100S-17N3 的源码不是 `fanchmwrt/fanchmwrt`**，而是 `destan19/zwrt-g100s-fcm` 分支 `zwrt-fcm-25.12`（Heroicus ZWRT + FanchmWrt 补丁，ImmortalWrt 25.12-SNAPSHOT 基底，DTS `zx279133-zte-g100s-17n3`，KERNEL_SIZE 15360k，sysupgrade.bin + initramfs.itb）。
- **G100S 工作流只设 `workflow_dispatch` 手动触发**（推送文件不会自动开编），首次使用请到 Actions 页面点 `Run workflow` 验证一次。
- R3G 工作流额外把仓库根目录的 `relay-*` 扁平文件组装成 `openwrt/package/luci-app-opassistant-relay` 随固件编入；G100S 工作流则把 `g100s-relay-r25.tar.gz`（OPAssistant 云中转 / 云打印插件 **r25** 源码，`PKG_RELEASE=25`）解包到 `openwrt/package/` 随固件编入，并在 `dist/` 里额外产出 `luci-app-opassistant-relay*.apk`。

**C301 工作流**是「去审计 + 精简扩展」版：

- **去掉上网审计**：不编译 `luci-app-fwx-record`、`luci-app-fwx-record-whitelist`；编译前打补丁把 fwxd 的 `fwx.config` 里 `record.enable` 默认置 `0`、`rule_manager.lua` 强制 `record_enable=0`、`set_record_base` 接口强制 `enable=0`、不再安装 `/etc/config/fwx_record`；仪表盘 `Online App` 磁贴改为跳转「应用过滤」（不再 404）
- **精简版额外功能**（只保留 4 项）：ksmbd 网络共享（SMB）、p910nd（USB 打印机共享）、wifischedule 无线定时开关、luci-app-commands（网页执行命令）；其余保持 FanchmWrt 默认 router 包集

### G100S-17N3 插件清单（对照旧 FanchmWrt `fanchmwrt.bin`）

`g100s.config` 按旧固件 `/etc/apk/world`（457 包）逐项对齐：

| 类别 | 已编入 |
|---|---|
| FanchmWrt 主题 / 文件 | `luci-theme-fanchmwrt`、`luci-app-harbor-file`（+中文包） |
| fwx 套件（16 个） | appfilter、dashboard、dashboard-setting、feature、mac-blacklist、macfilter、network、record、record-whitelist、resources、session-stat、system、traffic-stat、user、user-record、wireless（+中文包） |
| ZTE 平台 | `luci-app-zte-pon`、`luci-app-zte-sqm`、`luci-app-zte-iptv`、默认的 NPU offload / crypto / cpufreq 套件 |
| 第三方 LuCI 插件 | advanced-reboot、cpufreq、filebrowser、ksmbd、samba4、openvpn（另补 `openvpn-openssl` 本体）、package-manager、ua2f、uhttpd、upnp、vlmcsd、wol、zerotier、smartdns（另补 `luci-app-smartdns` 界面） |
| 工具/服务本体 | smartdns、zerotier、ua2f、vlmcsd、ksmbd-server、samba4-server、miniupnpd-nftables、etherwake、avahi-dbus-daemon、chinadns-ng、geoview、dns2socks、ipt2socks、haproxy、bash、parted、tcping、openssh-sftp-server、block-mount |
| 随固件编入 | `luci-app-opassistant-relay` 1.0.0-r25（云中转 + 云打印，源码包 `g100s-relay-r25.tar.gz`） |

**相对旧固件缺 / 差异：**

| 项 | 说明 |
|---|---|
| `luci-app-fwx-app-record` | 旧固件里有，但当前 fanchmwrt-packages（含 main）已下架该目录，无源码可编 |
| OPAssistant relay（r25） | 旧固件刷后才手动装的，现在直接编进固件（含 apk 单独产物） |
| 蒲公英智能组网（Oray pgyvpn 3.1.0） | 闭源 aarch64 二进制，不在任何 feed 内，刷机后仍按 G100S 备份与刷机记录 12.4 节手动恢复 |
| 上游新多出的 fwx 应用 | fanchmwrt-packages 当前已有 `luci-app-fwx-app-center`、`luci-app-fwx-fastnat`、`luci-app-fwx-firewall`（和 main 的 qos / topology / urlfilter），旧固件没装，`g100s.config` 暂未选；需要可随时加一行 |
| `luci-app-smartdns` / `openvpn-openssl` | 旧固件只有 smartdns 本体没界面、只有 openvpn 界面没本体，这次一并补齐 |

## 上游库自动检查（全库，不只 C301）

`.github/workflows/check-upstream.yml`，每天 UTC 17:23（北京时间 01:23）运行一次，也可手动 `Run workflow`：

- **监控对象**
  1. `fanchmwrt/fanchmwrt`：自动取版本号最大的 `fanchmwrt-25.12.*` 分支（分支+commit 变化都算更新）
  2. `fanchmwrt/fanchmwrt-packages`：`main` 分支 commit
  3. `destan19/zwrt-g100s-fcm`：`zwrt-fcm-25.12` 分支 commit
- **检测到 fanchmwrt 主库 / 插件库更新时**：把 `source-branch.txt` 改成最新分支、按上游该分支的 `feeds.conf.default` 重新生成 `config/feeds.conf.default` 和 `feeds-c301.conf`（GitHub 镜像地址 + 新 pin，`fanchmwrt-packages` 锁定到 main 最新 commit）、commit 并 push → 依次触发 `build-r1c.yml`、`build-r3g.yml`、`build-c301.yml` → 等三次构建全部完成 → 全部成功才把新的 `branch/commit/packages` 写入 `upstream-state.txt`（任一失败不记录，下次定时自动重试）。
- **检测到 G100S 源码更新时**：顺带刷新 `feeds-g100s.conf`（取 destan19 仓库自己的 feeds.conf.default），push → 只触发 `build-g100s.yml` → 成功后记录 `g100s` commit。
- 四条编译工作流都**取消了 push 自动触发**（只保留 `workflow_dispatch`），所以检查器提交文件不会引起重复编译；G100S 只跟着自己的源码更新走，不被 fanchmwrt 主库更新连带重编（它的 feeds 锁定在 destan19 仓库指定的组合）。
- 状态文件 `upstream-state.txt`（初始=上次手工编译的 25.12.6 状态）：

```text
branch=fanchmwrt-25.12.6
commit=2f5442c8e75b0d372716d77d68433190ab5b5943
packages=59c6b967e611a8c8562f3fd17eaa6aec9977f071
g100s=cfb3e4bd1c9920f69ee1f261b86f5e8e9928036a
```

> 注意：上游目前已经出现更新的 `fanchmwrt-25.12.7` 分支和 `fanchmwrt-packages` main 新提交（`c114d7c`），所以**下一次定时检查（今晚 01:23）会判定为有更新并自动更新锁 + 重编 R1C/R3G/C301**；想先人工确认的话，可提前手动跑或改 `upstream-state.txt`。

## 目录结构

```text
.
├── .github/workflows/
│   ├── build-r1c.yml              # R1C 编译脚本（独立并发组 build-r1c）
│   ├── build-r3g.yml              # R3G 编译脚本（独立并发组 build-r3g）
│   ├── build-c301.yml             # C301 编译脚本（去审计 + 精简扩展）
│   ├── build-g100s.yml            # G100S-17N3 编译脚本（仅手动触发）
│   └── check-upstream.yml         # 全库上游更新检查（每天 01:23）
├── source-branch.txt              # R1C/R3G/C301 当前使用的 fanchmwrt-25.12.x 分支
├── upstream-state.txt             # 最近一次成功编译对应的上游状态（check-upstream 写入）
├── config/
│   ├── r1c.config                 # R1C .config 种子
│   └── feeds.conf.default         # R1C feeds（check-upstream 自动更新）
├── r3g.config                     # R3G .config 种子
├── feeds-r3g.conf                 # R3G feeds
├── c301.config                    # C301 .config 种子（去审计 + 扩展功能包）
├── feeds-c301.conf                # C301 feeds（check-upstream 自动更新）
├── g100s.config                   # G100S-17N3 .config 种子
├── feeds-g100s.conf               # G100S-17N3 feeds（锁定 commit）
├── g100s-relay-r25.tar.gz         # G100S 用的 OPAssistant relay r25 插件源码包
├── relay-Makefile                 # ↓ OPAssistant 云中转插件扁平源码（R3G 编入固件）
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
| Build Xiaomi R1C FanchmWrt | 仅手动 `Run workflow` |
| Build Xiaomi R3G FanchmWrt | 仅手动 `Run workflow` |
| Build Qihoo C301 FanchmWrt (No-Audit Slim) | 仅手动 `Run workflow` |
| Build ZTE G100S-17N3 FanchmWrt | 仅手动 `Run workflow`（可填源码分支，默认 `zwrt-fcm-25.12`） |
| Check FanchmWrt upstream library update | 每天 01:23 + 手动；检测到更新自动更新库锁定并触发对应编译 |

> 上游库 / feeds 更新由检查器统一 commit 并触发，日常不需要手改 `source-branch.txt`、各 feeds 或 `upstream-state.txt`。

## 编译流程（R1C / R3G / C301）

1. 清理 runner 磁盘、安装 OpenWrt 编译依赖；读取 `source-branch.txt` 解析源码分支与版本号
2. 浅克隆 `fanchmwrt/fanchmwrt` 对应分支，写入对应 feeds（R3G 另外拷入 `relay-*` 组装插件包；C301 在此之后给 fwxd 打「去审计」补丁，feeds 安装后再改仪表盘链接）
3. `./scripts/feeds update -a && ./scripts/feeds install -a`
4. 写入对应 `.config` 种子并 `make defconfig`，打印/断言关键配置（C301 断言两个审计包必须未选中）
5. `make download`（并发失败自动串行重试）
6. `make -j$(nproc) V=s` 编译固件
7. 收集 `dist/`：固件镜像、`sha256sums`、`.manifest`、`build.log`、`*.config.resolved`（R3G 含插件 apk）
8. 上传 workflow artifact（保留 30 天）并发布/更新 GitHub Release

G100S 流程同理：`git clone destan19/zwrt-g100s-fcm` → 写入 `feeds-g100s.conf` + 解包 relay r25 → feeds → `g100s.config`（断言 30 多个关键插件都被选中）→ download → build → 收集 `*g100s*` 镜像 / manifest / sha256sums / relay apk / resolved config → 发 Release `g100s-zwrt-fcm-25.12`。

## 产物（Releases）

统一 Release 页面：`https://github.com/free412946999-1/fmwrt-build/releases`

- **R1C**（tag `r1c-25.12.6`）：`*xiaomi_miwifi-mini*` 镜像 + `sha256sums`
- **R3G**（tag `r3g-25.12.6`）：sysupgrade + initramfs + `.manifest` + `sha256sums` + `luci-app-opassistant-relay-*.apk`
- **C301**（tag `c301-25.12.6`）：squashfs-sysupgrade.bin、squashfs-factory.bin、initramfs-kernel.bin、`.manifest`、`sha256sums`、`c301.config.resolved`
- **G100S-17N3**（tag `g100s-zwrt-fcm-25.12`）：`*g100s*` sysupgrade.bin / initramfs .itb、`.manifest`、`sha256sums`、`luci-app-opassistant-relay*.apk`、`g100s.config.resolved`

## 刷写提示（风险自负）

- **已在 OpenWrt / FanchmWrt 系统**：LuCI → 系统 → 备份/升级 → 刷写 sysupgrade 镜像（跨版本或从原厂切换时不要勾选保留配置）；或 SSH：`sysupgrade -n /tmp/xxx-squashfs-sysupgrade.bin`
- **R1C**：已装 Breed 可进 Breed Web 控制台刷写；16MB 闪存紧张，rootfs 超过 15872k 会在打包阶段报错，需要裁剪默认包
- **R3G**：原厂固件需先开 SSH 再 `mtd` 写入或刷 Breed；仅适用于 R3G 一代（NAND 128MB，`xiaomi_mi-router-3g`），R3G v2（16MB NOR）不通用
- **C301**：原厂可在 360 Web 管理页刷 `factory.bin`（seama 签名）或先刷 initramfs；已在 OpenWrt/FanchmWrt 则刷 `sysupgrade.bin`；16MB 闪存（IMAGE_SIZE 15744k）
- **G100S-17N3**：先备份当前系统（`/etc/config`、apk 列表，见 `2026-12-20_光猫与路由资料/G100S-17N3/G100S-17N3_备份与刷机记录.md`）；系统内 LuCI → 刷写 sysupgrade 镜像（跨版本不保留配置）；刷完重新配置管理地址/静态 DHCP 绑定，并按需手动恢复蒲公英组网
- 首次启动默认管理地址 `192.168.1.1`（G100S 注意与本机现有网段 192.168.10.x 的差异），root 无密码
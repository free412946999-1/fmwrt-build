360 C301 ART(radiocfg) 目录
==========================

art.bin      本机 64K ART 校准数据备份（mtd10 radiocfg 的整份镜像，含 2.4G ath9k eeprom @0x1000、5G ath10k cal @0x5000）。
             系统首次开机若发现 radiocfg 为空(全 0xFF)，/etc/init.d/c301-artfix 会自动把它写回 mtd10 并重载无线驱动。
             已有有效 ART 时绝不覆盖。

常用命令：
  c301-art status              查看 radiocfg 状态（是否为空、sha256、校准头）
  c301-art backup /tmp/my.bin  备份当前 ART
  c301-art restore /tmp/my.bin 用指定文件覆盖 ART（会重载无线驱动）
  c301-art fix                 用本目录 art.bin 修复（仅当分区为空）

注意：每台机器的 ART 是独一份的射频校准数据，不要把别人的 art.bin 用到自己的机器上。

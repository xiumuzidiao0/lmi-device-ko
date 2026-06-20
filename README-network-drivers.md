# USB Network Drivers for LMI (Android Phone Linux Host)

## 环境

- **设备**: 小米手机改造的 Linux 主机 (LMI / Xiaomi Mi 10 Pro)
- **内核**: `7.1.0-rc6-lmi-release+` (aarch64)
- **系统**: Ubuntu 24.04.4 LTS

## 网络适配器

| 类型 | 接口名 | 芯片 | USB ID | 驱动 |
|------|--------|------|--------|------|
| 有线 | `enx68da73ae235f` | ASIX AX88179A | `0b95:1790` | `ax88179_178a` |
| 无线 | `wlx90de80076bfb` | Realtek RTL8821CU | `0bda:c820` | `rtw88_8821cu` |
| 蓝牙 | `hci1` | Realtek RTL8821CU | `0bda:c820` | `btusb` + `btrtl` |

## 文件说明

```
project/
├── linux-7.1.tar.xz          # 内核源码 (151MB)
├── linux-7.1/                # 解压后的内核源码
├── rtl8821cu/                # RTL8821CU 外置驱动 (备选，未使用)
├── kernel-config-7.1.0-rc6-lmi-release+.txt  # 内核配置备份
├── rebuild-drivers.sh        # 重新编译安装脚本
│
├── usbnet.ko                 # USB 网络核心模块 (备份)
├── ax88179_178a.ko           # AX88179 有线网卡模块 (备份)
├── rtw88_core.ko             # RTW88 核心模块 (备份)
├── rtw88_usb.ko              # RTW88 USB 传输层 (备份)
├── rtw88_8821c.ko            # RTW88 8821C 芯片支持 (备份)
└── rtw88_8821cu.ko           # RTL8821CU USB 无线网卡模块 (备份)
```

## 系统配置 (已设置)

### `/etc/modules-load.d/ax88179.conf`
```
usbnet
ax88179_178a
```

### `/etc/modules-load.d/rtw88.conf`
```
rtw88_core
rtw88_usb
rtw88_8821c
rtw88_8821cu
```

### `/etc/modules-load.d/btusb.conf`
```
btintel
btmtk
btrtl
btusb
```

### `/etc/udev/rules.d/99-ax88179.rules`
切换 AX88179 到厂商配置 (config #1)，否则默认的 CDC NCM 模式下 ax88179_178a 驱动无法绑定。

## 重新编译

如果内核更新或需要重新编译驱动：

```bash
cd /home/xmzd/project
./rebuild-drivers.sh
```

## 手动操作

### 加载有线网卡
```bash
sudo modprobe usbnet
sudo modprobe ax88179_178a
# 如果设备已插入但未自动绑定:
echo 1 | sudo tee /sys/bus/usb/devices/1-1.4/bConfigurationValue
```

### 加载无线网卡
```bash
sudo modprobe rtw88_core
sudo modprobe rtw88_usb
sudo modprobe rtw88_8821c
sudo modprobe rtw88_8821cu
```

### 扫描 WiFi
```bash
sudo iw dev wlx90de80076bfb scan | grep SSID
```

### 连接 WiFi (使用 nmcli)
```bash
sudo nmcli device wifi connect "SSID" password "PASSWORD" ifname wlx90de80076bfb
```

### 加载蓝牙
```bash
sudo modprobe btintel
sudo modprobe btmtk
sudo modprobe btrtl
sudo modprobe btusb
# 检查:
hciconfig -a
sudo hcitool scan
```

## 已知问题

1. 内核 `7.1.0-rc6-lmi-release+` 没有对应的 modules 目录，模块需要手动编译安装
2. AX88179 默认使用 CDC NCM 配置 (config #2)，需要 udev 规则切换到厂商配置
3. 模块有 "out-of-tree module taints kernel" 警告，不影响使用
4. AX88179 初始化时 `Failed to read reg index 0x0040: -32` 错误，不影响功能

#!/bin/bash
# Rebuild and install USB network drivers for kernel 7.1.0-rc6-lmi-release+
# Works with Linux 7.1 source (or any compatible version)

set -e
PASSWORD="1"
KERNEL_VER="7.1.0-rc6-lmi-release+"
SRC_DIR="$(dirname "$0")/linux-7.1"
MOD_DIR="/lib/modules/${KERNEL_VER}"

echo "=== Rebuilding USB Network Drivers for ${KERNEL_VER} ==="

# Ensure kernel source is available
if [ ! -f "${SRC_DIR}/Makefile" ]; then
    echo "Extracting kernel source..."
    tar xf "$(dirname "$0")/linux-7.1.tar.xz" -C "$(dirname "$0")/"
fi

cd "${SRC_DIR}"

# Configure with saved config
zcat /proc/config.gz > .config 2>/dev/null || cat "$(dirname "$0")/kernel-config-${KERNEL_VER}.txt" > .config

# Enable RTW88_8821CU if not already enabled
if ! grep -q 'CONFIG_RTW88_8821CU=m' .config; then
    echo "Enabling RTW88 wireless drivers..."
    scripts/config --module RTW88 --module RTW88_CORE --module RTW88_USB --module RTW88_8821C --module RTW88_8821CU
fi

make olddefconfig
make -j$(nproc) modules_prepare

# Update LOCALVERSION to match running kernel
sed -i 's/CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION="-rc6-lmi-release+"/' .config

# Build wired driver
echo "=== Building wired (AX88179) driver ==="
touch Module.symvers
KBUILD_MODPOST_WARN=1 make -j$(nproc) drivers/net/usb/usbnet.ko drivers/net/usb/ax88179_178a.ko

# Build wireless driver
echo "=== Building wireless (RTL8821CU) driver ==="
touch Module.symvers
KBUILD_MODPOST_WARN=1 make -j$(nproc) \
    drivers/net/wireless/realtek/rtw88/rtw88_core.ko \
    drivers/net/wireless/realtek/rtw88/rtw88_usb.ko \
    drivers/net/wireless/realtek/rtw88/rtw88_8821c.ko \
    drivers/net/wireless/realtek/rtw88/rtw88_8821cu.ko

# Install
echo "=== Installing modules ==="
echo "${PASSWORD}" | sudo -S mkdir -p ${MOD_DIR}/kernel/drivers/net/usb
echo "${PASSWORD}" | sudo -S mkdir -p ${MOD_DIR}/kernel/drivers/net/wireless/realtek/rtw88

echo "${PASSWORD}" | sudo -S cp drivers/net/usb/usbnet.ko drivers/net/usb/ax88179_178a.ko \
    ${MOD_DIR}/kernel/drivers/net/usb/

echo "${PASSWORD}" | sudo -S cp drivers/net/wireless/realtek/rtw88/rtw88_*.ko \
    ${MOD_DIR}/kernel/drivers/net/wireless/realtek/rtw88/

# Create necessary files for depmod
echo "${PASSWORD}" | sudo -S touch ${MOD_DIR}/modules.order
echo "${PASSWORD}" | sudo -S touch ${MOD_DIR}/modules.builtin
echo "${PASSWORD}" | sudo -S touch ${MOD_DIR}/modules.builtin.modinfo

echo "${PASSWORD}" | sudo -S ln -sf "${SRC_DIR}" ${MOD_DIR}/build 2>/dev/null || true

echo "${PASSWORD}" | sudo -S depmod -a ${KERNEL_VER}

# Load modules
echo "=== Loading modules ==="
echo "${PASSWORD}" | sudo -S modprobe usbnet 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe ax88179_178a 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe rtw88_core 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe rtw88_usb 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe rtw88_8821c 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe rtw88_8821cu 2>/dev/null || true

# Build and load Bluetooth driver
echo "=== Building Bluetooth (RTL8821CU) driver ==="
touch Module.symvers
KBUILD_MODPOST_WARN=1 make -j$(nproc) \
    drivers/bluetooth/btintel.ko \
    drivers/bluetooth/btmtk.ko \
    drivers/bluetooth/btrtl.ko \
    drivers/bluetooth/btusb.ko

echo "${PASSWORD}" | sudo -S mkdir -p ${MOD_DIR}/kernel/drivers/bluetooth
echo "${PASSWORD}" | sudo -S cp drivers/bluetooth/btintel.ko drivers/bluetooth/btmtk.ko \
    drivers/bluetooth/btrtl.ko drivers/bluetooth/btusb.ko \
    ${MOD_DIR}/kernel/drivers/bluetooth/
echo "${PASSWORD}" | sudo -S depmod -a ${KERNEL_VER}

echo "${PASSWORD}" | sudo -S modprobe btintel 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe btmtk 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe btrtl 2>/dev/null || true
echo "${PASSWORD}" | sudo -S modprobe btusb 2>/dev/null || true

echo "=== Done! ==="
ip link show | grep -E 'enx|wlx'
hciconfig -a | grep -E 'hci[0-9]|Bus|BD Address'

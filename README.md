# itd-fwcreator

Công cụ tạo firmware cho các thiết bị iThunderClouds (AIPC, GateWay, CamBox, Director, WifiGate, EdgeAI, AIBox).
Firmware builder for iThunderClouds devices.

Dựa trên Moblin Image Creator (Intel, 2007), đã được chuyển sang **Python 3.10+** (kiểm tra với Python 3.14).
Based on Moblin Image Creator (Intel, 2007), ported to **Python 3.10+** (tested with Python 3.14).

## Chức năng / What it does

1. Dựng hệ Ubuntu 26.04 "resolute" (amd64) bằng `debootstrap` trong một chroot (project).
2. Tạo các target chroot và cài các bộ gói (fset) cho từng loại thiết bị.
3. Đóng gói target thành firmware live boot: `rootfs.img` (squashfs), `initrd`, `vmlinuz`, trong ảnh USB khởi động bằng syslinux.

Build an Ubuntu 26.04 chroot with debootstrap, install per-device package sets (fsets) into target chroots, and package each target as a live-boot firmware image (squashfs root, initrd, kernel).

## Cấu trúc / Layout

The tree mirrors where the files are installed on the build server:

| Path | Purpose |
|---|---|
| `usr/bin/image-creator` | Command line tool |
| `usr/share/pdk/lib/` | Core library (SDK, Project/Target, Platform, InstallImage, apt manager, config) |
| `usr/share/pdk/default_config/defaults.cfg` | Default configuration (override in `~/.image-creator/image-creator.cfg`) |
| `usr/share/pdk/platforms/ithunder-amd64-ubuntu-resolute/` | Platform: fsets, apt sources, initramfs scripts, `install.sh` |
| `usr/share/pdk/debootstrap-scripts/resolute` | debootstrap script for hosts that lack one |
| `usr/share/pdk/*.sh` | Interactive wrapper scripts used on the build server |

## Yêu cầu / Requirements

- Linux (Ubuntu/Debian), quyền root
- `python3` ≥ 3.10, `debootstrap`, `apt-get`, `squashfs-tools`, `dosfstools`, `syslinux`

## Cài đặt / Install

```sh
sudo cp -r usr/bin/image-creator /usr/bin/
sudo cp -r usr/share/pdk /usr/share/
```

## Sử dụng / Usage

```sh
sudo image-creator -h
sudo image-creator -c list-platforms
sudo image-creator -c create-project --platform-name ithunder-amd64-ubuntu-resolute \
     --project-name iThunderClouds-Resolute --project-description "Resolute Raccoon" \
     --project-path /data/iTC-R
sudo image-creator -c create-target --project-name iThunderClouds-Resolute -t AIPCE
sudo image-creator -c install-fset  --project-name iThunderClouds-Resolute -t AIPCE --fset-name AIPCE
sudo image-creator -c create-live-usb --project-name iThunderClouds-Resolute -t AIPCE --image-name AIPCE.img
```

Hoặc dùng menu tương tác / or use the interactive menu: `sudo /usr/share/pdk/Project-Create-Resolute.sh`.

## Cấu hình máy chủ / Site configuration

Các script build và phát hành firmware (`Project-Create-Resolute-Firmware.sh`, `Project-Upload-Resolute-Firmware.sh`, `create_ISO*.sh`) đọc mật khẩu LDAP/rsync và danh sách server từ `/etc/itd-fwcreator.conf`. File này **không** nằm trong repo; hãy tạo từ file mẫu:

The firmware build and publish scripts read the LDAP/rsync passwords and server list from `/etc/itd-fwcreator.conf`, which is **not** in the repository. Create it from the sample:

```sh
sudo install -m 600 itd-fwcreator.conf.sample /etc/itd-fwcreator.conf
sudoedit /etc/itd-fwcreator.conf
```

Set `ITD_FWCREATOR_CONF=/path/to/file` to use another location.

## Ghi chú / Notes

- Giao diện đồ họa cũ (PyGTK 2) không còn được hỗ trợ; chỉ dùng dòng lệnh.
  The old PyGTK 2 GUI is not supported; use the command line.
- `install.sh` xoá toàn bộ ổ cứng đầu tiên của thiết bị khi cài.
  `install.sh` wipes the first fixed disk of the device.

## Giấy phép / License

GNU General Public License v2 — see [LICENSE](LICENSE).
Copyright (c) 2007 Intel Corporation; iThunderClouds changes (c) 2008-2026 Thien Minh Management JS Co.

#!/bin/bash
# Skullgirls only. All graphics overrides are local to this process.
# Query KBASE_IOCTL_VERSION_CHECK on a fresh fd. No GPU jobs or global settings.
sg_kbase_version() {
    python3 -I -S -B - 2>/dev/null <<'PY'
import fcntl, os, struct
fd = os.open('/dev/mali0', os.O_RDWR | os.O_CLOEXEC)
try:
    reply = fcntl.ioctl(fd, 0xc0048000, struct.pack('=HH', 11, 7))
    print('%d.%d' % struct.unpack('=HH', reply))
finally:
    os.close(fd)
PY
}

sg_matches_sha() {
    local digest
    [[ -s $1 && -r $1 ]] || return 1
    if command -v sha256sum >/dev/null 2>&1; then
        digest=$(sha256sum <"$1") || return 1
    else
        digest=$(busybox sha256sum <"$1" 2>/dev/null) || return 1
    fi
    [[ ${digest%% *} == "$2" ]]
}

sg_arkos_gbm() {
    local fw=${CFW_NAME:-} version
    [[ ${PORTLANDIA_FIRMWARE:-} == ArkOS ]] || return 1
    case ${SDL_VIDEODRIVER:-} in ''|kmsdrm|KMSDRM) ;; *) return 1 ;; esac
    case ${fw,,} in
        arkos4clone|arkosclone) ;;
        *) [[ ${1##*/} == libmali-bifrost-g31-rxp0-wayland-gbm.so ]] || return 1 ;;
    esac
    version=$(sg_kbase_version) || version=
    if [[ -n $version ]]; then
        printf '[skullgirls] Mali kbase=%s firmware=%s\n' "$version" "$fw"
        [[ $version == 11.7 ]] || return 1
    elif [[ -r /boot/Image ]]; then
        sg_matches_sha /boot/Image f98abef15a14ec8cd68d438e2a42db61cf848b5b4aa14d550aa44bec32eda208 || return 1
    else
        [[ ${fw,,} == arkos4clone && ${CFW_VERSION:-} == 20261008 &&
           ${1##*/} == libmali-bifrost-g31-rxp0-wayland-gbm.so ]] || return 1
    fi
    if ! sg_matches_sha "$root/compat/rk3326/libMali.so" 2a067ea38256c3de139b2a5396d3101f7c7777b1e19d59017b2c02172500d0ea ||
       ! sg_matches_sha "$root/compat/rk3326/libstdc++.so.6" c738635751950e7110714bc8706b3790f0c3b8912c41f89b831e7ffaeec72d96; then
        printf '%s\n' '[skullgirls] Perfil Mali 11.7 incompleto o dañado. Se conserva el del firmware.' >&2
        return 1
    fi
}

# Mainline Panfrost/Mesa (5.x/6.x), desktop, and other SoCs keep their firmware graphics
# and append firmware-only PortMaster/TrimUI/muOS library directories when present.
if [[ -z ${DISPLAY:-} && -z ${WAYLAND_DISPLAY:-} && $(uname -r) == 4.4.* && -c /dev/mali0 && -r /proc/device-tree/compatible ]] &&
   tr '\0' '\n' </proc/device-tree/compatible 2>/dev/null | grep -Fq 'rockchip,rk3326'; then
    mali=
    for candidate in /usr/lib/aarch64-linux-gnu/libMali.so /usr/lib64/libMali.so /usr/lib/libMali.so; do
        [[ -r $candidate ]] || continue
        if command -v readlink >/dev/null 2>&1; then
            candidate=$(readlink -f "$candidate" 2>/dev/null || printf '%s' "$candidate")
        fi
        hdr=$(dd if="$candidate" bs=1 count=20 2>/dev/null | od -An -tx1 2>/dev/null | tr -d ' \t\r\n') || continue
        [[ $hdr == 7f454c460201* && ${hdr:36:4} == b700 ]] || continue
        mali=$candidate
        break
    done
    sg_graphics_profile=firmware-mali
    if sg_arkos_gbm "$mali"; then
        mali="$root/compat/rk3326/libMali.so"
        sg_graphics_profile=arkos-rk3326-gbm-11.7
        export LD_LIBRARY_PATH="$root/compat/rk3326${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    fi
    if [[ -n $mali ]]; then
        firmware_graphics_dir=$(mktemp -d /tmp/portlandia-graphics.XXXXXXXX)
        graphics=$firmware_graphics_dir
        for name in libEGL.so.1 libGLESv2.so.2 libgbm.so.1 libMali.so; do
            rm -f "$graphics/$name"
            ln -s "$mali" "$graphics/$name"
        done
        export LD_LIBRARY_PATH="$graphics${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export SDL_VIDEO_EGL_DRIVER="$mali" SDL_VIDEO_GL_DRIVER="$mali"
        printf 'PORTLANDIA_GRAPHICS=%s driver=%s abi=aarch64\n' "$sg_graphics_profile" "$mali"
    fi
    unset mali candidate hdr graphics name sg_graphics_profile
else
    fw_extra=()
    for d in /opt/muos/extra/lib /usr/trimui/lib "${PORTLANDIA_CONTROL_DIR:-/nonexistent}/libs.aarch64" "${PORTLANDIA_CONTROL_DIR:-/nonexistent}/libs"; do
        [[ -d $d ]] && fw_extra+=("$d")
    done
    if (( ${#fw_extra[@]} > 0 )); then
        fw_joined=$(IFS=:; echo "${fw_extra[*]}")
        export LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+${LD_LIBRARY_PATH}:}${fw_joined}"
    fi
    unset fw_extra fw_joined d
fi
unset -f sg_kbase_version sg_matches_sha sg_arkos_gbm

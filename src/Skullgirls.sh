#!/usr/bin/env bash
set -euo pipefail

case ":${PATH:-}:" in *:/bin:*) ;; *) PATH="${PATH:+$PATH:}/usr/local/bin:/usr/bin:/bin";; esac
export PATH
export PM_SCRIPTNAME="${PM_SCRIPTNAME:-${0##*/}}"
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P) || exit 2
script_real=$0
if command -v readlink >/dev/null 2>&1; then
 script_real=$(readlink -f "$0" 2>/dev/null || printf '%s' "$0")
fi
real_dir=$(CDPATH= cd -- "$(dirname -- "$script_real")" && pwd -P 2>/dev/null || printf '%s' "$script_dir")
parent_dir=$(CDPATH= cd -- "$script_dir/.." && pwd -P 2>/dev/null || true)
grand_dir=$(CDPATH= cd -- "$script_dir/../.." && pwd -P 2>/dev/null || true)
pm_dir=
if [[ -n ${directory:-} ]]; then pm_dir="/${directory#/}"; fi
sg_root=
for base in \
 "$script_dir" "$real_dir" \
 "$pm_dir" "${HM_PORTS_DIR:-}" "${PORTS_DIR:-}" "${GAMEDIR:-}" "${TEMP_DATA_DIR:-}" "${EMU_DIR:-}" "${SDCARD_PATH:-}" "${ROM_DIR:-}" \
 "$parent_dir" "$grand_dir" /roms2/ports /roms/ports /roms2/.ports /roms/.ports /opt/roms/ports \
 /userdata/roms/ports /storage/roms/ports /storage/roms2/ports \
 /mnt/union/ports /mnt/sdcard/ports /mnt/mmc/ports /mnt/usb/ports \
 /mnt/union/ROMS/Ports /mnt/sdcard/ROMS/Ports /mnt/mmc/ROMS/Ports /mnt/usb/ROMS/Ports \
 /mnt/mmc/Roms/PORTS /mnt/sdcard/Roms/PORTS /mnt/mmc/Roms/Ports /mnt/sdcard/Roms/Ports \
 /mnt/SDCARD/Data/ports /mnt/SDCARD/Roms/PORTS /mnt/SDCARD/Roms/Ports /mnt/SDCARD/Ports \
 "/mnt/SDCARD/Roms/PORTS (PORTS)" "/mnt/SDCARD/Roms/Ports (PORTS)" \
 "${HOME:-/tmp}/retrodeck/roms/portmaster" "${HOME:-/tmp}/Ports" "${HOME:-/tmp}/ports"; do
 [[ -n $base ]] || continue
 for candidate in \
  "$base/skullgirls" "$base/.ports/skullgirls" \
  "$base/ports/skullgirls" "$base/ports/.ports/skullgirls" "$base/Ports/.ports/skullgirls" "$base/PORTS/.ports/skullgirls" \
  "$base/Ports/skullgirls" "$base/PORTS/skullgirls" \
  "$base/Roms/PORTS/skullgirls" "$base/Roms/Ports/skullgirls" \
  "$base/ROMS/Ports/skullgirls" "$base/ROMS/PORTS/skullgirls" \
  "$base/Data/ports/skullgirls" "$base/roms/.ports/skullgirls" "$base/Roms/PORTS (PORTS)/skullgirls" "$base/roms/ports/skullgirls" "$base/roms/portmaster/skullgirls"; do
  if [[ -r "$candidate/runtime/bin/sg.bin" && -r "$candidate/compat/portcompat.sh" ]]; then sg_root=$(CDPATH= cd -- "$candidate" && pwd -P); break 2; fi
 done
 if [[ ${base##*/} == "skullgirls" ]] && [[ -r "$base/runtime/bin/sg.bin" && -r "$base/compat/portcompat.sh" ]]; then sg_root=$(CDPATH= cd -- "$base" && pwd -P); break; fi
done

if [[ -z $sg_root ]]; then
    printf '%s\n' 'Falta la carpeta skullgirls con su motor y sus bibliotecas.' >&2
    exit 4
fi
root=$sg_root
if [[ $(uname -m) != aarch64 || ! -x $root/runtime/bin/sg.bin ]]; then
    echo "[skullgirls] Se requiere Linux ARM64 (aarch64) y runtime/bin/sg.bin." >&2
    exit 1
fi

mkdir -p "$root/state"
exec > "$root/log.txt" 2>&1
source "$root/compat/portcompat.sh"
source "$root/compat/portlibs.sh"
if [[ -r "$root/compat/memory-session.sh" ]]; then
    source "$root/compat/memory-session.sh"
fi
portcompat_detect
portcompat_load_control N
root=$sg_root
cd -- "$root"
portcompat_controls /opt/inttools/gamecontrollerdb.txt
portcompat_apply_backends
firmware_graphics_dir=
pid=
guard_pid=
sg_clocks_run(){
    [[ -f "$root/runtime/port_clocks.py" ]] || return 0
    command -v python3 >/dev/null 2>&1 || return 0
    if [[ $(id -u) -eq 0 ]]; then
        SKULLGIRLS_GPU_MHZ="${SKULLGIRLS_GPU_MHZ:-400}" python3 -B "$root/runtime/port_clocks.py" "$@" || true
    elif command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        sudo -n env SKULLGIRLS_GPU_MHZ="${SKULLGIRLS_GPU_MHZ:-400}" python3 -B "$root/runtime/port_clocks.py" "$@" || true
    else
        SKULLGIRLS_GPU_MHZ="${SKULLGIRLS_GPU_MHZ:-400}" python3 -B "$root/runtime/port_clocks.py" "$@" || true
    fi
}
sg_cleanup(){
    if [[ -n $guard_pid ]]; then
        kill -TERM "$guard_pid" 2>/dev/null || true
        wait "$guard_pid" 2>/dev/null || true
        guard_pid=
    fi
    sg_clocks_run restore
    if declare -F portcompat_memory_stop >/dev/null 2>&1; then
        portcompat_memory_stop || true
    fi
    if [[ $firmware_graphics_dir == /tmp/portlandia-graphics.* ]]; then
        rm -f -- "$firmware_graphics_dir"/{libEGL.so.1,libGLESv2.so.2,libgbm.so.1,libMali.so}
        rmdir -- "$firmware_graphics_dir" 2>/dev/null || true
    fi
    portcompat_finish
}
sg_signal(){
    if [[ -n $pid ]]; then kill -TERM "$pid" 2>/dev/null || true; wait "$pid" || true; pid=; fi
    exit 143
}
trap sg_cleanup EXIT
trap sg_signal INT TERM HUP
fail(){
    printf '%s\n' "$1" >&2
    if declare -F pm_message >/dev/null; then pm_message "$1" || true; sleep 4; fi
    exit 4
}
data="$root/gamedata"
if [[ ! -s "$data/SkullGirls.exe" ]]; then
    for dir in "$root/gamedata/"*/; do
        if [[ -s "$dir/SkullGirls.exe" ]]; then data=$dir; break; fi
    done
fi
[[ -s "$data/SkullGirls.exe" ]] || fail 'Copia SkullGirls.exe, data01, LOCALE.txt y ProgressionInit.txt del juego para PC en gamedata.'
cd -- "$data"
sha(){
 if command -v sha256sum >/dev/null; then sha256sum "$@"; else busybox sha256sum "$@"; fi
}
sha -c "$root/runtime/game.sha256" || fail 'La revisión de SkullGirls.exe no corresponde al adaptador. Consulta VERSION REQUERIDA.txt.'
while read -r size item; do
    [[ -f "$item" && $(stat -L -c %s "$item") == "$size" ]] || fail "Falta o está incompleto $item en gamedata."
done < "$root/runtime/sizes.txt"
export SG_SHADERS="$root/state/shaders"
command -v python3 >/dev/null || fail 'Se necesita Python 3 para preparar los shaders originales.'
python3 -B "$root/runtime/prepare.py" "$data" "$SG_SHADERS" || fail 'No se pudieron preparar los gráficos. Revisa log.txt.'
export LD_LIBRARY_PATH="$root/runtime/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
source "$root/compat/native-graphics.sh"
engine="$root/runtime/bin/sg.bin"
portlibs_select "$root" "$engine" "${LD_LIBRARY_PATH:-}" || fail 'Revisa EGL, GLES y las bibliotecas ARM64 en log.txt.'
portcompat_before_exec "$engine"
ulimit -c 0
ulimit -s 16384 2>/dev/null || true
unset SG_TEST SG_SHOTS SG_SHOTS_DIR SG_TRACE SG_AUDIO SG_PROFILE SG_INPUT SG_DX SG_MATRIX SG_CHECK SG_CMD_OVERRIDE SG_LITE SG_NO_FBO SG_VSYNC SG_DIAG_GPU SG_DUMP_FRAME SG_TEX_TRACE SG_NO_PERSISTENT SG_NO_PROGBIN HLE_FILETRACE
if [[ -z ${SDL_AUDIODRIVER:-} ]]; then
    sg_rt="${XDG_RUNTIME_DIR:-}"
    sg_rt="${sg_rt%/}"
    if [[ ( -z $sg_rt || ( ! -S "$sg_rt/pulse/native" && ! -S "$sg_rt/pipewire-0" ) ) && ! -S /run/pulse/native ]]; then
        export SDL_AUDIODRIVER=alsa
    fi
    unset sg_rt
fi
export SG_STATE="$root/state"
if declare -F portcompat_memory_start >/dev/null 2>&1 && [[ -r /proc/meminfo ]]; then
    sg_mem_kb=$(awk '/^MemTotal:/{print $2}' /proc/meminfo 2>/dev/null || true)
    if [[ ${sg_mem_kb:-0} -gt 0 && ${sg_mem_kb:-0} -lt 1572864 ]]; then
        PORTLANDIA_MEMORY="${PORTLANDIA_MEMORY:-1}" portcompat_memory_start || true
    fi
    unset sg_mem_kb
fi
sg_clocks_run start
cd -- "$data"
"${PORTLIBS_RUN[@]}" &
pid=$!
if [[ -f "$root/runtime/port_clocks.py" ]] && command -v python3 >/dev/null 2>&1; then
    if [[ $(id -u) -eq 0 ]]; then
        SKULLGIRLS_GPU_MHZ="${SKULLGIRLS_GPU_MHZ:-400}" python3 -B "$root/runtime/port_clocks.py" guard "$pid" &
        guard_pid=$!
    elif command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        sudo -n env SKULLGIRLS_GPU_MHZ="${SKULLGIRLS_GPU_MHZ:-400}" python3 -B "$root/runtime/port_clocks.py" guard "$pid" &
        guard_pid=$!
    else
        SKULLGIRLS_GPU_MHZ="${SKULLGIRLS_GPU_MHZ:-400}" python3 -B "$root/runtime/port_clocks.py" guard "$pid" &
        guard_pid=$!
    fi
fi
status=0
wait "$pid" || status=$?
pid=
printf '[sg] exit=%d\n' "$status"
exit "$status"


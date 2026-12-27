#!/usr/bin/env bash
set -euo pipefail
unset GIT_DIR GIT_WORK_TREE

source_directory=$1
build_directory=$2
configuration=$3
results_directory=$4
expected_kickstart_version=$5
timeout_seconds=$6
emulator_variant=${7:-null-video}

expected_source_commit=877cde8bb3df2c141b5c0847f40da7ca04b30189
emulator="$build_directory/winuae"
run_directory=$(dirname "$results_directory")

if [[ ! -x "$emulator" || ! -f "$configuration" || ! -d "$results_directory" ]]; then
    echo "Missing emulator, configuration, or result directory" >&2
    exit 1
fi
if [[ $(git -C "$source_directory" rev-parse HEAD) != "$expected_source_commit" ]]; then
    echo "The WinUAE source revision is not the verified no-window build" >&2
    exit 1
fi
if [[ "$emulator_variant" == "null-video" ]]; then
    sdl_setting=WINUAE_UNIX_WITH_SDL3:BOOL=OFF
elif [[ "$emulator_variant" == "dummy-audio" ]]; then
    sdl_setting=WINUAE_UNIX_WITH_SDL3:BOOL=ON
    if ! ldd "$emulator" | grep -Eq 'libSDL3\.so.*=> /'; then
        echo "The dummy-audio emulator is not linked to SDL3" >&2
        exit 1
    fi
else
    echo "Unknown emulator variant: $emulator_variant" >&2
    exit 1
fi
for setting in \
    "$sdl_setting" \
    WINUAE_UNIX_WITH_QT_UI:BOOL=OFF \
    WINUAE_UNIX_WITH_INTEGRATED_QT_UI:BOOL=OFF
do
    if ! grep -Fxq "$setting" "$build_directory/CMakeCache.txt"; then
        echo "The WinUAE build is not verified for no-window use: $setting" >&2
        exit 1
    fi
done

unset DISPLAY WAYLAND_DISPLAY
export SDL_VIDEODRIVER=dummy
export SDL_AUDIODRIVER=dummy

emulator_pid=
stop_emulator() {
    if [[ -z "$emulator_pid" ]]; then
        return
    fi
    if kill -0 "$emulator_pid" 2>/dev/null; then
        kill -INT "$emulator_pid" 2>/dev/null || true
        for ((attempt = 0; attempt < 20; attempt++)); do
            if ! kill -0 "$emulator_pid" 2>/dev/null; then
                break
            fi
            sleep 0.25
        done
    fi
    if kill -0 "$emulator_pid" 2>/dev/null; then
        kill -TERM "$emulator_pid" 2>/dev/null || true
        sleep 1
    fi
    if kill -0 "$emulator_pid" 2>/dev/null; then
        kill -KILL "$emulator_pid" 2>/dev/null || true
    fi
    wait "$emulator_pid" 2>/dev/null || true
}
trap stop_emulator EXIT

cd "$run_directory"
"$emulator" -f "$configuration" -s use_gui=no > winuae.log 2>&1 &
emulator_pid=$!

deadline=$((SECONDS + timeout_seconds))
while ! printf 'CM3_DONE\n' | cmp -s - "$results_directory/Done" && \
      [[ "$SECONDS" -lt "$deadline" ]]; do
    if ! kill -0 "$emulator_pid" 2>/dev/null; then
        echo "WinUAE exited before the guest completed" >&2
        exit 1
    fi
    sleep 1
done
if ! printf 'CM3_DONE\n' | cmp -s - "$results_directory/Done"; then
    echo "Timed out before the guest finished writing its completion marker" >&2
    exit 1
fi

sleep 1
stop_emulator
emulator_pid=
trap - EXIT

if [[ "$emulator_variant" == "null-video" ]]; then
    if ! grep -Fq 'no window presenter available, continuing headless' "$run_directory/winuae.log"; then
        echo "WinUAE did not confirm the no-window presenter" >&2
        exit 1
    fi
elif ! grep -Fq 'SDL3: audio initialized:' "$run_directory/winuae.log"; then
    echo "WinUAE did not initialize SDL3 dummy audio" >&2
    exit 1
fi
if ! printf 'CM3_STARTED\n' | cmp -s - "$results_directory/Started"; then
    echo "The guest startup marker is missing or incorrect" >&2
    exit 1
fi
if ! grep -Fq "Kickstart $expected_kickstart_version," "$results_directory/BootInfo"; then
    echo "The guest did not boot the expected Kickstart version" >&2
    exit 1
fi
if [[ ! -s "$results_directory/Output" ]]; then
    echo "The guest did not write Shell output" >&2
    exit 1
fi

echo "Guest Shell output: $results_directory/Output"

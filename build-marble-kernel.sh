#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
refresh=0

if [[ "${1:-}" == "--refresh" ]]; then
    refresh=1
    shift
fi
if [[ $# -gt 0 ]]; then
    printf 'Usage: %s [--refresh]\n' "$0" >&2
    exit 2
fi

if [[ -d "$script_dir/.repo" ]]; then
    android_root="$script_dir"
elif [[ "$script_dir" == */.repo/local_manifests ]]; then
    android_root="$(cd -- "$script_dir/../.." && pwd -P)"
else
    printf 'Run this script from an Android checkout root or keep it in .repo/local_manifests.\n' >&2
    exit 2
fi

source_root="$android_root/kernel/platform/kernel-6.6"
kernel_root="$android_root/out/.marble-kernel-workspace"
bazel="$kernel_root/tools/bazel"
output_dir="$android_root/out/marble-kernel"
jobs="${JOBS:-$(nproc --all)}"

if [[ ! -x "$source_root/tools/bazel" ]]; then
    printf 'Kleaf launcher not found: %s\n' "$source_root/tools/bazel" >&2
    printf 'Copy kernel-6.6.xml into .repo/local_manifests and run repo sync -g kernel-platform-66.\n' >&2
    exit 1
fi

if [[ $refresh -eq 1 ]]; then
    rm -rf "$kernel_root"
fi

if [[ ! -f "$kernel_root/.marble-kernel-workspace" ]]; then
    if [[ -e "$kernel_root" ]]; then
        printf 'Workspace exists without its marker: %s\n' "$kernel_root" >&2
        printf 'Move it aside or remove it, then rerun this script.\n' >&2
        exit 1
    fi
    mkdir -p "$kernel_root"
    shopt -s dotglob nullglob
    for source_entry in "$source_root"/*; do
        case "${source_entry##*/}" in
            out|bazel-bin|bazel-out|bazel-testlogs|bazel-ws) continue ;;
        esac
        if ! cp -al "$source_entry" "$kernel_root/"; then
            printf 'Could not hardlink the kernel workspace. Keep Android source and OUT_DIR on the same filesystem.\n' >&2
            exit 1
        fi
    done
    shopt -u dotglob nullglob

    # Kleaf's standalone initramfs depmod also needs these GKI modules.
    module_list="$kernel_root/vendor/xiaomi/marble-kernel/modules.list.msm.waipio"
    temp_list="$(mktemp "${module_list}.XXXXXX")"
    cp "$module_list" "$temp_list"
    for module in qcom_ice.ko rfkill.ko libarc4.ko; do
        if ! grep -Fxq "$module" "$temp_list"; then
            printf '%s\n' "$module" >> "$temp_list"
        fi
    done
    mv "$temp_list" "$module_list"
    touch "$kernel_root/.marble-kernel-workspace"
fi

mkdir -p "$output_dir"
cd "$kernel_root"

targets=(
    //vendor/xiaomi/marble-kernel:waipio_perf_dist
    //vendor/xiaomi/marble-build:marble_dist
)

for target in "${targets[@]}"; do
    printf '\n==> Building %s\n' "$target"
    "$bazel" run \
        --jobs="$jobs" \
        --show_progress \
        --show_progress_rate_limit=1 \
        --color=no \
        --config=fast \
        --nokleaf_localversion \
        "$target" \
        -- "--destdir=$output_dir"
done

printf '\nBuild artifacts: %s\n' "$output_dir"
find "$output_dir" -maxdepth 1 -type f -printf '%f\n' | sort

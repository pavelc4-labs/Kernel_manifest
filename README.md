# Minimal Marble kernel build

This setup syncs the Android 6.6 Kleaf toolchain plus Marble's kernel, DTS,
build rules, and external modules. It does not sync the LineageOS ROM source.

## One-time setup

```sh
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs
mkdir -p .repo/local_manifests
cp /path/to/lineage-marble-local-manifest/kernel-6.6.xml .repo/local_manifests/
cp /path/to/lineage-marble-local-manifest/marble.xml .repo/local_manifests/
cp /path/to/lineage-marble-local-manifest/build-marble-kernel.sh .repo/local_manifests/
repo sync -c -g kernel-platform-66 -j"$(nproc --all)" --depth=1 --no-tags --optimized-fetch
```

Keep these three files in `.repo/local_manifests/`. The group filter limits
sync to the kernel 6.6 projects, including the Marble build repos.

## Build

From the Android checkout root:

```sh
./.repo/local_manifests/build-marble-kernel.sh
```

The script builds Kleaf's `waipio_perf_dist` and Marble's `marble_dist`. It
places the kernel, DTB/DTBO, DLKM images, and external modules under
`out/marble-kernel/`. Bazel's incremental cache stays in the kernel workspace,
so later builds reuse it. The workspace uses hardlinks to the synced source,
and adds the GKI `qcom_ice`, `rfkill`, and `libarc4` module entries in its own
copy of the module list; the synced repos stay untouched. Pass `--refresh`
after updating repos to recreate that workspace and its Bazel cache.

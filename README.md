# Minimal Marble kernel build

This standalone repo manifest syncs the Android 6.6 Kleaf toolchain, Marble's
kernel and device trees, build rules, and external modules. It does not sync
the LineageOS ROM source. `default.xml` includes `kernel-6.6.xml` and
`marble.xml`, so the local manifests do not need to be copied into the checkout.

## Sync

Publish `default.xml`, `kernel-6.6.xml`, `marble.xml`, and
`build-marble-kernel.sh` on the `main` branch of
`pavelc4-labs/Kernel_manifest`. Then run these commands in an empty directory:

```sh
repo init -u https://github.com/pavelc4-labs/Kernel_manifest.git -b main --git-lfs
repo sync -c -g kernel-platform-66 -j24 --no-tags --optimized-fetch
```

The group filter selects the kernel 6.6 projects, including the Marble repos.
`repo init` uses the server's default shallow depth; `repo sync` does not take a
`--depth` option.

## Build

From the checkout root:

```sh
./.repo/manifests/build-marble-kernel.sh
```

The script builds Kleaf's `waipio_perf_dist` and Marble's `marble_dist`. It
places the kernel, DTB/DTBO, DLKM images, and external modules under
`out/marble-kernel/`. Bazel's incremental cache stays in the kernel workspace,
so later builds reuse it. The workspace uses hardlinks to the synced source,
and adds the GKI `qcom_ice`, `rfkill`, and `libarc4` module entries in its own
copy of the module list; the synced repos stay untouched. Pass `--refresh`
after updating repos to recreate that workspace and its Bazel cache.

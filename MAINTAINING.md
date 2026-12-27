# Maintaining WigNix x86_64

Which packages this branch tracks by itself, where their new versions come
from, and what the branch changes in packages that come from Void.
[BUILDING.md](./BUILDING.md) covers building and the upstream update.

## Packages tracked here

Void's `update-check` reads most of the upstreams:

```
for p in nchat helium wignix-helium-extras librewolf nvm \
    rustup-init monero-gui monero memtest_vulkan \
    tp_smapi-modules libimobiledevice-glue libtatsu glaxnimate \
    gmenu-dbusmenu-proxy wignix-menu libplist libusbmuxd \
    libimobiledevice usbmuxd snes9x-gtk umockdev \
    libvirt-python3 libvirt amdgpu_top keepassxc; do
    r=$(timeout 90 ./xbps-src update-check $p 2>&1 |
        grep -v '^=>' | head -3 | tr '\n' ' ')
    echo "$p: ${r:-current}"
done
```

It lists every newer tag, pre-releases included: take the highest plain
release. The table says where to look for the ones it cannot read.

Bump one:

```
sed -i 's/^version=.*/version=<new>/; s/^revision=.*/revision=1/' \
    srcpkgs/<pkg>/template
./xbps-src -A x86_64 fetch <pkg>     # reports the sha256 mismatch
sha256sum hostdir/sources/<pkg>-<new>/*
sed -i 's/^checksum=.*/checksum=<sum>/' srcpkgs/<pkg>/template
./xbps-src -A x86_64 pkg <pkg>
```

`xbps-src fetch` installs the package's dependencies first and builds any
whose template moved. For a large tarball, download it into
`hostdir/sources/<pkg>-<ver>/` under the distfile's name and `sha256sum`
it there.

A patch that no longer applies stops the build at "patching". Refresh it:
`./xbps-src -A x86_64 extract <pkg>`, edit under
`masterdir-x86_64/builddir/`, `diff -u` back into
`srcpkgs/<pkg>/patches/`.

| Package(s) | Upstream | Note |
|---|---|---|
| nchat | github.com/d99kris/nchat tags | 1 patch |
| helium | github.com/imputnet/helium-linux releases | take the newest `x.y.z.n` release tag. Five pins: `version` = that tag; `_helium_rev` = the `helium-chromium` submodule commit at the tag; `_chromium` = `chromium_version.txt` in the helium tarball at that commit; `_search_data`, `_onboarding`, `_ublock` = the `version =` lines of `deps.ini` there. Chromium tarballs come from tarballs.imput.net and their sums from github.com/imputnet/chromium-tarballs releases (`<file>.hashes`). Download all seven distfiles into `hostdir/sources/helium-<ver>/` first (3.3 GB), check the two chromium sums against the published ones, then write the seven-line `checksum=` block in distfiles order. Our `files/*.patch` are checked against each new Chromium major. Hours to build |
| wignix-helium-extras | github.com/insin/control-panel-for-twitter releases | extension bundle, loaded with `--load-extension` from flags.d |
| librewolf | librewolf.dev package API (`https://librewolf.dev/api/v1/packages/librewolf?type=generic&q=librewolf-source`) | `version` = Firefox version, `_lwrel` = the `-N` suffix, usually 1. Download the 1.2 GB tarball straight into `hostdir/sources/librewolf-<ver>/`. The patches are named for the Firefox version they were written against. Hours to build; its profiling run binds a fixed TCP port, so one librewolf build at a time on a host |
| nvm | github.com/nvm-sh/nvm tags | |
| rustup-init | static.rust-lang.org/rustup/rustup-init.sh (unversioned; `release-stable.toml` there names the version) | the checksum pins the script; when the fetch reports a mismatch, set `version` to the rustup release and the new sha256 |
| monero-gui, monero | downloads.getmonero.org `gui/monero-gui-source-v<ver>.tar.bz2` and `cli/monero-source-v<ver>.tar.bz2`; versions on github.com/monero-project releases; sums in getmonero.org/downloads/hashes.txt (compare before building) | both move together; update-check does not read that site |
| snes9x-gtk | github.com/snes9xgit/snes9x releases; archive tarball `archive/<ver>.tar.gz` | builds the `gtk/` frontend with CMake; `-DUSE_SLANG=OFF` because the archive leaves the glslang and SPIRV-Cross submodules empty; `repository=nonfree` |
| memtest_vulkan | github.com/GpuZelenograd/memtest_vulkan tags | |
| tp_smapi-modules | github.com/linux-thinkpad/tp_smapi releases | also rebuilt (`revision+1`) after every linux-sandy (`kernel-update.sh sandy` does it) |
| broadcom-wl | dead upstream: Void's `broadcom-wl-dkms` distfile plus patches | only rebuilt (`revision+1`) after every linux-ivy (`kernel-update.sh ivy` does it) |
| smi2021-modules, apfs-modules | their templates name the source | smi2021 after every linux-sandy, apfs after every linux-ivy (`kernel-update.sh`) |
| libplist, libusbmuxd, libimobiledevice, usbmuxd, libimobiledevice-glue, libtatsu | github.com/libimobiledevice releases | ahead of Void; move as a set; drop ours once Void passes them |
| umockdev | github.com/martinpitt/umockdev releases | ahead of Void |
| libvirt-python3 | pypi.org/project/libvirt-python | must equal `libvirt`'s version: its generator fails on any API the binding does not know. Bump it with the library |
| glaxnimate | download.kde.org/stable/glaxnimate | `mlt7` pins a glaxnimate commit and a thorvg fork commit in its template; move both together |
| gmenu-dbusmenu-proxy | plasma-workspace 5.27.x, `download.kde.org/stable/plasma/<ver>/plasma-workspace-<ver>.tar.xz` (the directory index hides them; request the tarball, 302 = exists) | Plasma 6 dropped it; stays on 5.27 |
| wignix-menu | github.com/helloSystem/Menu, `_commit` | 2 patches; bump `_commit`, keep `version` as the date |
| the ArtCraft apps (cadcraft, craft-anything, deckcraft, designcraft, effectcraft, figcraft, filmcraft, gridcraft, lightcraft, materialcraft, pdfcraft, photocraft, soundcraft, texturecraft, vectorcraft, wordcraft) and artcraft-launcher | github.com/storytold/<name> tags (the launcher's repository is `craft-launcher`); fonts github.com/storytold/craft-fonts, newest commit | not in the tree or on the disc. Their templates are generated: `wignix-mklive/artcraft/gen.py` writes all 17 into `srcpkgs/`. To update, edit the `APPS` rows (version, sha256) and `FONTS`/`FONTS_SHA` in `gen.py` and run it; never edit the templates by hand. The fonts tarball is a second distfile of every app; move its pin with the apps. Build in order with `artcraft/runq.sh <pkg>...`; Rust with fat LTO, 20 to 40 minutes each |
| wmbattery wmbio wmcube wmeyes wmfortune wmhikikomori wmsun wmtimer wmweather+ | dockapps.net and project pages | years between releases |
| wmtime wmtrash wmwebcam wmspaceweather | github.com/window-maker/dockapps, shared `_commit` | bump the commit in all four |
| nouveau-firmware | extraction from the NVIDIA 325.15 driver | fixed |
| linux-sandy, linux-ivy, linux-tiger | kernel.org stable | `kernel-update.sh <machine>` in `wignix-mklive`; keep the three on the same release |
| wignix-installer, wignix-record | the `wignix-installer` and `wignix-record` repositories, `_commit` | |
| wignix-display, wignix-fan, wignix-vnc, w520-modifications, macpro2013-modifications, x1nano-modifications, sandy-sysctl, ivy-sysctl, tiger-sysctl, wmaker-desktop | this tree (`files/`) | no upstream; `revision+1` on change |

## Void packages this branch changes

On an upstream update these are the files that can conflict. Rule: take
upstream's `version`, `checksum` and patches, put our change back,
`revision` = upstream's plus one.

```
git diff <upstream-base> -- srcpkgs/<pkg>    # what ours is, exactly
```

**Our patches** (re-check whenever the package's version changes):

| Package | Ours |
|---|---|
| WindowMaker | the `wignix-*` patches and `fit-usable-area`, `net-wm-icon-bounds`, `randr-geometry`, applied in `LC_ALL=C` name order; the source of truth is the `wignix-windowmaker` repository (one commit per patch; a new patch gets a name that sorts after the others); plus `files/` (root menu, xinitrc, Xresources, tools) and the post_install defaults |
| mesa | `patches/nvc0-*.patch` (nouveau GL on Fermi), `patches/nvk-*.patch` (NVK on Fermi, under `src/nouveau` only), `r300-vertex-samplers.patch`; sources of truth are the `wignix-mesa` and `wignix-nouveau` repositories; rebuild the i686 package too (multilib) |
| linux-sandy, linux-ivy, linux-tiger | each has its own `patches/` and allow-list config (`files/sandy.config`, `ivy.config`, `tiger.config`); the `wignix-kernel` repository holds the same changes as commits, one branch per kernel (`sandy`, `ivy`, `tiger`) |
| kdenlive | `hw-decode-probe.patch`, `files/kdenliverc` |
| keepassxc | `progressbar-horizontal.patch`, `quick-unlock-off.patch` |
| xbps | `0001-ssh-transport.patch`, `files/ssh_known_hosts`, the repository URLs in post_install |
| surf | `patches/01..07-*.diff` (suckless configuration) |
| xscreensaver | `no-version-heading.patch` |
| xf86-video-ati | `0001-dri3-shared-pixmap-pre-r600.patch` |
| firebird3 | `configure-ac-editline-fi.patch` |
| qemu-user | `musl-initialize-msghdr.patch`, `tcg-overflow.patch` |
| llvm19-bootstrap | a copy of llvm19's patch directory; refresh from it |
| slim, pipewire, terminus-font, base-files, void-artwork | `files/` and INSTALL/REMOVE changes, no patches |
| rxvt-unicode | `files/wignix-theme` perl extension (dark/light switch), installed in `post_install`; its key binding is in WindowMaker's `files/Xresources` |

**Template-only changes** fall in three families:

- Machine name (history). While the trees used their own labels
  (`x86_64_sandy` and others), templates with a bare `x86_64)` case or a raw
  `$XBPS_TARGET_MACHINE` as a triplet were widened to `x86_64*)`. The plain
  `x86_64` label matches them as upstream does.
- C23. autoconf 2.73 appends `-std=gnu23` to `CC`; packages with K&R
  prototypes or their own `bool` get `-std=gnu17`, or
  `ac_cv_prog_cc_c23=no` when a two-word `$CC` breaks a configure probe:
  bluez, cvs, fortune-mod, libsasl, libunwind, nftables, oath-toolkit,
  vde2, openjdk*, ghc.
- Build fixes: binutils, findutils, libarchive, muon-bootstrap, ffmpeg6,
  geany-plugins, glibc, gpm, iptables, libbluray (builds with
  openjdk17: its BD-J sources need Java 9), mlt7, nspr, nss, nuspell,
  perl, python3-wheel, tar, zramen.

`etc/conf` turns off rdma-core's `docs` option: its man pages need pandoc,
which builds GHC from source and fetches from Hackage mid-build.

Messages worth knowing:

- "1 out of 1 hunk ignored" while patching: the source already has the
  change; delete the patch.
- `SONAME bump detected`: xbps-src only prints it when `common/shlibs` is
  stale, and an upstream update brings `common/shlibs` along, so bumps
  pass silently. Run `check-shlibs.sh` (in `wignix-mklive`) after the
  builds.
- `this package cannot be built for x86_64`: `-A x86_64` was left
  off.

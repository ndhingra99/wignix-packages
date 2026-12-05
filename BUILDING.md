# Building WigNix sandy

How to build the package tree of this branch, bring in changes from
upstream Void, and build the installer disc.

Upstream base: void-packages `ff65d0f7be2674d13ae8c92d33a8e0abe3dae99e`.
The update procedure below reads and rewrites this line.

## Layout

Two checkouts side by side, both on branch `sandy`:

```
wignix-packages/    this tree: templates, xbps-src
wignix-mklive/      the lists, the build scripts, the live disc tooling
```

In `wignix-mklive`:

```
pkglist.txt         top-level packages on the disc
machines.txt        one package per machine (w520-modifications,
                    macpro2013-modifications); the installer picks by DMI
multilib.txt        sources built as 32-bit packages for Steam
iso-drop.txt        packages moved from the live system to the disc's
                    repository when the disc is over size
live-include/       files copied over the live system
live-include-headless/    the same for the server disc
build-all.sh        builds everything the disc needs
build-multilib.sh, build-multilib-missing.sh    the 32-bit set
rebuild-chroot.sh   rebuilds the toolchain and the chroot
kernel-update.sh    newest stable kernel: fetch, build, boot test
check-shlibs.sh     finds dependents a soname bump left behind
build-iso.sh        builds the disc
artcraft/           generator and build queue for the ArtCraft packages
FIRMWARE.md         the NVIDIA firmware for the live disc
```

The scripts write their logs and failure lists to `wignix-mklive/logs/`.

The host is an x86_64 Void system. Packages are built natively for the
xbps architecture `x86_64_sandy` (`-march=sandybridge`); nothing comes from
Void's binary repository. `etc/conf` names the repository `sandy`, so
binaries land in `hostdir/binpkgs/sandy/` (`nonfree/`, `multilib/` below it).

Not in any repository, to be supplied on the build machine:

- `hostdir/keys/module-signing.pem`, the kernel module signing key (below).
- `wignix-mklive/live-include/usr/lib/firmware/`, NVIDIA firmware for the
  W520 on the live disc. It is not redistributable; the disc builds and
  works without it. `FIRMWARE.md` in `wignix-mklive` says what it is for
  and how to extract it.
- `wignix-mklive/keys/wignix-sandy-privkey.pem`, the key the published
  repository is signed with, and `keys/*.plist`, its public half, which
  the disc trusts. `publish-repo.sh` creates both. Without a plist the
  disc installs from itself only.
- While the `wignix-installer` and `wignix-record` repositories are
  private, their source tarballs. The templates fetch
  `github.com/ndhingra99/wignix-<name>/archive/<_commit>.tar.gz`; put the
  same archive where xbps-src looks for it:

  ```
  n=installer; c=<_commit>; v=<version>
  mkdir -p hostdir/sources/wignix-$n-$v
  git -C ../wignix-$n archive --format=tar \
      --prefix=wignix-$n-$c/ $c | gzip -n -6 \
      > hostdir/sources/wignix-$n-$v/$c.tar.gz
  ```

## Building the packages

Every command runs in `wignix-packages` and passes `-A x86_64_sandy`.
One `xbps-src pkg` per build chroot at a time.

### The build chroot, first time

There are no `x86_64_sandy` binaries to start from, so the chroot is built
from source with the host's compiler, then its packages are rebuilt inside
it so nothing from the host leaks into what ships:

```
./xbps-src -A x86_64_sandy bootstrap
../wignix-mklive/rebuild-chroot.sh
cat masterdir-x86_64_sandy/.xbps_chroot_init    # x86_64_sandy
```

`rebuild-chroot.sh` builds kernel-libc-headers, glibc, binutils, gmp, mpfr,
libmpc and gcc with `-f`, then every other package already in the
repository, and recreates the chroot from the result (`zap`,
`binary-bootstrap`). With a repository already in `hostdir/binpkgs/sandy`
only `./xbps-src -A x86_64_sandy binary-bootstrap` is needed. A chroot
builds for the architecture written in its `.xbps_chroot_init`, whatever
`-A` says; check it before using one.

### The module signing key

`linux-sandy` signs its modules and stops without the key:

```
mkdir -p hostdir/keys
openssl req -new -nodes -utf8 -sha512 -days 36500 \
    -batch -x509 -subj "/CN=WigNix module signing/" \
    -outform PEM -out hostdir/keys/module-signing.pem \
    -keyout hostdir/keys/module-signing.pem
```

Keep the same key for every kernel and out-of-tree module build. It is
never committed.

### The package set

```
cd ../wignix-mklive
./build-all.sh > logs/build-all.log 2>&1
cat logs/build-all.failed
```

Order: the kernel and its out-of-tree modules, the tools the disc build
installs (syslinux, grub, memtest86+, mtools, ...), `machines.txt`,
`pkglist.txt`, the browsers last. A failure is recorded and the run
continues; a rerun only builds what is missing. `librewolf` and `helium`
take hours each; never build two browsers at once.

The 32-bit packages for Steam are built in an i686 chroot (bootstrapped
from Void's i686 repository) and land in `hostdir/binpkgs/sandy/multilib`:

```
./build-multilib.sh > logs/build-multilib.log 2>&1
./build-multilib-missing.sh
```

The second script dry-runs an install of every `-32bit` entry of
`pkglist.txt`, adds the sources still missing to `multilib.txt` and builds
them until nothing is missing. `build-iso.sh` fails on the same missing
packages otherwise.

One package by hand, from `wignix-packages`:

```
./xbps-src -A x86_64_sandy pkg <pkg>
```

Rules:

- After editing a template whose package is already built, raise
  `revision=`. `etc/conf` sets `XBPS_PRESERVE_PKGS=yes`, so an existing
  binary at the same version is never rebuilt. `-f` forces one package.
- After fixing a package that failed as a dependency, run
  `./xbps-src -A x86_64_sandy clean <pkg>`; otherwise the stale build
  directory resumes past the step you fixed.
- A template in a fork-changed state carries upstream's `revision` plus one.
- A failed build leaves its dependencies installed in the chroot, and a
  later build can pass or fail because of them. When in doubt:
  `./xbps-src -A x86_64_sandy zap` and `binary-bootstrap`.
- A bare `x86_64)` in a template's `case "$XBPS_TARGET_MACHINE"` does not
  match `x86_64_sandy`. Use `x86_64|x86_64_*)`.

### Kernel

`srcpkgs/linux-sandy`: version from kernel.org stable, configuration from
the allow-list `files/sandy.config`, patches from `wignix-kernel`.

```
cd ../wignix-mklive
./kernel-update.sh --check    # template version, newest stable
./kernel-update.sh
```

It downloads the new sources, checks them against kernel.org's signed
sums, sets `version`, `revision=1` and `checksum` in the template, builds
`linux-sandy`, raises `revision` of `broadcom-wl`, `tp_smapi-modules`,
`smi2021-modules` and `apfs-modules` and builds them against the new
kernel, then boots the kernel in QEMU as a Sandy Bridge CPU. The build
stops at "patching" when a patch no longer fits, and at configure when an
allow-list option is dropped.

After a change to `files/sandy.config` or a patch only: raise `revision=`,
`./xbps-src -A x86_64_sandy pkg linux-sandy`, then the four module packages
the same way.

## Bringing in upstream changes

The branch is a snapshot of void-packages with the fork's changes on top;
it shares no history with upstream, so updates are applied as a diff
between two upstream commits, three-way merged into this tree.

```
git status --short | wc -l            # must be 0: commit first
git remote add void \
    https://github.com/void-linux/void-packages.git   # once
OLD=$(sed -n 's/^Upstream base: void-packages `\(.*\)`\.$/\1/p' \
    BUILDING.md)
git fetch --depth=1 void $OLD         # the base, if not here yet
git fetch --depth=1 void master
NEW=$(git rev-parse FETCH_HEAD)
```

Limit the diff to what this tree holds (it keeps only the packages WigNix
needs), then apply:

```
{ git ls-tree --name-only $NEW | grep -vx 'srcpkgs\|\.github'
  ls srcpkgs | sed 's|^|srcpkgs/|'; } > /tmp/paths
git diff --full-index --no-renames $OLD $NEW \
    -- $(cat /tmp/paths) > /tmp/upstream.diff
git apply --3way /tmp/upstream.diff
git diff --name-only --diff-filter=U  # conflicts
```

Conflicts appear only in files this branch changed (mesa, kdenlive,
pipewire, WindowMaker and the like). For each: take upstream's `version`,
`checksum` and patches, put the fork's change back, set `revision` to
upstream's plus one, `git add` the file. If upstream now contains the
fork's fix, take upstream's file unchanged:

```
git checkout $NEW -- srcpkgs/<pkg>
```

`git apply` can fall back to plain application and leave a fork-changed
template at upstream's new revision. List the templates that still differ
from upstream and check each one's `revision`:

```
for t in $(git diff --name-only $NEW -- 'srcpkgs/*/template'); do
    u=$(git show $NEW:$t 2>/dev/null | sed -n 's/^revision=//p')
    o=$(sed -n 's/^revision=//p' $t)
    [ -n "$u" ] && [ "$o" -le "$u" ] && echo "$t: ours $o, upstream $u"
done
```

Packages of the fork that have no upstream template are listed too when
their name exists upstream; ignore those that are meant to differ.

Check the templates the update touched for new bare `x86_64)` cases:

```
git diff --name-only $OLD $NEW -- 'srcpkgs/*/template' |
    xargs -r awk '/^[ \t]*[^#]*(^|[ \t|(])x86_64\)/ {print FILENAME": "$0}' \
    2>/dev/null | grep -v 'x86_64_\*'
```

Then record the new base (the `Upstream base:` line at the top of this
file) and rebuild:

- If gcc, glibc, binutils or kernel-libc-headers moved, rebuild the chroot
  first: `../wignix-mklive/rebuild-chroot.sh` (delete
  `logs/rebuild-chroot.done` there before a new run).
- Otherwise rebuild what moved. xbps-src skips a package whose binary
  exists at the template's version, so build every changed template that
  has a binary; dependencies come first on their own:

  ```
  for p in $(git diff --name-only $OLD $NEW -- srcpkgs |
      cut -d/ -f2 | sort -u); do
      [ -f srcpkgs/$p/template ] || continue
      ls hostdir/binpkgs/sandy/$p-[0-9]*.xbps \
          hostdir/binpkgs/sandy/nonfree/$p-[0-9]*.xbps \
          >/dev/null 2>&1 || continue
      ./xbps-src -A x86_64_sandy pkg $p || echo $p >> failed.txt
  done
  ```

  then `build-all.sh`, which picks up anything new.
- A library whose soname changed needs its dependents rebuilt
  (`revision` plus one each). `../wignix-mklive/check-shlibs.sh` prints
  "<package> <library>" for every library something requires and nothing
  provides; `XBPS_ARCH=x86_64_sandy xbps-query -i
  --repository=hostdir/binpkgs/sandy -R -X <libpkg>` lists all dependents
  of one library package.
- A package that now needs a template this tree does not have fails with
  "template not found". Fetch it from upstream, with its subpackage links:

  ```
  git checkout $NEW -- srcpkgs/<pkg>
  git ls-tree --name-only $NEW srcpkgs/ |
      while read l; do
          [ "$(git cat-file -p $NEW:$l 2>/dev/null)" = "<pkg>" ] &&
              git checkout $NEW -- $l
      done
  ```

- A distfile whose checksum no longer matches: take the file from
  `https://sources.voidlinux.org/<pkg>-<version>/` into
  `hostdir/sources/<pkg>-<version>/`.
- "1 out of 1 hunk ignored" while patching means the source already has
  the change: delete the fork's patch.

`wignix-mklive` follows void-mklive the same way: the same commands in
that checkout, with `https://github.com/void-linux/void-mklive.git` as the
remote and no path limit.

## Creating the installer disc

The disc is a live system with the installer and a repository of every
package, so it installs without a network. The build host supplies
`mksquashfs` and `xorriso` (packages `squashfs-tools`, `xorriso`, both on
the package list). In `wignix-mklive`, after the packages are built:

```
./build-iso.sh             # iso/wignix-sandy-<date>.iso
./build-iso.sh headless    # iso/wignix-sandy-headless-<date>.iso
```

It needs no root: it runs `mklive.sh` in a user namespace against
`../wignix-packages/hostdir/binpkgs/sandy`.

- The disc must stay under 4.7 GB (a DVD) and the script fails when it is
  over. Name the largest optional packages in `iso-drop.txt`: they leave
  the live system and stay installable from the disc's repository.
- The `machines.txt` packages ride inside the live system as a small
  repository; the installer installs the one that matches the machine.
- `live-include/` logs `wig` in on the first console and starts X. The
  headless disc adds `live-include-headless/`: no X, sshd on with password
  logins, port 22 open.
- The live kernel command line is what the Mac Pro 6,1 needs to boot; it
  is harmless on the W520.
- The initramfs is zstd, the only compression `linux-sandy` unpacks.

Write it to a DVD or a USB stick:

```
dd if=iso/wignix-sandy-<date>.iso of=/dev/sdX bs=4M conv=fsync
```

The disc installs to the internal drive with `sudo wignix-installer` from
the live session.

## Publishing the repository

Installed machines update from `ssh://repo@wignix.net/sandy`. In
`wignix-mklive`, with both trees committed:

```
./publish-repo.sh
```

With the X1 Nano disc in use, publish its list as well:

```
./publish-repo.sh ../../tiger/wignix-mklive/pkglist.txt
```

It stages the closure of `pkglist.txt` and `machines.txt` (and of each
list given) with the corresponding source under `repo-publish/sandy/`, signs that copy with
`keys/wignix-sandy-privkey.pem`, writes the public half to `keys/` for
the next disc, and rsyncs the copy to `publish@wignix.net:sandy/`. The
SSH key of whoever runs it has to be the one given to the server's
`setup.sh`.

A machine gets access by running `wignix-enroll` once as its user: it
enrols that user's SSH key with the server. The server side is in
`wignix-website`, `server/README.md`.

A disc built before the first publish has no key in `keys/`; build the
disc after publishing.

## Building on a WigNix machine, moving the build

A machine installed from the sandy disc can build every branch: sandy and
tiger natively, i586 as a cross build. The package list carries what the
tools need (`git`, `base-devel`, `bsdtar`, `rsync`, `squashfs-tools`,
`xorriso`, `qemu`, `curl`), and the kernel allows the user namespaces
xbps-src and the image scripts run in. The build user needs an entry in
`/etc/subuid` and `/etc/subgid` (`useradd` writes one).

Every command in this file is the same there. The i586 tree's host
chroot and the 32-bit chroot come from Void's `x86_64` and `i686`
repositories on any machine (`-A x86_64`, `-A i686`); those two need the
network.

To move the work to another machine, copy the whole directory; the build
chroots are left out and recreated:

```
rsync -aH --exclude='masterdir-*' \
    old:wignix/ ~/wignix/
cd ~/wignix/sandy/wignix-packages
./xbps-src -A x86_64_sandy binary-bootstrap
cat masterdir-x86_64_sandy/.xbps_chroot_init    # x86_64_sandy
cd ../wignix-mklive
./build-all.sh > logs/build-all.log 2>&1
```

`hostdir/` travels with the copy: the built packages, the downloaded
sources and `hostdir/keys/module-signing.pem`. `binary-bootstrap` takes
the chroot from the packages already built, so nothing is bootstrapped
from source again, and `build-all.sh` continues with what is missing. A
package that was being built when the copy was taken is simply built
again. `wignix-mklive/keys/` (the repository signing key) is not in git
either and comes with the copy.

For i586, in `~/wignix/i586/wignix-packages`: `./xbps-src -A x86_64
binary-bootstrap`, then `build-closure.sh` as usual.

## The X1 Nano (tiger)

The ThinkPad X1 Nano Gen 1 runs the sandy packages unchanged; a Tiger
Lake CPU has every instruction they use. What it has of its own lives in
this tree and is published in the same repository:

- `linux-tiger`: the kernel, with its own allow-list
  (`srcpkgs/linux-tiger/files/tiger.config`) and compiled
  `-march=tigerlake`. A kernel is never run on the build host, so it
  builds anywhere. It conflicts with `linux-sandy`.
- `x1nano-modifications`: the machine package.
- `intel-media-driver`, `intel-gmmlib`, `alsa-tools`, `python3-alsa`:
  unchanged Void templates the X1 Nano list needs.

Its disc is built from the `tiger` branch of `wignix-mklive`, checked out
beside the sandy directory:

```
wignix/sandy/wignix-packages    this tree
wignix/tiger/wignix-mklive      pkglist.txt, build-all.sh, build-iso.sh
wignix/tiger/wignix-kernel      the kernel source the template's patches mirror
```

```
cd ../../tiger/wignix-mklive
./build-all.sh > logs/build-all.log 2>&1    # after the sandy build
./build-iso.sh
```

`build-all.sh` there builds its list in this tree; after a sandy build
that is the kernel and the few packages above. `kernel-update.sh` there
moves `linux-tiger` to a newer release.

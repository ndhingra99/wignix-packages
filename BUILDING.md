# Building WigNix sandy

How to build the package tree of this branch, bring in changes from
upstream Void, and build the installer disc.

Upstream base: void-packages `988619731769a568ed4a48f6c688c3be23a4f165`.
The update procedure below reads and rewrites this line.

## Layout

Checkouts side by side, all on branch `sandy`:

```
wignix-packages/    this tree: templates, xbps-src
wignix-mklive/      mklive.sh, iso-repo.sh, the live disc tooling
```

Beside them, not in a repository yet, the files that say what ships:

```
pkglist.txt         top-level packages on the disc
machines.txt        one package per machine (w520-modifications,
                    macpro2013-modifications); the installer picks by DMI
multilib.txt        sources built as 32-bit packages for Steam
iso-drop.txt        packages moved from the live system to the disc's
                    repository when the disc is over size
live-include/       files copied over the live system
keys/module-signing.pem    kernel module signing key
```

The host is an x86_64 Void system. Packages are built natively for the
xbps architecture `x86_64_sandy` (`-march=sandybridge`); nothing comes from
Void's binary repository. `etc/conf` names the repository `sandy`, so
binaries land in `hostdir/binpkgs/sandy/` (`nonfree/`, `multilib/` below it).

## Building the packages

Every command runs in `wignix-packages` and passes `-A x86_64_sandy`.
One `xbps-src pkg` per build chroot at a time.

### The build chroot, first time

There are no `x86_64_sandy` binaries to start from, so the chroot is built
from source with the host's compiler, then its packages are rebuilt inside
it so nothing from the host leaks into what ships:

```
./xbps-src -A x86_64_sandy bootstrap
for p in kernel-libc-headers glibc binutils gmp mpfr libmpc gcc; do
    ./xbps-src -A x86_64_sandy -f pkg $p
done
./xbps-src -A x86_64_sandy zap
./xbps-src -A x86_64_sandy binary-bootstrap
cat masterdir-x86_64_sandy/.xbps_chroot_init    # x86_64_sandy
```

With a repository already in `hostdir/binpkgs/sandy`, only the last three
lines are needed. A chroot builds for the architecture written in its
`.xbps_chroot_init`, whatever `-A` says; check it before using one.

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

Kernel and its modules first, then the machines, then the list:

```
L=x86_64_sandy
clean() { grep -vE '^\s*(#|$)' "$1"; }
for p in linux-sandy broadcom-wl tp_smapi-modules \
    smi2021-modules apfs-modules sandy-sysctl \
    wignix-installer grub grub-x86_64-efi grub-i386-efi \
    $(clean ../machines.txt) \
    $(clean ../pkglist.txt | grep -v -- '-32bit$'); do
    ./xbps-src -A $L pkg $p || echo $p >> ../failed.txt
done
```

A rerun only builds what is missing. `librewolf` and `helium` take hours
each; build them last and never two browsers at once.

The 32-bit packages for Steam are built in an i686 chroot and land in
`hostdir/binpkgs/sandy/multilib`:

```
./xbps-src -A i686 binary-bootstrap    # once; from Void's i686 repository
for p in $(clean ../multilib.txt); do
    ./xbps-src -A i686 pkg $p
done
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
sed -i 's/^version=.*/version=<new>/; s/^revision=.*/revision=1/' \
    srcpkgs/linux-sandy/template
./xbps-src -A x86_64_sandy fetch linux-sandy     # reports the new sha256
./xbps-src -A x86_64_sandy pkg linux-sandy
```

It stops at "patching" when a patch no longer fits, and at configure when
an allow-list option is dropped. After every kernel build, raise
`revision=` of `broadcom-wl`, `tp_smapi-modules`, `smi2021-modules` and
`apfs-modules` and build them again.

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
  first: the `for` loop, `zap` and `binary-bootstrap` of "The build
  chroot" above, then every package again with `-f`.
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
      ./xbps-src -A x86_64_sandy pkg $p || echo $p >> ../failed.txt
  done
  ```

  then the package-set loop above, which picks up anything new.
- A library whose soname changed needs its dependents rebuilt
  (`revision` plus one each). They show up as "unresolvable shlib" when a
  dependent is installed; list them with
  `XBPS_ARCH=x86_64_sandy xbps-query -i --repository=hostdir/binpkgs/sandy -R -X <libpkg>`.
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
package, so it installs without a network. It is built without root, in a
user namespace, from the local repository:

```
W=$PWD/..; R=$PWD/hostdir/binpkgs/sandy
clean() { grep -vE '^\s*(#|$)' "$1"; }
export ISO_ARCH=x86_64_sandy
export ISO_LIMIT=4700000000
export ISO_REPOS="$R $R/nonfree"
export ISO_ROOTFS_PKGS="$(clean $W/machines.txt | tr '\n' ' ')"
export ISO_EXTRA_PKGS="$(clean $W/iso-drop.txt | tr '\n' ' ')"
export ISO_REPO_SCRIPT=./iso-repo.sh
export SQUASHFS_ARGS="-Xbcj x86 -Xdict-size 100%"
PKGS=$(clean $W/pkglist.txt |
    grep -vxFf <(clean $W/iso-drop.txt; echo :) | tr '\n' ' ')
cd $W/wignix-mklive
unshare --map-auto --map-root-user --mount --pid --fork \
    --kill-child ./mklive.sh -a x86_64_sandy \
    -r $R -r $R/nonfree -r $R/multilib -r $R/multilib/nonfree \
    -v linux-sandy -T "WigNix sandy" -s xz -i zstd \
    -I $W/live-include -o $W/wignix-sandy-$(date -u +%Y%m%d).iso \
    -C "radeon.si_support=0 amdgpu.si_support=1 amdgpu.gpu_recovery=1 intel_iommu=off reboot=pci" \
    -p "wignix-installer dialog cryptsetup lvm2 mdadm grub-i386-efi grub-x86_64-efi $PKGS" \
    -S "dbus dhcpcd wpa_supplicant acpid chronyd zramen iptables ip6tables elogind cronie"
```

- The disc must stay under `ISO_LIMIT` (a DVD). When it is over, name the
  largest optional packages in `iso-drop.txt`: they leave the live system
  and stay installable from the disc's repository.
- The kernel command line (`-C`) is what the Mac Pro 6,1 needs to boot
  the live system; it is harmless on the W520.
- The initramfs must be zstd (`-i zstd`): it is the only compression
  `linux-sandy` unpacks.

Write it to a DVD or a USB stick:

```
dd if=wignix-sandy-<date>.iso of=/dev/sdX bs=4M conv=fsync
```

The disc installs to the internal drive with `sudo wignix-installer` from
the live session.

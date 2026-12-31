# Building WigNix i586

How to build the package tree of this branch, bring in changes from
upstream Void, and turn the result into a disk image for the ThinkPad 770.

Upstream base: void-packages `9ed29fb3b3b9e85d51f676fb06ac895be0f08e7f`.
The update procedure below reads and rewrites this line.

## Layout

Two checkouts side by side, both on branch `i586`:

```
wignix-packages/    this tree: templates, xbps-src
wignix-mklive/      pkglist.txt, build-closure.sh, mkimg.sh, test-img.sh,
                    publish-repo.sh
```

The host is any x86_64 machine (on an Apple Silicon Mac, a VM set up by the
x86_64 tree's `wignix-mklive/mac/setup-vm.sh`; see `BUILD-ON-MAC.md` there).
Everything is cross-built for the xbps architecture `i586`
(`-march=pentium-mmx`: no CMOV, no SSE, no PAE). No binary comes from Void:
the build chroot is an `x86_64` one made from WigNix's own packages
(`wignix-mklive/host-bootstrap.sh`: from the x86_64 tree beside this one if
there is one, otherwise built from source here, once), `etc/xbps.d` lists no remote
repository, and a dependency missing locally is built from this tree's
sources. Every command passes `-A x86_64` for that chroot.

Host tools: `git`, `xbps`, `e2fsprogs`, `util-linux`, `bsdtar`; for the
test, `qemu-system-i386`.

## Building the packages

Once per checkout, the x86_64 build chroot (with no x86_64 tree beside this
one, it builds base-chroot from source first: a few hours):

```
../wignix-mklive/host-bootstrap.sh
```

Then the whole set:

```
cd ../wignix-mklive
./build-closure.sh
```

It builds glibc first and alone (a full build started on an empty repository
overwrites the cross sysroot's libc halfway), recreates the chroot, then
builds every entry of `pkglist.txt` and of `pkglist-build.txt` with its
dependencies. `pkglist-build.txt` (written by `wignix-mklive/build-deps.sh`)
is everything an i586 machine needs to rebuild all of this from the published
repository, which publishes it too: the repository is self-sustaining. A
rerun only builds what is missing. Results:

```
logs/closure-summary.txt       PASS/FAIL per entry, totals on the last line
logs/pkgs/<entry>.log          the build log of that entry
../wignix-packages/hostdir/binpkgs/i586/     the repository
```

One package by hand:

```
./xbps-src -A x86_64 -a i586 pkg <pkg>
```

Rules:

- After editing a template whose package is already built, raise
  `revision=`. `etc/conf` sets `XBPS_PRESERVE_PKGS=yes`, so an existing
  binary at the same version is never rebuilt.
- After fixing a package that failed as a dependency, run
  `./xbps-src -A x86_64 -a i586 clean <pkg>`; otherwise the stale build directory
  resumes past the step you fixed.
- A template in a fork-changed state carries upstream's `revision` plus one.
- Do not list gcc runtime libraries (`libquadmath-devel`, `libgcc-devel`,
  ...) in `makedepends` for i586. The cross toolchain already provides
  them; installing the real package removes the toolchain's placeholder
  and every later dependency fails with "unresolvable shlib `libc.so.6'".
- xbps-src tells CMake `CMAKE_SYSTEM_PROCESSOR=generic` for i586. A package
  that selects x86 sources by processor name needs a fix in its template
  (see `srcpkgs/mariadb/template`).
- `dwm`, `st`, `dmenu` and `slstatus` build from the `wignix-<name>`
  repositories at a pinned commit. While those are private, put the
  tarball where xbps-src looks for it:

  ```
  c=<commit>; n=dwm; v=<version>
  mkdir -p hostdir/sources/$n-$v
  git -C ../wignix-$n archive --format=tar \
      --prefix=wignix-$n-$c/ $c | gzip -n -6 \
      > hostdir/sources/$n-$v/$c.tar.gz
  ```

  This reproduces GitHub's archive byte for byte, so the checksum in the
  template stays valid once the repository is public.

### Checking the instruction set

Nothing in the boot path may contain CMOV or SSE:

```
bsdtar -xf hostdir/binpkgs/i586/glibc-[0-9]*.i586.xbps -C /tmp/x
objdump -d /tmp/x/usr/lib/libc.so.6 |
    grep -cE '\s(cmov[a-z]+|movaps|movups|xorps|movdqa)\s'
```

Expected: 0. Two known exceptions that never run on a Pentium MMX:
`libgcc_s` (the `_Float16` helpers) and `libstdc++` (one `cmovb` behind an
RDRAND check).

### Kernel

`srcpkgs/linux-i586` is Linux 6.18 LTS with a frozen full configuration,
`files/i586.config`. To move to a newer 6.18.y:

1. Set `version=` and `revision=1` in the template, and the second
   `checksum` to the sha256 of `patch-<version>.xz` from kernel.org.
2. `./xbps-src -A x86_64 -a i586 pkg linux-i586`. The template runs `olddefconfig`
   and stops if a required option is lost (M586MMX, PCMCIA, PNPBIOS, APM,
   vesafb, ...) or a forbidden one appears (CMOV, PAE, Bluetooth, IPv6).
3. Store the configuration the build produced:

   ```
   bsdtar -xOf hostdir/binpkgs/i586/linux-i586-<ver>_1.i586.xbps \
       ./boot/config-<ver>_1 |
       sed 's/^CONFIG_LOCALVERSION=.*/CONFIG_LOCALVERSION=""/' \
       > srcpkgs/linux-i586/files/i586.config
   ```

   and copy the same file to `arch/x86/configs/wignix_i586_defconfig` in
   `wignix-kernel` (branch `i586`).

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

Limit the diff to what this tree holds (it keeps only the packages the
image needs), then apply:

```
{ git ls-tree --name-only $NEW | grep -vx 'srcpkgs\|\.github'
  ls srcpkgs | sed 's|^|srcpkgs/|'; } > /tmp/paths
git diff --full-index --no-renames $OLD $NEW \
    -- $(cat /tmp/paths) > /tmp/upstream.diff
git apply --3way /tmp/upstream.diff
git diff --name-only --diff-filter=U  # conflicts
```

Conflicts appear only in files this branch changed. For each: take
upstream's `version`, `checksum` and patches, put the fork's change back,
set `revision` to upstream's plus one, `git add` the file. If upstream now
contains the fork's fix, take upstream's file unchanged:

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

Then record the new base (the `Upstream base:` line at the top of this
file) and rebuild:

```
cd ../wignix-mklive && ./build-closure.sh
```

- If gcc, glibc, binutils or kernel-libc-headers moved, start clean:
  remove `hostdir/binpkgs/i586`, run `../wignix-mklive/host-bootstrap.sh
  --fresh`, then `build-closure.sh`.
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

- A distfile whose checksum no longer matches (Codeberg and GitHub
  regenerate archives): take the file from
  `https://sources.voidlinux.org/<pkg>-<version>/` into
  `hostdir/sources/<pkg>-<version>/`.
- "1 out of 1 hunk ignored" while patching means the source already has
  the change: delete the fork's patch.

## Creating the disk image

In `wignix-mklive`, after the packages are built:

```
./mkimg.sh
./test-img.sh out/wignix-i586-<date>.img
```

`mkimg.sh` needs no root. It installs `pkglist.txt` from the local
repository into a tree, configures it (user `wig`, services, console
autologin into dwm), generates the initramfs, builds an MBR image with a
128 MiB ext2 `/boot` and an ext4 `/`, and writes GRUB into it. The image is
2,400 MiB; the smallest supported drive is 4 GB. `IMG_MIB=<n> ./mkimg.sh`
builds another size.

`test-img.sh` boots a copy twice in QEMU as a Pentium with 128 MB of RAM on
a 4 GB disk and checks: `/` grown to the disk on the first boot and not
again on the second, the services, the login on the first console, no
illegal instruction, room in `/boot` for a second kernel. X, sound, APM
resume and the PC Card slots can only be checked on the machine.

Write it to the drive:

```
dd if=out/wignix-i586-<date>.img of=/dev/sdX bs=4M conv=fsync
```

On the first boot `wignix-growroot` grows the partition and the filesystem
to the whole drive.

## Publishing the repository

Installed machines update from `ssh://repo@wignix.net/i586`. In
`wignix-mklive`, with both trees committed:

```
./publish-repo.sh
```

It stages the closure of `pkglist.txt` with the corresponding source
under `repo-publish/i586/`, signs that copy with
`keys/wignix-i586-privkey.pem` (created on the first run; keep it, it is
in no repository), writes the public half to `keys/`, and rsyncs the copy
to `publish@wignix.net:i586/`. The SSH key of whoever runs it has to be
the one given to the server's `setup.sh`.

`mkimg.sh` puts the key from `keys/` into the image, so build the image
after the first publish. A machine gets access by running `wignix-enroll`
once as its user: it enrols that user's SSH key with the server. The
server side is in `wignix-website`, `server/README.md`.

Files installed by fedora-compat's fedora-rpm-macros subpackage (mkcompat copies
them into the fedora-compat repo as sources):

- `lua/fedora/common.lua` → `%{_rpmluadir}/fedora/common.lua`: Fedora's
  `fedora.common` rpm lua module, unchanged from redhat-rpm-config
  (src.fedoraproject.org/rpms/redhat-rpm-config, rawhide 583fbdf, 2026-11-24;
  GPL-1.0-or-later AND GPL-2.0-or-later AND GPL-3.0-or-later WITH
  Autoconf-exception-generic). forge-srpm-macros needs it.

Files installed by the `fedora-mingw-macros` subpackage (`files/fedora-mingw-macros/`),
from Fedora's mingw-filesystem (src.fedoraproject.org/rpms/mingw-filesystem, rawhide
a812a9b, 2026-07-29, version 152; GPL-2.0-or-later):

- `macros.fedora-mingw`, `macros.fedora-mingw32`, `macros.fedora-mingw64`: Fedora's
  `macros.mingw`, `macros.mingw32`, `macros.mingw64`, unchanged, renamed so they do not
  clash with openSUSE's `macros.mingw32`/`macros.mingw64` (whose macros are `%_mingw*`)
- `/usr/share/mingw/toolchain-mingw{32,64}.{cmake,meson}`, `mingw-find-lang.sh`: unchanged
- ours: `macros.fedora-mingw-opensuse` (no MinGW debuginfo packages: openSUSE lacks
  Fedora's mingw-binutils-generic) and `fedora-mingw-install-post.sh` (strips the
  Windows binaries with their target's strip instead)

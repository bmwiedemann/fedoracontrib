Files installed by fedora-compat's fedora-rpm-macros subpackage (mkcompat copies
them into the fedora-compat repo as sources):

- `lua/fedora/common.lua` → `%{_rpmluadir}/fedora/common.lua`: Fedora's
  `fedora.common` rpm lua module, unchanged from redhat-rpm-config
  (src.fedoraproject.org/rpms/redhat-rpm-config, rawhide 583fbdf, 2026-11-24;
  GPL-1.0-or-later AND GPL-2.0-or-later AND GPL-3.0-or-later WITH
  Autoconf-exception-generic). forge-srpm-macros needs it.

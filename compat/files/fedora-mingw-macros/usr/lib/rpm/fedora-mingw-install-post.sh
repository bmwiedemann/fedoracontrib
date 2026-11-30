#!/bin/sh
# fedoracontrib: strip Windows binaries with the strip of their target (Fedora's
# %mingw_package_header does this through mingw-strip, which openSUSE lacks)
[ -n "$RPM_BUILD_ROOT" ] && [ "$RPM_BUILD_ROOT" != / ] || exit 0
cd "$RPM_BUILD_ROOT" || exit 1
find . -type f \( -iname '*.exe' -o -iname '*.dll' -o -iname '*.pyd' \) | while read -r f; do
    case $f in
    ./usr/i686-w64-mingw32/*) t=i686-w64-mingw32 ;;
    ./usr/x86_64-w64-mingw32/*) t=x86_64-w64-mingw32 ;;
    *) continue ;;
    esac
    command -v $t-strip >/dev/null || continue
    $t-strip --strip-unneeded "$f" || echo "WARNING: could not strip $f"
done
exit 0

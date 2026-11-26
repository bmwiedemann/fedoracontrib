# SPDX-License-Identifier: GPL-2.0-or-later
# shared defaults and helpers, sourced by every bash script here
top=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
: ${fedora:=https://src.fedoraproject.org/rpms}
: ${fedorabranch:=rawhide}
: ${gitea:=https://src.opensuse.org}
: ${giteassh:=gitea@src.opensuse.org}
: ${org:=contrib-fedora}
: ${branch:=factory}
: ${cache:=$top/cache}
: ${commit:=0} # commit=1 lets scripts write to $gitea
mkdir -p "$cache"

die() { echo "${0##*/}: $*" >&2; exit 1; }
log() { echo "$(date +%T) $*" >&2; }

# gitea_api METHOD PATH [JSON]: call the gitea API with the token from tea's config
gitea_token() { [ -n "$GITEA_TOKEN" ] || GITEA_TOKEN=$(awk '$1=="token:"{print $2; exit}' ~/.config/tea/config.yml); echo "$GITEA_TOKEN"; }
gitea_api() {
    curl -sSf -X "$1" -H "Authorization: token $(gitea_token)" -H 'Content-Type: application/json' \
        "$gitea/api/v1/$2" ${3:+-d "$3"}
}

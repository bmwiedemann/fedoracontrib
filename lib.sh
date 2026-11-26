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

# sibling projects whose code and data we reuse
: ${debiancontrib:=$HOME/git/debiancontrib} # lib/tsv.pm, lib/deb.pm; its indexsuse output in $suse
: ${susepkginfo:=$HOME/git/susepkginfo}     # getprimary
: ${suse:=$debiancontrib/cache}             # suse-{sources,binaries,provides}.tsv from debiancontrib's fetchindex+indexsuse
: ${fedoramirror:=https://ftp.gwdg.de/pub/linux/fedora/linux/development/rawhide/Everything}
export PERL5LIB=$debiancontrib/lib${PERL5LIB:+:$PERL5LIB}
export cache suse

# orgrepos: package repos in $org (skips .profile etc.)
orgrepos() {
    local page=1 names
    while names=$(gitea_api GET "orgs/$org/repos?limit=50&page=$page" | python3 -c 'import json,sys; [print(r["name"]) for r in json.load(sys.stdin)]') && [ -n "$names" ]; do
        echo "$names"; page=$((page+1))
    done | grep -v '^\.' | sort
    [ ${PIPESTATUS[0]} = 0 ] || die "listing $org repos failed"
}

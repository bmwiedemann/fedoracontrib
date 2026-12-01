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
: ${localrepos:=fedora-compat} # repos in $org that are ours, not mirrored from Fedora
mkdir -p "$cache"

die() { echo "${0##*/}: $*" >&2; exit 1; }
log() { echo "$(date +%T) $*" >&2; }

# these run from cron: never wait for a password (a mistyped or private repo makes git ask for
# one) or on a connection that went dead
export GIT_TERMINAL_PROMPT=${GIT_TERMINAL_PROMPT:-0}
export GIT_HTTP_LOW_SPEED_LIMIT=${GIT_HTTP_LOW_SPEED_LIMIT:-1000} GIT_HTTP_LOW_SPEED_TIME=${GIT_HTTP_LOW_SPEED_TIME:-60}

# token from $GITEA_TOKEN or tea's config; handed to curl on stdin, so it never shows up in ps
# (tea can hold several logins: take the one whose url is $gitea)
: ${GITEA_TOKEN:=$(awk -v u="$gitea" '/^- /{t=""; m=0} {sub(/^- /, "  ")} $1=="token:"{t=$2} $1=="url:" && $2==u {m=1} m && t {print t; exit}' ~/.config/tea/config.yml 2>/dev/null)}
# gitea_api METHOD PATH [JSON] [CURLARGS...]: call the gitea API
# reads are retried on timeouts and 5xx answers; writes are not, as the first try may have gone through
gitea_api() {
    [ -n "$GITEA_TOKEN" ] || die "no gitea token: set GITEA_TOKEN or configure tea"
    local m=$1 p=$2 d=$3 retry=(); shift 3 2>/dev/null || shift $#
    [ "$m" != GET ] || retry=(--retry 3)
    printf 'header = "Authorization: token %s"\n' "$GITEA_TOKEN" |
        curl -sS -K - --connect-timeout 30 --max-time 300 "${retry[@]}" -X "$m" -H 'Content-Type: application/json' \
            "$gitea/api/v1/$p" ${d:+-d "$d"} "$@"
}
# gitea_repo_exists PKG: 0 exists, 1 does not (404), dies on any other answer (auth, network)
gitea_repo_exists() {
    local code; code=$(gitea_api GET "repos/$org/$1" '' -o /dev/null -w '%{http_code}') || die "$1: gitea API unreachable"
    case $code in 200) return 0;; 404) return 1;; *) die "$1: gitea API answered HTTP $code";; esac
}
# gitea_create_repo NAME DESCRIPTION: create $org/NAME with $branch as its default branch
gitea_create_repo() {
    local json
    json=$(python3 -c 'import json,sys; print(json.dumps(dict(zip(("name", "default_branch", "description"), sys.argv[1:]))))' "$1" "$branch" "$2") || return 1
    gitea_api POST "orgs/$org/repos" "$json" -f -o /dev/null
}
# gitea_default_branch NAME: make $branch the default branch of $org/NAME and check that it is
# (after the first push: gitea may have picked the first pushed branch, whatever the POST said)
gitea_default_branch() {
    local db
    gitea_api PATCH "repos/$org/$1" "{\"default_branch\":\"$branch\"}" -f -o /dev/null || { log "$1: could not set default branch $branch"; return 1; }
    db=$(gitea_api GET "repos/$org/$1" '' -f | python3 -c 'import json,sys; print(json.load(sys.stdin)["default_branch"])' 2>/dev/null)
    [ "$db" = "$branch" ] || { log "$1: default branch of $org/$1 is '$db', not $branch"; return 1; }
}
# git_push DIR ARGS...: git push from DIR without gitea's hook chatter; returns git's exit code
git_push() {
    local d=$1; shift
    git -C "$d" push -q "$@" 2>&1 | grep -Ev "^remote: (Hook |Running hook|Create a new pull request| +https:.*/pulls/new/| *$)" >&2
    return "${PIPESTATUS[0]}"
}

# sibling projects whose code and data we reuse
: ${debiancontrib:=$HOME/git/debiancontrib} # lib/tsv.pm, lib/deb.pm; its indexsuse output in $suse
: ${susepkginfo:=$HOME/git/susepkginfo}     # getprimary
: ${suse:=$debiancontrib/cache}             # suse-{sources,binaries,provides}.tsv from debiancontrib's fetchindex+indexsuse
: ${fedoramirror:=https://ftp.gwdg.de/pub/linux/fedora/linux/development/rawhide/Everything}
export PERL5LIB=$debiancontrib/lib${PERL5LIB:+:$PERL5LIB}
export cache suse

# orgrepos: package repos in $org (skips .profile etc.)
# fails (instead of returning a partial list) when any page cannot be read
orgrepos() {
    local page=1 names all=
    while true; do
        names=$(set -o pipefail; gitea_api GET "orgs/$org/repos?limit=50&page=$page" '' -f |
            python3 -c 'import json,sys; [print(r["name"]) for r in json.load(sys.stdin)]' 2>/dev/null) || { log "listing $org repos failed (page $page)"; return 1; }
        [ -n "$names" ] || break
        all+="$names"$'\n'; page=$((page+1))
    done
    printf '%s' "$all" | grep -v '^\.' | sort
}

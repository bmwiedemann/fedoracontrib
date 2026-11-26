# fedoracontrib

Mirror Fedora dist-git packages (https://src.fedoraproject.org/rpms/PKG) into
https://src.opensuse.org/contrib-fedora, as a `factory` branch built by
OBS in `git:contrib-fedora:-profile:factory` (the org's `.profile` picks up
every repo automatically).

    ./fetchindex               # Fedora rawhide repodata + list of our repos into cache/
    ./indexfedora              # parse it into cache/fedora-*.tsv
    ./match                    # which Fedora sources openSUSE (or we) already have: cache/match.tsv
    ready=1 limit=30 ./candidates # best next packages
    ./addpkg sl                # dry run
    commit=1 ./addpkg sl cowsay
    commit=1 ./updateall       # sync all repos in the org
    commit=1 ./update          # regular maintenance (cron): all of the above + updateall

The gitea token is read from `~/.config/tea/config.yml` (or `$GITEA_TOKEN`);
pushing uses ssh.

## Branches

- `rawhide`: Fedora's rawhide, unchanged.
- `factory`: what OBS builds. Starts as a copy of `rawhide`. Our own fixes are
  committed here; `addpkg` then merges new Fedora commits into it (no
  force-pushes). On a conflict only `rawhide` is updated and the package is
  reported; resolve it by merging `rawhide` into `factory` by hand.
  `git log rawhide..factory` shows our changes.

## Tracking what exists

The openSUSE side is shared with ../debiancontrib: run its `fetchindex` and
`indexsuse` to refresh `cache/suse-*.tsv` there. Fedora repodata is fetched
with ../susepkginfo's `getprimary`; `lib/tsv.pm` and `norm_url` come from
debiancontrib.

`match` assigns each Fedora source one status:

- `ours`: already in contrib-fedora (warns if openSUSE has it too)
- `have-manual`: listed in `exceptions/have` (`-` there means "distinct")
- `have-name`, `have-norm`: same or renamed source name (python3-, mingw-, php- ...;
  a version suffix only with the same homepage)
- `have-binary`: Fedora's binary package names exist in openSUSE
- `have-provides`: their pkgconfig(), perl(), python3dist(), soname, /usr/bin ... provides do
- `have-url`: same homepage, when neither side shares it with other packages
- `missing`

Weaker matches go to `out/match-audit.tsv` for review. `addpkg` refuses to
create a repo for a `have-*` package unless `dup=1`.

## Candidates

`candidates` ranks the `missing` Fedora sources by how many other Fedora
sources need them (BuildRequires or Requires), as Fedora has no popcon. It
lists BuildRequires that openSUSE (or our own packages) does not provide, and
explicit runtime Requires on packages openSUSE lacks; auto-generated ones
(sonames, perl(), python3.Xdist() ...) are ignored since an openSUSE build
regenerates them. `ready=1` keeps only those with nothing unresolved.

- `exceptions/ecosystems`: name patterns skipped unless `ecosystems=rust,go,...`
- `exceptions/blocklist`: Fedora infrastructure and packaging plumbing
- `exceptions/brmap`: Fedora dependency -> openSUSE name (or `-`)
- `out/unresolved.tsv`: most wanted unresolved dependencies, to extend brmap

The biggest blocker is `pyproject-rpm-macros` (1110 candidates): openSUSE's
python-rpm-macros lacks Fedora's %pyproject_buildrequires/%pyproject_save_files.

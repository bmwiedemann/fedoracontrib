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
    commit=1 ./pushcompat      # regenerate + push fedora-compat from exceptions/brmap
    commit=1 ./updateall       # sync all repos in the org
    commit=1 ./update          # regular maintenance (cron): the indexes, match, candidates, updateall
    ./check                    # offline self-test, before committing a change here

The gitea token is read from `~/.config/tea/config.yml` (or `$GITEA_TOKEN`);
pushing uses ssh.

## Branches

- `rawhide`: Fedora's rawhide, unchanged.
- `factory`: what OBS builds. Starts as a copy of `rawhide`. Our own fixes are
  committed here; `addpkg` then merges new Fedora commits into it (no
  force-pushes; a push fails rather than overwrite a `factory` commit made
  meanwhile). On a conflict (or when the histories are unrelated) only
  `rawhide` is updated and the package is reported; resolve it by merging
  `rawhide` into `factory` by hand.
  `git log rawhide..factory` shows our changes.
- Retired Fedora packages (`dead.package`) are reported and left untouched.
- `force=1` accepts a rewritten Fedora `rawhide` history; `factory` is never forced.

## Tracking what exists

The openSUSE side is shared with ../debiancontrib: run its `fetchindex` and
`indexsuse` to refresh `cache/suse-*.tsv` there; `lib/tsv.pm` and `norm_url`
come from debiancontrib too. `fetchindex` downloads Fedora's `primary.xml.zst`
and checks it against the checksum in `repomd.xml`.

`match` assigns each Fedora source one status:

- `ours`: already in contrib-fedora (warns if openSUSE has it too)
- `have-manual`: listed in `exceptions/have` (`-` there means "distinct")
- `have-name`, `have-norm`: same or renamed source name (python3-, mingw-, php- ...;
  a version suffix only with the same homepage)
- `have-devel`: such a name match, but only in a devel project, not in
  Tumbleweed/Slowroll (counts as "have", as in debiancontrib; `devel=1 ./candidates`
  proposes them anyway)
- `have-binary`: Fedora's binary package names exist in openSUSE
- `have-provides`: their pkgconfig(), perl(), python3dist(), soname, /usr/bin ... provides do
- `have-url`: same homepage, when neither side shares it with other packages
- `missing`

Weaker matches go to `out/match-audit.tsv` for review. `addpkg` refuses to
create a repo for a `have-*` package unless `dup=1`. Fedora sources with a `+`
in the name (`gtk+`, `libsigc++20` ...) cannot be mirrored: gitea has no such
repo names.

## Candidates

`candidates` ranks the `missing` Fedora sources by how many other Fedora
sources need them (BuildRequires or Requires), as Fedora has no popcon:
first by those openSUSE lacks too (what it unblocks here), then by all. It
lists BuildRequires that openSUSE (or our own packages) does not provide, and
explicit runtime Requires on packages openSUSE lacks; auto-generated ones
(sonames, perl(), python3.Xdist() ...) are ignored since an openSUSE build
regenerates them. `ready=1` keeps only those with nothing unresolved.

- `exceptions/ecosystems`: name patterns skipped unless `ecosystems=rust,go,...`
- `exceptions/blocklist`: Fedora infrastructure and packaging plumbing
- `exceptions/brmap`: Fedora dependency -> openSUSE name, or `-` for "not needed"
  (such packages are never candidates themselves)

## fedora-compat

Fedora specs build-require names openSUSE does not have (`perl-interpreter`,
`perl-generators`, `ninja-build` ...). `mkcompat` turns `exceptions/brmap` into
`fedora-compat.spec`: one fileless subpackage per name that provides it and
requires the openSUSE package (nothing for `-`), so a build only pulls in what
it uses. `pushcompat` keeps it in the `contrib-fedora/fedora-compat` repo
(`factory` branch), which OBS builds like the other packages; `updateall`
skips it (`localrepos` in lib.sh). After adding to brmap, run
`commit=1 ./pushcompat`. `candidates` already counts brmap names as available.

`exceptions/macros` holds rpm macros Fedora defines and openSUSE lacks
(`%_pkgdocdir` ...); they go into the `fedora-rpm-macros` subpackage. Fedora
specs do not require it, so the project config has to install it in every
build (`Support: fedora-rpm-macros`).

`compat/lua/` holds rpm lua modules for `%{_rpmluadir}` (Fedora's `fedora.common`,
needed by forge-srpm-macros), also shipped in `fedora-rpm-macros`; see compat/README.md.
Fedora's `forge-srpm-macros` (`%forgemeta` ...) is mirrored as a normal package and
installed in every build by the project config, like in Fedora's buildroot; its
`factory` branch carries our `#!BuildIgnore: forge-srpm-macros` commit.

`compat/files/PKG/PATH` become extra fedora-compat subpackages: PKG installs each file
at /PATH, with summary and description from `compat/files/PKG.txt`. `fedora-mingw-macros`
has Fedora's MinGW macros (`%mingw_cmake`, `%mingw64_bindir` ...) and toolchain files,
which work alongside openSUSE's (`%_mingw64_*`); the project config pulls it in for
builds needing mingw32-/mingw64-filesystem.

MinGW: Fedora's mingw-* packages build with openSUSE's MinGW cross toolchain (in
Factory) against the MinGW libraries of windows:mingw:win32/win64, which `manifest`
adds to the openSUSE_Factory repository; `prjconf` substitutes Fedora's names
(mingw64-gcc → mingw64-cross-gcc, mingw64-libpng → mingw64-libpng-devel ...).
Only what openSUSE lacks is mirrored (mingw-qt6-*, mingw-postgresql).

The project config lives in `prjconf` here and the repositories to build for in
`manifest`; `commit=1 ./pushprjconf` puts them into `contrib-fedora/.profile` as
`_config` and `_manifest`. Macros that OBS needs while parsing a spec
(`Release:`, BuildRequires: `%python3_pkgversion`, `%autorelease`) must be there,
since OBS expands them before anything is installed.

- `out/unresolved.tsv`: most wanted unresolved dependencies, to extend brmap

## Checks

`./check` needs no network: the scripts compile, `exceptions/` parse, the generated
`fedora-compat.spec` parses and installs `exceptions/macros` as a macros file rpm can
load, `prjconf` and `manifest` are well-formed. `pushcompat` and `pushprjconf` run
their part of it and push nothing when it fails. `update` warns when `%fedora` in
`prjconf` is no longer rawhide's number, and holds a lock, so cron runs cannot overlap.

The biggest blocker is `pyproject-rpm-macros` (about 1100 candidates): openSUSE's
python-rpm-macros lacks Fedora's %pyproject_buildrequires/%pyproject_save_files.

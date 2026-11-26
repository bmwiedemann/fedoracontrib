# fedoracontrib

Mirror Fedora dist-git packages (https://src.fedoraproject.org/rpms/PKG) into
https://src.opensuse.org/contrib-fedora, as a `factory` branch built by
OBS in `git:contrib-fedora:-profile:factory` (the org's `.profile` picks up
every repo automatically).

    ./addpkg sl                # dry run
    commit=1 ./addpkg sl cowsay
    commit=1 ./updateall       # sync all repos in the org, e.g. from cron

The gitea token is read from `~/.config/tea/config.yml` (or `$GITEA_TOKEN`);
pushing uses ssh.

## Branches

- `rawhide`: Fedora's rawhide, unchanged.
- `factory`: what OBS builds. Starts as a copy of `rawhide`. Our own fixes are
  committed here; `addpkg` then merges new Fedora commits into it (no
  force-pushes). On a conflict only `rawhide` is updated and the package is
  reported; resolve it by merging `rawhide` into `factory` by hand.
  `git log rawhide..factory` shows our changes.

# usbeehive for openSUSE Leap 16.1

RPM package of [usbeehive](https://github.com/abrauchli/usbeehive), built on
[build.opensuse.org](https://build.opensuse.org/package/show/home:eminguez:usbeehive/usbeehive).
Based on the Tumbleweed package in `home:mia`.

## Install

```sh
sudo zypper ar -f https://download.opensuse.org/repositories/home:/eminguez:/usbeehive/16.1/ usbeehive
sudo zypper in usbeehive
systemctl --user enable --now usbeehived   # optional, D-Bus daemon for desktop widgets
```

Do not run `usbeehived --install-service`. The package already has the unit.

## Update to a new release

Needs podman and a configured `~/.config/osc/oscrc`.

1. Set `Version:` in `usbeehive.spec` and add an entry to `usbeehive.changes`.
2. `./sources.sh` downloads the release and vendors its crates into `build/src`.
3. `./test-build.sh` builds, runs the upstream tests, installs and starts it.
4. `./obs/upload.sh` uploads to OBS.

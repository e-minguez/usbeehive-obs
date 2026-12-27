# Build and OBS tools, so the host needs only podman
FROM registry.opensuse.org/opensuse/leap:16.1
RUN zypper -n ref && zypper -n in --no-recommends osc git-core ca-certificates-mozilla \
  rpm-build rpmlint cargo-packaging systemd-devel systemd-rpm-macros gcc zstd tar gzip \
  dbus-1-daemon glib2-tools obs-service-cargo

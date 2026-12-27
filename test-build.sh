#!/usr/bin/env bash
# Build the RPM and run the upstream tests in two parallel containers without
# network, then lint, install and start the package. Run ./sources.sh first.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
image=localhost/usbeehive-obs-tools
mkdir -p build/rpms
rm -f build/rpms/*.rpm
jobs=$((($(nproc) + 1) / 2))
run=(podman run --rm --network none --security-opt label=disable
  -v "$PWD/build/src:/src:ro" -v "$PWD/usbeehive.spec:/spec/usbeehive.spec:ro"
  -v "$PWD/build/rpms:/out")
# Not root, like on OBS
user=(--userns keep-id -e HOME=/tmp -e "RPM_BUILD_NCPUS=$jobs")
defs="--define '_topdir /tmp/rpm' --define '_sourcedir /src' --define '_smp_mflags -j$jobs'"

"${run[@]}" "${user[@]}" "$image" bash -ec "
  mkdir -p /tmp/rpm
  rpmbuild -bb --nocheck $defs --define '_rpmdir /out' \
    --define '_rpmfilename %%{NAME}.%%{ARCH}.rpm' /spec/usbeehive.spec" >build/build.log 2>&1 &
build_pid=$!
"${run[@]}" "${user[@]}" "$image" bash -ec "
  mkdir -p /tmp/rpm
  rpmbuild -bp $defs /spec/usbeehive.spec
  cd /tmp/rpm/BUILD/usbeehive-*/usbeehive-*/
  eval \"\$(rpm $defs --eval '%{cargo_test} --locked --features dbus,drm')\"" >build/check.log 2>&1 &
check_pid=$!

rc=0
wait "$build_pid" || { rc=1; echo "BUILD FAILED"; tail -40 build/build.log; }
wait "$check_pid" || { rc=1; echo "TESTS FAILED"; tail -40 build/check.log; }
[[ $rc == 0 ]] || exit 1
grep 'test result' build/check.log

"${run[@]}" "$image" bash -ec '
  rpmlint /out/usbeehive.x86_64.rpm | tail -20
  rpm -qlp --requires /out/usbeehive.x86_64.rpm
  rpm -i /out/usbeehive.x86_64.rpm
  rpm -V usbeehive
  cat /usr/lib/systemd/user/usbeehived.service
  usbeehive --version
  usbeehive | head -8
  dbus-run-session -- bash -ec "
    usbeehived & sleep 2
    gdbus call --session --dest org.usbeehive.Devices --object-path /org/usbeehive/Devices \
      --method org.usbeehive.Devices6.ListDevices | cut -c1-200
    kill %1"
  rpm -e usbeehive'
echo OK

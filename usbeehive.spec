#
# spec file for package usbeehive
#
# Based on the package by Mia Herkt in home:mia
#
# All modifications and additions to the file contributed by third parties
# remain the property of their copyright owners, unless otherwise agreed
# upon. The license for this file, and modifications and additions to the
# file, is the same license as for the pristine package itself (unless the
# license for the pristine package is not an Open Source License, in which
# case the license is the MIT License). An "Open Source License" is a
# license that conforms to the Open Source Definition (Version 1.9)
# published by the Open Source Initiative.

# Please submit bugfixes or comments via https://bugs.opensuse.org/
#


Name:           usbeehive
Version:        0.15.0
Release:        0
Summary:        Shows properties of USB devices and cables
License:        MIT
URL:            https://github.com/abrauchli/usbeehive
Source0:        %{url}/archive/refs/tags/v%{version}.tar.gz#/%{name}-%{version}.tar.gz
Source1:        vendor.tar.zst
BuildRequires:  c_compiler
BuildRequires:  cargo >= 1.89
BuildRequires:  cargo-packaging
BuildRequires:  systemd-rpm-macros
BuildRequires:  zstd
BuildRequires:  pkgconfig(libudev)
ExclusiveArch:  x86_64 aarch64

%description
A command-line tool that tells in plain language what each USB device, port
and cable of the machine can do: link speed, power, USB-C charging and cable
capabilities.

It includes usbeehived, a D-Bus daemon with a systemd user service that
desktop widgets such as the usbee GNOME Shell extension use.

%prep
%autosetup -a1

# The cargo BuildSystem is not used because Leap 16.1 does not have it
%build
%{cargo_build} --locked --features dbus,drm

%install
install -Dpm0755 -t %{buildroot}%{_bindir} target/release/usbeehive target/release/usbeehived
install -d %{buildroot}%{_userunitdir}
# Drop the comments about installing the unit by hand
sed -e '1,/^$/d' -e '/^# Adjust to wherever/,/^#     ->/d' \
    -e 's|^ExecStart=.*|ExecStart=%{_bindir}/usbeehived|' \
    systemd/usbeehived.service > %{buildroot}%{_userunitdir}/usbeehived.service
chmod 0644 %{buildroot}%{_userunitdir}/usbeehived.service

%check
%{cargo_test} --locked --features dbus,drm

%post
%systemd_user_post usbeehived.service

%preun
%systemd_user_preun usbeehived.service

%postun
%systemd_user_postun_with_restart usbeehived.service

%files
%license LICENSE THIRD_PARTY_NOTICES.md
%doc README.md CHANGELOG.md
%{_bindir}/usbeehive
%{_bindir}/usbeehived
%{_userunitdir}/usbeehived.service

%changelog

Name: myapp
Version: 1.0
Release: 1
Summary: Chris Gharfine's console greeting
License: MIT
Source0: %{name}-%{version}.tar.gz
BuildRequires: gcc
ExclusiveArch: x86_64
%global debug_package %{nil}

%description
A console application and user documentation for the AUB packaging lab.

%prep
%setup -q

%build
gcc %{optflags} -o helloworld helloworld.c

%install
install -Dm755 helloworld %{buildroot}/usr/local/bin/helloworld
install -Dm644 README.md %{buildroot}%{_docdir}/myapp/README.md
install -Dm644 user_guide.txt %{buildroot}%{_docdir}/myapp/user_guide.txt

%files
/usr/local/bin/helloworld
%dir %{_docdir}/myapp
%{_docdir}/myapp/README.md
%{_docdir}/myapp/user_guide.txt

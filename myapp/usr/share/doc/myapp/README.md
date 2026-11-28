# Lab 11 � Configuration and Deployment Tools
Chris Gharfine | AUB Software Tools Lab

The three installers distribute a command-line program that prints `Hello, World from Chris_Gharfine!`. Run the build commands from the repository root.

## Windows MSI

Use a Visual Studio x64 Developer PowerShell with the C++ workload and WiX Toolset 4 on PATH.

```powershell
cl /nologo /O2 /MT /EHsc helloworld.cpp /Fe:helloworld.exe
.\helloworld.exe
wix build helloworld.wxs -arch x64 -o helloworld_chris_gharfine.msi
Copy-Item helloworld_chris_gharfine.msi submission/ -Force
msiexec /i helloworld_chris_gharfine.msi
```

Finish the installer, open Programs and Features, and locate **Hello World - Chris Gharfine**. Run the installed program in PowerShell:

```powershell
& "$env:LOCALAPPDATA\Programs\HelloWorldChrisGharfine\helloworld.exe"
```

## Debian package

On amd64 Debian or Ubuntu with GCC and dpkg, rebuild the executable and stage the files. Static linking makes this small example independent of the target's libc version.

```sh
gcc -static -O2 -Wall -Wextra -o helloworld helloworld.c
install -Dm755 helloworld myapp/usr/local/bin/helloworld
install -Dm644 README.md myapp/usr/share/doc/myapp/README.md
install -Dm644 user_guide.txt myapp/usr/share/doc/myapp/user_guide.txt
chmod 755 myapp/DEBIAN
chmod 644 myapp/DEBIAN/control
cp myapp/DEBIAN/control submission/control
dpkg-deb --root-owner-group --build myapp submission/helloworld_chris_gharfine.deb
dpkg-deb -I submission/helloworld_chris_gharfine.deb
dpkg-deb -c submission/helloworld_chris_gharfine.deb
sudo dpkg -i submission/helloworld_chris_gharfine.deb
dpkg-query -W helloworld-chris-gharfine
/usr/local/bin/helloworld
```

## Fedora RPM

With gcc and rpm-build installed on x86_64 Fedora:

```sh
top=$(mktemp -d)
mkdir -p "$top"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}
tar -czf "$top/SOURCES/myapp-1.0.tar.gz" --transform='s,^,myapp-1.0/,' helloworld.c README.md user_guide.txt
rpmbuild --define "_topdir $top" -bb myapp.spec
cp "$top/RPMS/x86_64/myapp-1.0-1.x86_64.rpm" submission/
rpm -qpl submission/myapp-1.0-1.x86_64.rpm
sudo rpm -Uvh submission/myapp-1.0-1.x86_64.rpm
/usr/local/bin/helloworld
```

## Submission

The root contains both application sources, the compiled programs, the WiX definition, the RPM spec and the Debian staging tree. The submission directory groups the installers, the Debian control metadata, the source archive and available evidence. See discussion.md for how package managers use these files.

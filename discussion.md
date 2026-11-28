# Packaging discussion

## Windows Installer
The WiX directory tree places the application under the current user's LocalAppData folder. The Complete feature selects three components. Each component owns one file and records a per-user registry value as its key path. Windows Installer uses those associations to track the executable and documentation through installation, repair and removal. The package records the display name, manufacturer and version used in Programs and Features.

## Debian
The DEB is an ar archive. Its debian-binary member identifies format 2.0. The control archive describes the package, and the data archive holds the files to unpack. The control file identifies this build as helloworld-chris-gharfine version 1.0-1 for amd64. The maintainer field names its owner and the description explains its purpose. The installed program belongs under /usr/local/bin for this exercise. Documentation goes under /usr/share/doc/myapp. Inspecting the archive with dpkg-deb checks its contents. Querying dpkg after installation checks that the system recorded it.

## RPM
The spec identifies the source archive and target architecture. During a native rebuild, %prep unpacks the sources, %build compiles the C program, and %install stages it with the two documents under a temporary build root. The %files section selects the paths that RPM should track. The x86_64 architecture matters because the payload includes compiled machine code.

## Verification
An archive listing establishes which files an installer contains. Installing the package, checking its registration and running the program by its installed path answer three separate questions. The absolute executable path prevents a copy left in the build directory from producing a misleading result.

#!/usr/bin/env bash
set -euo pipefail
mkdir -p submission/screenshots
sudo apt-get update -qq
sudo apt-get install -y rpm xterm xvfb imagemagick xfonts-base
# Keep each real terminal visible until its screenshot has been captured.
capture() {
  local name=$1 command=$2
  export LAB_COMMAND="$command" LAB_RESULT="$(mktemp -u)"
  xterm -geometry 110x29 -fa Monospace -fs 13 -bg '#152331' -fg white -title "$name" -e bash -c '
    printf "$ %s\n\n" "$LAB_COMMAND"
    bash -e -o pipefail -c "$LAB_COMMAND"; echo $? > "$LAB_RESULT"
    sleep 60' &
  local term=$!
  for ((i=0;i<6000;i++)); do [[ -f "$LAB_RESULT" ]] && break; sleep .1; done
  test "$(cat "$LAB_RESULT")" = 0
  sleep .3
  import -window root "submission/screenshots/$name.png"
  kill "$term" || true
}
capture 01_deb_build 'gcc -static -Os -Wall -Wextra -o helloworld helloworld.c && install -Dm755 helloworld myapp/usr/local/bin/helloworld && install -Dm644 README.md myapp/usr/share/doc/myapp/README.md && install -Dm644 user_guide.txt myapp/usr/share/doc/myapp/user_guide.txt && dpkg-deb --root-owner-group --build myapp submission/helloworld_chris_gharfine.deb'
capture 02_deb_metadata 'dpkg-deb -I submission/*.deb && dpkg-deb -c submission/*.deb'
capture 03_deb_install_run 'sudo dpkg -i submission/*.deb && dpkg -l helloworld-chris-gharfine && /usr/local/bin/helloworld'
test "$(/usr/local/bin/helloworld)" = 'Hello, World from Chris_Gharfine!'
cp myapp/DEBIAN/control submission/control
mkdir -p "$HOME/rpmbuild"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}
tar -czf "$HOME/rpmbuild/SOURCES/myapp-1.0.tar.gz" --transform='s,^,myapp-1.0/,' helloworld.c README.md user_guide.txt
docker pull fedora:43
capture 06_rpm_build 'docker run --rm -v "$PWD:/lab" -v "$HOME/rpmbuild:/root/rpmbuild" -w /lab fedora:43 bash -ec "dnf -qy install gcc rpm-build && rpmbuild -bb myapp.spec && cp /root/rpmbuild/RPMS/x86_64/*.rpm submission/ && rpm -Uvh submission/*.rpm && rpm -q myapp && /usr/local/bin/helloworld"'
zip -q submission/source.zip helloworld.c helloworld.cpp helloworld.wxs myapp.spec README.md user_guide.txt myapp/DEBIAN/control
tar czf linux-results.tar.gz helloworld myapp submission

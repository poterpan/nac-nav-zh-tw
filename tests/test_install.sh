#!/usr/bin/env bash
# The installer, run by the NAC's own shell and tools (ARM, qemu) on a throw-away layer over an unpacked firmware 44.07.33.32,
# with real bind mounts. No systemd runs here: that is tests/test_boot.sh.
# usage: tests/test_install.sh ROOTFS P2     (P2: what the unit mounts at /mnt/mmc_ovip)       needs: qemu-arm-static, bash, unshare
set -euo pipefail
[[ $# = 2 ]] || { echo "usage: $0 ROOTFS P2" >&2; exit 2; }
F=$(realpath "$1"); P=$(realpath "$2"); C=$(realpath "$(dirname "$0")/../build/nac-nav-zh-tw"); W=$(mktemp -d); trap 'chmod -R u+rwx "${W:?}"; rm -rf "${W:?}"' EXIT
cat > "$W/in.sh" <<'T'
. /car/common.sh; T=$DATA/tries; C=$DATA/crashes; R=/run/nac-nav-zh-tw; bad=0; W=$K/KeyboardWidget.qml
ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
state() { ls -d /opt/*; ls -lR /etc/systemd/system /mnt/oip_rw_data | grep -v '^[dt]'; }
boot() { rm -rf /run/nac-nav-zh-tw; sh $D/zh.sh start > /tmp/boot 2>&1; }
run() { for p in keyboard genkit navapp; do sh $D/zh.sh guard $p; done; }          # what systemd does before each program
off() { sh $D/zh.sh stop > /dev/null; }
cd /car; state > /tmp/before; sum=$(sha256sum < $W)
sh install.sh --check > /tmp/out 2>&1; ok "check finishes" "grep -q 'nothing was written' /tmp/out"; cat /tmp/out
state > /tmp/after; ok "check writes nothing" "cmp -s /tmp/before /tmp/after"
echo x >> app/zh.sh; ok "a damaged package is refused" "! sh install.sh > /dev/null 2>&1"; cp /orig/app/zh.sh app/
mount --bind /etc $K; ok "a foreign change on the keyboard is refused" "! sh install.sh > /dev/null 2>&1"; umount $K
echo x > /tmp/other; mount --bind /tmp/other $W; ok "another keyboard version is refused" "! sh install.sh > /tmp/out 2>&1 && grep -q 'keyboard is not' /tmp/out"; umount $W
mount --bind /tmp/other /usr/bin/GenKit; ok "another navigation version is refused" "! sh install.sh > /tmp/out 2>&1 && grep -q 'navigation is not' /tmp/out"; umount /usr/bin/GenKit
state > /tmp/after; ok "and nothing written so far" "cmp -s /tmp/before /tmp/after"
X=/etc/systemd/system/navapp.service.d/zz-other.conf; printf '[Service]\nEnvironment="LD_PRELOAD=/lib/libdl.so.2"\n' > $X; sh install.sh --check > /tmp/out 2>&1; ok "another project's library in navigation is accepted, and said" "grep -q 'zz-other.conf loads something' /tmp/out && grep -q 'Check finished' /tmp/out"
printf '[Service]\nEnvironmentFile=/x\n' > $X; ok "a second environment file is refused" "! sh install.sh > /dev/null 2>&1"; rm -f $X
sh install.sh > /tmp/out 2>&1; ok "installs" "grep -q ^Installed /tmp/out"; tail -2 /tmp/out
ok "no factory file changed" "[ \"\$(sha256sum < $W)\" = \"$sum\" ]"
boot; run; cat /tmp/boot; ok "start: keyboard with zhuyin" "grep -q ZhuyinItem $W && grep -q 注音 $K/KeyboardLanguageScreen.qml && [ -s $K/zhuyin-data.js ]"; ok "start: both libraries" "grep -q zhsearch.so $R/navapp.env && grep -q zhnames.so $R/genkit.env"
ok "the libraries load into a program of the unit" "LD_PRELOAD=\$(cut -d= -f2 $R/navapp.env) /bin/true 2>&1 | wc -c | grep -q '^0'"
ok "the start is counted" "[ $(cat $T) = 1 ]"
ok "first start of navigation has them" "[ -e $R/genkit.env ] && [ -e $R/navapp.env ]"
sh $D/zh.sh guard genkit; ok "a second start soon after switches them off" "[ ! -e $R/genkit.env ] && [ ! -e $R/navapp.env ]"; sh $D/zh.sh guard genkit; sh $D/zh.sh guard navapp; ok "and is one crash, not more" "[ \$(cat $C) = 1 ]"; cat $R/log
off; rm -f $C; boot; LD_PRELOAD="/lib/libdl.so.2 /lib/libm.so.6" sh $D/zh.sh guard navapp; ok "other projects' libraries stay, before ours" "grep -q ^LD_PRELOAD=/lib/libdl.so.2:/lib/libm.so.6:$D/zhnames.so:$D/zhsearch.so\$ $R/navapp.env"
echo 0 > $R/navapp.last; LD_PRELOAD=$(cut -d= -f2 $R/navapp.env) sh $D/zh.sh guard navapp; ok "a later restart lists nothing twice" "[ \$(grep -o zhnames $R/navapp.env | wc -l) = 1 ]"; off
boot; run; sh $D/zh.sh guard keyboard; ok "the keyboard's program started again: factory keyboard, navigation as it was" "! mounted && [ -e $R/navapp.env ] && [ \$(cat $C) = 1 ]"; off
sh install.sh > /tmp/out 2>&1; ok "installs over itself" "grep -q ^Installed /tmp/out && ! mounted && [ ! -e $T ] && [ ! -e $C ]"
for i in 1 2 3 4 5 6 7 8 9; do boot; run; off; done; boot; run; ok "ten short drives: still on" "mounted && [ -e $R/genkit.env ]"; off
boot; run; ok "the eleventh unfinished start stays with the factory state" "grep -q 'off after' /tmp/boot && ! mounted && [ ! -e $R/genkit.env ]"
rm -f $T; for i in 1 2 3; do boot; run; sh $D/zh.sh guard genkit; off; done; boot; run; ok "after three starts with a crash too" "grep -q 'off after 3 starts with a crash' /tmp/boot && ! mounted && [ ! -e $R/genkit.env ]"; rm -f $C
echo 1 > $T; echo 2 > $C; boot; run; mkdir -p /stub; printf '#!/bin/sh\n' > /stub/sleep; printf '#!/bin/sh\nexit 1\n' > /stub/pidof; chmod 755 /stub/*
PATH=/stub:$PATH sh $D/zh.sh confirm; ok "programs not there: no confirmation" "[ -e $T ]"
printf '#!/bin/sh\nexit 0\n' > /stub/pidof; : > $R/crashed; PATH=/stub:$PATH sh $D/zh.sh confirm > /dev/null; ok "after a crash in this start: no confirmation" "[ -e $T ] && [ -e $C ]"; rm -f $R/crashed; PATH=/stub:$PATH sh $D/zh.sh confirm > /dev/null; ok "working programs reset both counts" "[ ! -e $T ] && [ ! -e $C ]"; off
mount --bind /tmp/other /usr/bin/GenKit; boot; run; ok "after a firmware update: factory navigation" "[ ! -e $R/genkit.env ]"; umount /usr/bin/GenKit; off
sh uninstall.sh > /tmp/out 2>&1; tail -1 /tmp/out; state > /tmp/after; ok "uninstall leaves nothing" "cmp -s /tmp/before /tmp/after"; diff /tmp/before /tmp/after
ok "the keyboard is the factory's" "! mounted && [ \"\$(sha256sum < $W)\" = \"$sum\" ]"
exit $bad
T
mkdir "$W/up" "$W/work" "$W/root"
unshare -Urmpf --kill-child bash -ec '
 F=$1 P=$2 C=$3 W=$4; R=$W/root
 mount -t overlay overlay -o "lowerdir=$F,upperdir=$W/up,workdir=$W/work,userxattr" "$R"
 mkdir -p "$R/car" "$R/orig" "$R/proc" "$R/tmp" "$R/mnt/mmc_ovip"; cp -a "$C/." "$R/car/"; cp -a "$C/." "$R/orig/"; cp "$W/in.sh" "$R/in.sh"
 mount --bind "$P" "$R/mnt/mmc_ovip"; mount -o remount,bind,ro "$R/mnt/mmc_ovip"; mount -t tmpfs tmpfs "$R/tmp"; mount -t tmpfs tmpfs "$R/run"
 mount -t proc proc "$R/proc"; b=$R/proc/sys/fs/binfmt_misc; mount -t binfmt_misc binfmt "$b"
 printf "%s" ":arm:M::\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x28\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:$5:F" > "$b/register"
 mkdir -p "$R/dev"; touch "$R/dev/null"; mount --bind /dev/null "$R/dev/null"
 PATH=/bin:/sbin:/usr/bin:/usr/sbin exec chroot "$R" /bin/sh /in.sh' _ "$F" "$P" "$C" "$W" "$(command -v qemu-arm-static)"

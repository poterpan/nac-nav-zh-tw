#!/usr/bin/env bash
# Is it still there after switching off and on? Starts the unit's own systemd 204 (firmware 44.07.33.32) on a simulated ARM board
# with its genkit.service and navapp.service and none of the other services. / and /mnt/mmc_ovip are mounted read-only as on the unit.
# GenKit and NavigationApp are stand-ins (boot/stay.c), but for the start "real". Not a car, not a dump: only the starting mechanism.
# usage: tests/test_boot.sh ROOTFS P2      needs: qemu-system-arm, mke2fs, bsdtar, unshare, curl, zig ($ZIG)
set -euo pipefail
[[ $# = 2 ]] || { echo "usage: $0 ROOTFS P2" >&2; exit 2; }
F=$(realpath "$1") P=$(realpath "$2"); cd "$(dirname "$0")/.."; B=$PWD/build/boot; ZIG=${ZIG:-zig}; mkdir -p "$B"
Y=media/datastore/ui/HMIApplications/UIFramework/UIFwkApplications/HMIInternalApplication/qml
U=https://snapshot.debian.org/archive/debian/20261222T000000Z/pool/main
get() { [[ -s $B/$1 ]] || { curl -fsSL -o "$B/$1.part" "$U/$2"; mv "$B/$1.part" "$B/$1"; }; echo "$3  $B/$1" | sha256sum -c --quiet; }
get kernel.deb l/linux/linux-image-5.10.0-32-armmp_5.10.223-1_armhf.deb 4a2866ce983625538f5b0ca61cf9baed0d765cfa9ae88c9ffef192462682e71e
get busybox.deb b/busybox/busybox-static_1.30.1-6+b3_armhf.deb 1e561d3d9c7e2a9c1638c86c5bcabcc83831f5891357258bd01d5c140150b28c
W=$(mktemp -d "$B/run.XXXX"); trap 'chmod -R u+rwx "${W:?}"; rm -rf "${W:?}"; kill $(jobs -p) 2>/dev/null || :' EXIT
mkdir -p "$W"/{k,i/{bin,mod,dev,proc,sys,root},p2,p3,lab}
bsdtar -xOf "$B/kernel.deb" data.tar.xz | bsdtar -xf - -C "$W/k"; bsdtar -xOf "$B/busybox.deb" data.tar.xz | bsdtar -xf - -C "$W/k"
M=$(echo "$W"/k/lib/modules/*); /usr/sbin/depmod -b "$W/k" "${M##*/}"; n=10
for m in virtio_pci virtio_blk crc32c_generic ext4; do
 for f in $(awk -F: -v m="/$m.ko" 'index($1,m){n=split($2,a," ");for(i=n;i;i--)print a[i];print $1}' "$M/modules.dep"); do ls "$W"/i/mod/*"-${f##*/}" > /dev/null 2>&1 || cp "$M/$f" "$W/i/mod/$((n++))-${f##*/}"; done
done
cp "$W/k/bin/busybox" "$W/i/bin/"; cat > "$W/i/init" <<'I'
#!/bin/busybox sh
b=/bin/busybox; $b mount -t proc proc /proc; $b mount -t sysfs sys /sys; $b mount -t devtmpfs dev /dev
for m in /mod/*.ko; do $b insmod $m || echo "insmod $m failed"; done; $b sleep 1
d() { for x in /sys/block/vd*; do [ "$($b cat $x/serial)" = $1 ] && echo /dev/${x##*/}; done; }
$b mount -o ro "$(d root)" /root && $b mount -o ro "$(d p2)" /root/mnt/mmc_ovip && $b mount "$(d p3)" /root/mnt/oip_rw_data || { echo "LAB no disks"; $b poweroff -f; }
for t in run media tmp var/volatile; do $b mount -t tmpfs tmpfs /root/$t; done
$b mkdir -p /root/var/volatile/run /root/var/volatile/log /root/var/volatile/tmp; : > /root/run/emmc_mounted_ro; : > /root/run/emmc_mounted_rw
# the firmware runs navigation as stdOVIPuser, which is root by its present list of users; here once as a user of its own
$b grep -q lab=crash /proc/cmdline && { $b sed 's/^stdOVIPuser:[^:]*:0:0:/stdOVIPuser:*:4321:4321:/' /root/etc/passwd-user-access-rights-inactive-closed > /root/run/passwd; $b mount --bind /root/run/passwd /root/etc/passwd-user-access-rights-inactive-closed; }
# /opt is on the data partition; in two of the starts it comes late, as on units that mount it in the background
if $b grep -q "lab=look\|lab=screen" /proc/cmdline; then : > /root/run/opt-late; else $b mount --bind /root/mnt/oip_rw_data/opt /root/opt; fi
$b chmod 666 /dev/kmsg; $b mount --move /dev /root/dev; $b mount --move /proc /root/proc; $b mount --move /sys /root/sys
exec $b switch_root /root /bin/systemd --unit=lab.target --log-level=info --log-target=kmsg
I
chmod 755 "$W/i/init"; (cd "$W/i" && find . | bsdtar -cf - --format=newc --uid 0 --gid 0 -T - 2>/dev/null | gzip -1 > "$W/initrd")
"$ZIG" cc -target arm-linux-gnueabihf.2.18 -mcpu=cortex_a9 -O2 -s -Wl,-z,lazy -o "$W/lab/GenKit" tests/boot/stay.c
echo "int nothing_of_ours;" > "$W/other.c"; "$ZIG" cc -target arm-linux-gnueabihf.2.18 -mcpu=cortex_a9 -O2 -s -shared -fPIC -Wl,-z,lazy -Wl,-soname,other.so -o "$W/lab/other.so" "$W/other.c"
for n in NavKitApp NavigationApp HMIInternalApplication; do cp "$W/lab/GenKit" "$W/lab/$n"; done; cp tests/boot/lab.sh "$W/lab/"
mkdir -p "$W/p2/$Y" "$W/p2/media/datastore/ui/HMILanguages" "$W/p3/media/datastore_rw/nav/navengine/etc" "$W/img"; cp -r "$P/$Y/Keyboard" "$W/p2/$Y/"; : > "$W/p2/media/datastore/ui/HMILanguages/OVIP_zh-ZH.qm"
cat > "$W/make.sh" <<'I'
F=$1 W=$2 C=$3; mkdir $W/up $W/work $W/r; mount -t overlay overlay -o "lowerdir=$F,upperdir=$W/up,workdir=$W/work,userxattr" $W/r; cd $W/r
S=etc/systemd/system; mkdir -p lab car; cp -r $W/lab/. lab/; cp -r $C/. car/; chmod 755 lab/*
for u in $S/*.wants/* lib/systemd/system/*.wants/* usr/lib/systemd/system/*.wants/*; do case ${u##*/} in genkit.service|navapp.service|navkit.service) ;; *) [ ! -L "$u" ] && [ ! -e "$u" ] || rm -f "./$u";; esac; done
printf '[Unit]\nWants=focussed.target unfocussed.target lab.service opt-late.service ovip-sys-hmi-uifwkappprocess.service emmc-mount.service emmc-mount-rw.service media-datastore.service media-datastore-rw.service\n' > $S/lab.target
printf '[Unit]\nDefaultDependencies=no\nConditionPathExists=/run/opt-late\n[Service]\nType=oneshot\nExecStart=/bin/sh -c "usleep 1500000; mount --bind /mnt/oip_rw_data/opt /opt; echo LAB /opt is there > /dev/kmsg"\n' > $S/opt-late.service
mkdir -p $S/navapp.service.d; printf '[Service]\nEnvironment="LD_PRELOAD=/lab/other.so"\n' > $S/navapp.service.d/zz-other.conf      # another project in the same program
printf '[Unit]\nAfter=nac-nav-zh-tw.service genkit.service\n[Service]\nTimeoutStartSec=0\nExecStart=/bin/sh /lab/lab.sh\n' > $S/lab.service
printf '[Unit]\nDefaultDependencies=no\n[Service]\nExecStart=/lab/HMIInternalApplication\n' > $S/ovip-sys-hmi-uifwkmasterprocess.service; mkdir -p $S/ovip-sys-hmi-uifwkmasterprocess.service.d; printf '[Service]\nType=simple\nWatchdogSec=0\n' > $S/ovip-sys-hmi-uifwkmasterprocess.service.d/zz-lab.conf; printf '[Service]\nType=oneshot\nRemainAfterExit=yes\nExecStart=/bin/true\n' > $S/wayland.service; mkdir -p $S/wayland.service.d; printf '[Service]\nType=oneshot\nWatchdogSec=0\nExecStartPre=\nExecStartPost=\n' > $S/wayland.service.d/zz-lab.conf
A=ovip-sys-hmi-uifwkappprocess.service.d; mkdir -p $S/$A; printf '[Service]\nType=simple\nWatchdogSec=0\nExecStart=\nExecStart=/lab/HMIInternalApplication\n' > $S/$A/zz-lab.conf
mkdir -p $W/p3/opt; cp -r opt/. $W/p3/opt/; rm -rf ./opt; mkdir opt
du -sm --exclude=proc . | awk '{print $1+200}' > $W/size
/usr/sbin/mke2fs -q -t ext4 -d . $W/img/root $(cat $W/size)M; /usr/sbin/mke2fs -q -t ext4 -d $W/p2 $W/img/p2 32M; /usr/sbin/mke2fs -q -t ext4 -d $W/p3 $W/img/p3 32M
# the same with stand-ins for the programs
for u in navkit:NavKitApp genkit:GenKit navapp:NavigationApp; do mkdir -p $S/${u%:*}.service.d; printf '[Unit]\nRequires=\n[Service]\nType=simple\nWatchdogSec=0\nExecStart=\nExecStart=/lab/%s\n' ${u#*:} > $S/${u%:*}.service.d/lab.conf; done
/usr/sbin/mke2fs -q -t ext4 -d . $W/img/root-lab $(cat $W/size)M
I
unshare -Urm bash -e "$W/make.sh" "$F" "$W" "$PWD/build/nac-nav-zh-tw"
start() { # DISKS WHAT [LOG] ; the disks keep what is written
 local d=$W/$1; timeout "${LIMIT:-150}" qemu-system-arm -M virt,highmem=off -cpu cortex-a15 -smp 2 -m 768 -nographic -net none -no-reboot -kernel "$W"/k/boot/vmlinuz-* -initrd "$W/initrd" \
  -append "console=ttyAMA0 quiet loglevel=5 lab=$2" $(for x in root p2 p3; do echo "-drive if=none,id=$x,format=raw,file=$d/$x -device virtio-blk-pci,romfile=,drive=$x,serial=$x"; done) < /dev/null > "$B/${3:-$1-$2}.log" 2>&1 || echo "FAIL $1 $2: did not switch off"
}
disks() { mkdir "$W/$1"; cp --sparse=always "$W/img/${2:-root-lab}" "$W/$1/root"; cp --sparse=always "$W/img/p2" "$W/img/p3" "$W/$1/"; }
rm -rf "${W:?}"/r && disks a && disks r root; bad=0; start a install & start r install & wait
cp -r --sparse=always "$W/a" "$W/c"; cp -r --sparse=always "$W/a" "$W/s"; start a look & start c crash & start r real & start s screen & wait
start a uninstall; start a look a-after
ok() { if grep -aqE "$3" "$B/$2.log"; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }
no() { if grep -aqE "$3" "$B/$2.log"; then echo "FAIL $1"; bad=1; else echo "ok   $1"; fi; }
ok "installed by the unit's own systemd system, / read-only again" a-install "LAB install / is ro"
no "nothing of it before the first switching off" a-install "started with: zh"
ok "after switching off and on: GenKit has its library" a-look "GenKit started with: zhnames"
ok "NavigationApp has both, and the library of another project" a-look "NavigationApp started with: other zhnames zhsearch"
ok "/opt came late" a-look "/opt is there"
no "no other program has them" a-look "(NavKitApp|HMIInternalApplication) started with: zh"
ok "the keyboard has zhuyin" a-look "later keyboard: zhuyin"
ok "a start that works resets the count" a-look "later / is ro; tries none, crashes none"
ok "GenKit crashes with it: it was tried once" c-crash "GenKit started with: zhnames"
ok "and started again without it" c-crash "GenKit started with: nothing"
ok "then NavigationApp still has that of the other project" c-crash "NavigationApp started with: other \("
ok "the keyboard's program ended: factory keyboard at once" s-screen "screen keyboard: factory"
ok "navigation goes on with its libraries" s-screen "NavigationApp started with: other zhnames zhsearch"
ok "counted as one crash, not confirmed" s-screen "screen / is ro; tries 1, crashes 1"
ok "navigation runs as another user there" c-crash "user 4321"
ok "that start is counted as one crash" c-crash "crash / is ro; tries 1, crashes 1"
ok "the real GenKit (glibc 2.18) loads it, its unused entry is Chinese now" r-real "real GenKit: ZHNAMES entries changed: 4"
ok "the real NavigationApp loads both" r-real "real NavigationApp: loaded zhsearch.so"
no "no loader error" r-real "error while loading|reloc type"
ok "uninstalls" a-uninstall "uninstall: Removed"
no "nothing left" a-uninstall "LAB left"
ok "after the next switching on: factory navigation" a-after "GenKit started with: nothing"
no "without any library" a-after "started with: zh"
ok "the other project's library is still in navigation" a-after "NavigationApp started with: other \("
ok "and factory keyboard" a-after "keyboard: factory"
exit $bad

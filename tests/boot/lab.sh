#!/bin/sh
# runs in the simulated unit; what to do is on the kernel's command line (lab=...)
. /car/common.sh; say() { echo "LAB $*" > /dev/kmsg; }; for w in $(cat /proc/cmdline); do case $w in lab=*) L=${w#lab=};; esac; done
look() {
 if grep -q ZhuyinItem $K/KeyboardWidget.qml; then say "$1 keyboard: zhuyin"; else say "$1 keyboard: factory"; fi
 say "$1 / is $(awk '$2=="/"{split($4,a,",");l=a[1]}END{print l}' /proc/mounts); tries $(cat $DATA/tries 2> /dev/null || echo none), crashes $(cat $DATA/crashes 2> /dev/null || echo none); GenKit started $(systemctl show genkit.service -p ExecMainPID | cut -d= -f2)"
 while read -r l; do say "$1 log: $l"; done < /run/nac-nav-zh-tw/log
}
case $L in
install) sh /car/install.sh 2>&1 | while read -r l; do say "install: $l"; done; look install ;;
look) sleep 15; look early; i=0; while [ -e $DATA/tries ] && [ $i -lt 30 ]; do sleep 3; i=$((i+1)); done; look later ;;
crash) touch /mnt/oip_rw_data/crash; systemctl restart genkit.service; sleep 25; look crash ;;
screen) # the program with the keyboard ends and is started again
 systemctl restart ovip-sys-hmi-uifwkappprocess.service; sleep 50; look screen ;;
real) # the unit's real programs with its own glibc: they cannot run here (no map engine, no screen), but our libraries must load into them
 systemctl stop navapp.service genkit.service; . /run/nac-nav-zh-tw/navapp.env; mkdir -p /tmp/x
 (cd /media/datastore_rw/nav/navengine/etc; LC_ALL=C LD_PRELOAD=$D/zhnames.so /usr/bin/GenKit -c none.xml > /tmp/x/GenKit 2>&1 & sleep 6; grep -o 'zh[a-z]*[.]so' /proc/$!/maps 2> /dev/null | sort -u | sed 's/^/loaded /' >> /tmp/x/GenKit; kill $!)
 (cd /usr/bin/ovip/Nav; LC_ALL=C QML2_IMPORT_PATH=/usr/lib/qt5/qml/Wave1 LD_PRELOAD=$LD_PRELOAD /usr/bin/ovip/Nav/NavigationApp -platform minimal > /tmp/x/NavigationApp 2>&1 & sleep 6; grep -o 'zh[a-z]*[.]so' /proc/$!/maps 2> /dev/null | sort -u | sed 's/^/loaded /' >> /tmp/x/NavigationApp; kill $!)
 for p in GenKit NavigationApp; do grep -i "loaded\|zhnames\|shared lib\|reloc" /tmp/x/$p | head -8 | while read -r l; do say "real $p: $l"; done; tail -4 /tmp/x/$p | while read -r l; do say "real $p end: $l"; done; done ;;
uninstall) sh /car/uninstall.sh 2>&1 | while read -r l; do say "uninstall: $l"; done; ls -d /opt/nac-nav* /etc/systemd/system/*nac-nav* /etc/systemd/system/*/*nac-nav* $DATA 2> /dev/null | while read -r l; do say "left: $l"; done ;;
esac
say "end of $L"; sync; echo o > /proc/sysrq-trigger

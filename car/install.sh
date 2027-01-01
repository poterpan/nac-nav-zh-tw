#!/bin/sh
# Installs the Chinese navigation on a NAC Wave4. Run ON THE UNIT, as root, from the unpacked folder:
#   sh install.sh --check     only looks, writes nothing
#   sh install.sh             installs; then switch the unit off and on
#   sh uninstall.sh           takes everything away again
# Factory files are read, never written.
set -u
cd "$(dirname "$0")" || exit 1; H=$(pwd); . ./common.sh
[ "$(id -u)" = 0 ] || die "run this as root"
sha256sum -c SHA256SUMS > /dev/null 2>&1 || die "the package is damaged: copy it again"
[ -d $K ] || die "$K is not there: not a NAC Wave4 with this storage layout"
if mounted; then
 [ -e $D/zh.sh ] || die "something else already lies over the factory keyboard: not tried together"
 [ "${1:-}" != --check ] || { say "Already installed and running; install.sh without --check replaces it."; exit 0; }
 sh $D/zh.sh stop
fi
for f in $S/genkit.service $S/genkit.service.d/* $S/navapp.service $S/navapp.service.d/*; do
 [ -e "$f" ] && [ "${f##*/}" != nac-nav-zh-tw.conf ] || continue
 ! grep -q '^ *EnvironmentFile' "$f" || die "$f sets the environment of navigation from a file: not tried together"
 ! grep -q LD_PRELOAD "$f" || say "note: $f loads something into navigation too; it stays, ours comes after it"
done
navigation_known $H || die "navigation is not the one of firmware 44.07.33.32: nothing was installed"; say "ok   navigation is the known one"
keyboard_known $H || die "the keyboard is not the one of firmware 44.07.33.32: nothing was installed"; say "ok   keyboard is the known one"
[ -e $N/media/datastore/ui/HMILanguages/OVIP_zh-ZH.qm ] || say "note: OVIP_zh-ZH.qm (Chinese menus) is not there: install it first, zhuyin and English sentences go with it"
free=$(df -Pk /opt | awk 'END{print $4}'); [ "$free" -gt 8192 ] || die "less than 8 MB free on /opt"
[ "${1:-}" != --check ] || { say "Check finished, nothing was written."; exit 0; }
root_rw; trap root_back EXIT
rm -rf /opt/nac-nav-zh-tw.new /opt/nac-nav-zh-tw.old; mkdir -p $D.new/Keyboard || die "/opt cannot be written"
{ cp app/zh.sh app/zhnames.so app/zhsearch.so common.sh navigation.sha256 keyboard.sha256 $D.new/ && cp $K/* $D.new/Keyboard/ && cp app/ZhuyinItem.qml app/Sign.qml app/zhuyin-data.js $D.new/Keyboard/ &&
 sed -f app/KeyboardWidget.sed $K/KeyboardWidget.qml > $D.new/Keyboard/KeyboardWidget.qml &&
 sed -f app/KeyboardLanguageScreen.sed $K/KeyboardLanguageScreen.qml > $D.new/Keyboard/KeyboardLanguageScreen.qml; } || die "copying failed"
(cd $D.new/Keyboard && sha256sum -c "$H/keyboard.made.sha256") > /dev/null 2>&1 || die "the changed keyboard did not come out as expected"
for f in zhnames.so zhsearch.so zh.sh; do cmp app/$f $D.new/$f || die "copying failed"; done
chmod -R u=rwX,go=rX $D.new; [ ! -e $D ] || mv $D $D.old; mv $D.new $D || die "copying failed"; rm -rf /opt/nac-nav-zh-tw.old
# the services last: until they are there, nothing of this runs
mkdir -p $S/focussed.target.wants $S/unfocussed.target.wants $S/genkit.service.d $S/navapp.service.d $S/ovip-sys-hmi-uifwkappprocess.service.d &&
cp nac-nav-zh-tw.service nac-nav-zh-tw-confirm.service $S/ && cp genkit.conf $S/genkit.service.d/nac-nav-zh-tw.conf && cp navapp.conf $S/navapp.service.d/nac-nav-zh-tw.conf && cp keyboard.conf $S/ovip-sys-hmi-uifwkappprocess.service.d/nac-nav-zh-tw.conf &&
ln -sf ../nac-nav-zh-tw.service $S/focussed.target.wants/ && ln -sf ../nac-nav-zh-tw-confirm.service $S/unfocussed.target.wants/ || die "the services could not be written: run uninstall.sh"
rm -f /mnt/oip_rw_data/nac-nav-zh-tw/tries /mnt/oip_rw_data/nac-nav-zh-tw/crashes
say "Installed. Switch the unit off and on. To undo: sh uninstall.sh"

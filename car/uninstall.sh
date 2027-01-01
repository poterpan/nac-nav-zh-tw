#!/bin/sh
# Takes the Chinese navigation off the unit. Run as root; then switch the unit off and on.
cd "$(dirname "$0")" || exit 1; . ./common.sh
[ "$(id -u)" = 0 ] || die "run this as root"
systemctl stop nac-nav-zh-tw-confirm.service 2> /dev/null
[ ! -e $D/zh.sh ] || sh $D/zh.sh stop
root_rw; trap root_back EXIT
cd /etc/systemd/system || die "no services folder"
rm -f nac-nav-zh-tw.service nac-nav-zh-tw-confirm.service focussed.target.wants/nac-nav-zh-tw.service unfocussed.target.wants/nac-nav-zh-tw-confirm.service
rm -f genkit.service.d/nac-nav-zh-tw.conf navapp.service.d/nac-nav-zh-tw.conf ovip-sys-hmi-uifwkappprocess.service.d/nac-nav-zh-tw.conf; rmdir genkit.service.d navapp.service.d ovip-sys-hmi-uifwkappprocess.service.d 2> /dev/null
rm -rf /opt/nac-nav-zh-tw /opt/nac-nav-zh-tw.new /opt/nac-nav-zh-tw.old /mnt/oip_rw_data/nac-nav-zh-tw
say "Removed; the factory files were never changed. Switch the unit off and on."

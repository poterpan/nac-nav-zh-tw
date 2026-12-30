#!/bin/sh
# Chinese navigation on the NAC, until the next start: no factory file is written.
#   start    at each start, before navigation and the screens: checks that the factory files are the known ones, lays the
#            keyboard with zhuyin over the factory's, and says in $R/*.env which libraries navigation is started with
#   guard X  just before each start of X (genkit, navapp): a program that ended soon after its start is started without them
#   confirm  once everything runs, forgets the count of starts that did not get that far
#   stop     the factory keyboard and navigation again, at their next start
. /opt/nac-nav-zh-tw/common.sh; R=/run/nac-nav-zh-tw; T=$DATA/tries
say() { echo "nac-nav-zh-tw: $*"; echo "$(cut -d. -f1 /proc/uptime)s $*" >> $R/log; }
off() { rm -f /run/nac-nav-zh-tw/genkit.env /run/nac-nav-zh-tw/navapp.env; }
mkdir -p $R/names; chown stdOVIPuser $R/names 2> /dev/null
case "$1" in
start)
 mkdir -p $DATA; n=$(cat $T 2> /dev/null); case "$n" in ''|*[!0-9]*) n=0;; esac
 [ "$n" -lt 3 ] || { say "off after $n starts that did not work; install.sh switches it on again"; exit 0; }
 echo $((n+1)) > $T && sync || { say "no place to count the starts: factory state"; exit 0; }
 if navigation_known $D; then
  echo "LD_PRELOAD=$D/zhnames.so" > $R/genkit.env; echo "LD_PRELOAD=$D/zhnames.so:$D/zhsearch.so" > $R/navapp.env; say "navigation: on"
 else say "navigation: other firmware, factory state"; fi
 if mounted; then say "keyboard: something already lies over it"
 elif ! keyboard_known $D; then say "keyboard: other firmware, factory state"
 elif mount --bind $D/Keyboard $K; then say "keyboard: on"
 else say "keyboard: could not mount"; fi ;;
guard)
 # the factory's recovery deletes the navigation's data at the fourth crash: never let it come that far
 now=$(cut -d. -f1 /proc/uptime); last=$(cat $R/$2.last 2> /dev/null); echo "$now" > $R/$2.last
 if [ -n "$last" ] && [ $((now-last)) -lt 300 ] && [ -e $R/$2.env ]; then off; say "navigation: off until the next start, $2 started again after $((now-last)) s"; fi ;;
confirm)
 i=0; up=0
 while [ $i -lt 120 ]; do
  sleep 5; i=$((i+1))
  if [ -e $R/genkit.env ] && pidof GenKit > /dev/null && pidof NavigationApp > /dev/null && pidof HMIInternalApplication > /dev/null; then up=$((up+1)); else up=0; fi
  [ $up -lt 6 ] || { rm -f /mnt/oip_rw_data/nac-nav-zh-tw/tries; sync; say "confirmed"; exit 0; }
 done ;;
stop) off; ! mounted || umount $K; say "factory state at the next start of the programs" ;;
*) echo "usage: $0 start | guard NAME | confirm | stop" >&2; exit 2 ;;
esac
exit 0

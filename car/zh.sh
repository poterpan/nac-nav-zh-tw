#!/bin/sh
# Chinese navigation on the NAC, until the next start: no factory file is written.
#   start    at each start, before navigation and the screens: checks that the factory files are the known ones, lays the
#            keyboard with zhuyin over the factory's, and notes in $R/*.libs which libraries navigation is to get
#   guard X  just before each start of X (genkit, navapp; keyboard: the program that shows it): writes $R/X.env, the libraries
#            that others have put there first, then ours. If X ended soon after its start, it is started without anything of ours
#   confirm  once everything runs, forgets the two counts
# It stays off after 3 starts one after the other in which navigation or the keyboard's program crashed. A start that only ended early, such as moving the
# car a few metres, proves nothing: 10 of those, in case the unit keeps restarting before anything can be written down.
#   stop     the factory keyboard and navigation again, at their next start
. /opt/nac-nav-zh-tw/common.sh; R=/run/nac-nav-zh-tw; T=$DATA/tries C=$DATA/crashes
say() { echo "nac-nav-zh-tw: $*"; echo "$(cut -d. -f1 /proc/uptime)s $*" >> $R/log; }
off() { rm -f /run/nac-nav-zh-tw/genkit.env /run/nac-nav-zh-tw/navapp.env /run/nac-nav-zh-tw/genkit.libs /run/nac-nav-zh-tw/navapp.libs; }
bare() { ! mounted || umount $K 2> /dev/null || umount -l $K; }
number() { n=$(cat "$1" 2> /dev/null); case "$n" in ''|*[!0-9]*) n=0;; esac; echo "$n"; }
mkdir -p $R/names; chown stdOVIPuser $R/names 2> /dev/null
case "$1" in
start)
 mkdir -p $DATA; n=$(number $T) c=$(number $C)
 [ "$c" -lt 3 ] && [ "$n" -lt 10 ] || { say "off after $c starts with a crash, $n unfinished; install.sh switches it on again"; exit 0; }
 echo $((n+1)) > $T && sync || { say "no place to count the starts: factory state"; exit 0; }
 if navigation_known $D; then
  echo "$D/zhnames.so" > $R/genkit.libs; echo "$D/zhnames.so:$D/zhsearch.so" > $R/navapp.libs; say "navigation: on"
 else say "navigation: other firmware, factory state"; fi
 if mounted; then say "keyboard: something already lies over it"
 elif ! keyboard_known $D; then say "keyboard: other firmware, factory state"
 elif mount --bind $D/Keyboard $K; then : > $R/keyboard.env; say "keyboard: on"
 else say "keyboard: could not mount"; fi ;;
guard)
 # the factory's recovery deletes the navigation's data at the fourth crash: never let it come that far
 now=$(cut -d. -f1 /proc/uptime); last=$(cat $R/$2.last 2> /dev/null); echo "$now" > $R/$2.last
 if [ -n "$last" ] && [ $((now-last)) -lt 300 ] && [ -e $R/$2.env ]; then
  if [ "$2" = keyboard ]; then bare; rm -f $R/keyboard.env; what=keyboard; else off; what=navigation; fi
  [ -e $R/crashed ] || echo $(($(number $C)+1)) > $C; : > $R/crashed; sync; say "$what: off until the next start, $2 started again after $((now-last)) s"
 elif [ -e $R/$2.libs ] && [ ! -e $R/$2.env ]; then
  # systemd hands over the LD_PRELOAD of the service's other settings, and the file would replace it
  others=$(echo ${LD_PRELOAD:-} | tr ' ' ':'); echo "LD_PRELOAD=${others:+$others:}$(cat $R/$2.libs)" > $R/$2.env
  [ -z "$others" ] || say "$2: loads $others too"
 fi ;;
confirm)
 i=0; up=0
 while [ $i -lt 120 ]; do
  sleep 5; i=$((i+1))
  if [ ! -e $R/crashed ] && [ -e $R/genkit.env ] && pidof GenKit > /dev/null && pidof NavigationApp > /dev/null && pidof HMIInternalApplication > /dev/null; then up=$((up+1)); else up=0; fi
  [ $up -lt 6 ] || { rm -f /mnt/oip_rw_data/nac-nav-zh-tw/tries /mnt/oip_rw_data/nac-nav-zh-tw/crashes; sync; say "confirmed"; exit 0; }
 done ;;
stop) off; bare; say "factory state at the next start of the programs" ;;
*) echo "usage: $0 start | guard NAME | confirm | stop" >&2; exit 2 ;;
esac
exit 0

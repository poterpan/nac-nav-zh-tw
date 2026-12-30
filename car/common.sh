# sourced by install.sh, uninstall.sh and zh.sh
D=/opt/nac-nav-zh-tw; DATA=/mnt/oip_rw_data/nac-nav-zh-tw; S=/etc/systemd/system; N=/mnt/mmc_ovip
K=$N/media/datastore/ui/HMIApplications/UIFramework/UIFwkApplications/HMIInternalApplication/qml/Keyboard
say() { echo "$*"; }
die() { echo "STOP: $*" >&2; exit 1; }
navigation_known() { sha256sum -c "$1/navigation.sha256" > /dev/null 2>&1; }
keyboard_known() { (cd $K && sha256sum -c "$1/keyboard.sha256") > /dev/null 2>&1; }
mounted() { awk -v k=$K '$2==k{f=1}END{exit !f}' /proc/mounts; }
root_rw() { # /proc/mounts can name the first root of the boot before the real one: the last entry counts
 set -- $(awk '$2=="/"{l=$1" "$3" "$4}END{print l}' /proc/mounts); RD=$1; RF=$2; RM=rw
 case ",$3," in *,ro,*) RM=ro; mount -t "$RF" -o remount,rw "$RD" / || die "/ cannot be made writable";; esac
}
root_back() { sync; [ "$RM" = rw ] || mount -t "$RF" -o remount,ro "$RD" / || say "note: / stays writable until the next start"; }

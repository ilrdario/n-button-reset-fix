#!/system/bin/sh
# Remembers what the owner sets the N buttons to in the car's own Button settings, and sets it again
# when the car forgets it.
#
# A tap and a reset are told apart by the car's own note. A tap in Button settings writes the mode to
# Settings.System (btn_n_left..., one per driver profile) and then sends it to the car. A reset changes
# only what the car reports. So: mode and note changed = a tap, mode changed alone = a reset.
#
# The calls are the ones Button settings makes, IEngineeringMode.setNBtn1 / setNBtn2. Their numbers
# differ between firmwares: bin/codes.jar looks them up by name, and without them nothing is sent.
#
# NEMESIS starts this again when a setting changes (applies=service). It never ends by itself:
# mode=restart would count that as a crash.
ID=nbutton.resetfix
DIR=${0%/svc/*}
UPTIME=${UPTIME:-/proc/uptime}
FAST=1        # seconds between two looks in the first minutes, when the car forgets
SLOW=10       # and after that
EARLY=180     # how long the first minutes are
MAX_FIX=5     # corrections in a row, so it never fights the car forever

log() { print -r -- "$(date '+%Y-%m-%d %H:%M:%S') $*"; }
idle() { while :; do sleep 3600; done; }
clock() { read -r NOW _ < "$UPTIME"; NOW=${NOW%%.*}; }   # seconds since the start, asleep or not
num() { case $1 in ''|*[!0-9]*) return 1 ;; esac; }
mode() { case $1 in [0-7]) return 0 ;; esac; return 1; }
get() { nemesis setting get $ID "$1" 2>/dev/null; }
save() { nemesis setting set --quiet $ID "$@" >/dev/null 2>&1 || log "could not save $1"; }

SAID= SHOWN=
status() {   # saved only when it changes: every change is a write to the storage
    [ "$1" = "$SAID" ] && return
    SAID=$1
    log "$1"
    save status "$1"
}

name() {
    case $1 in
        1) echo "CUSTOM 1" ;; 2) echo "CUSTOM 2" ;; 3) echo "N ↔ CUSTOM 1" ;; 4) echo "N ↔ CUSTOM 2" ;;
        5) echo "DRIVE MODE" ;; 6) echo "Start Lap Timer" ;; 7) echo "End Lap Timer" ;; *) echo "N" ;;
    esac
}

show() {
    [ "$SHOWN" = "$L,$R,$SAID" ] && return
    if mode "$L" || mode "$R"; then status "Left: $(name "$L"). Right: $(name "$R")."
    else status "Choose a mode for your N buttons in the car's Button settings."; fi
    SHOWN=$L,$R,$SAID
}

# The car's own rule for showing the N button pages (SDefine.usedNButton). Unsure counts as yes: nothing
# is sent before the owner has chosen a mode in those pages.
nbuttons() {
    case .$PRODUCT. in
        *.[Pp][Dd][Ee][Nn][Pp][Ee]2*) return 0 ;;
        *.[Jj][Ss][Nn]*|*.[Pp][Dd][Ee][Nn]*) return 1 ;;
    esac
    [ -n "$(pm path com.hkmc.app.nmode.ui 2>/dev/null)" ] && return 0
    [ -z "$(pm path com.android.buttonsettings 2>/dev/null)" ]
}

codes() {    # "codes <service> <get1> <get2> <set1> <set2>"
    CLASSPATH=$DIR/bin/codes.jar app_process /system/bin nbutton.resetfix.Codes 2>/dev/null |
        while read -r l; do
            case $l in "codes "*) echo "$l"; break ;; esac
        done
}

use() {      # use FIRST SERVICE GET1 GET2 SET1 SET2
    [ $# = 6 ] && num "$3" && num "$4" && num "$5" && num "$6" || return 1
    SVC=$2 GET1=$3 GET2=$4 SET1=$5 SET2=$6
}

current() {  # current CODE: the mode the car last reported, in CUR. Empty and false if the call failed
    CUR=
    r=$(service call "$SVC" "$1" 2>/dev/null)
    r=${r#*Parcel?}
    set -- $r
    [ "$1" = 00000000 ] || return 1
    case $2 in 0000000[0-7]) CUR=${2#0000000} ;; *) return 1 ;; esac
}

put() {      # put CODE MODE
    mode "$2" || return 0
    case "$(service call "$SVC" "$1" i32 "$2" 2>/dev/null)" in *"Parcel(00000000"*) return 0 ;; esac
    log "the head unit refused the call"
    return 1
}

note() {     # note left|right: the car's notes, "guest,profile 1,profile 2". Nothing if one cannot be read
    o=
    for k in btn_n_$1 btn_n_$1_dr1 btn_n_$1_dr2; do
        v=$(settings get system $k 2>/dev/null)
        case $v in [0-7]) ;; null) v=- ;; *) return 1 ;; esac
        o=$o${o:+,}$v
    done
    echo "$o"
}

picked() {   # picked OLD NEW: the mode in the note that changed. Nothing if none did
    [ -n "$1" ] && [ -n "$2" ] && [ "$1" != "$2" ] || return 1
    a=$1, b=$2,
    while [ -n "$b" ]; do
        x=${a%%,*} y=${b%%,*} a=${a#*,} b=${b#*,}
        [ "$x" != "$y" ] && mode "$y" && { echo "$y"; return 0; }
    done
    return 1
}

putback() {  # putback left|right OLD NEW: the notes a reset wiped get their mode back, so a later tap shows
    a=$2, b=$3,
    for k in btn_n_$1 btn_n_$1_dr1 btn_n_$1_dr2; do
        x=${a%%,*} y=${b%%,*} a=${a#*,} b=${b#*,}
        [ "$x" != "$y" ] && [ "$y" = 0 ] && mode "$x" && settings put system $k "$x" >/dev/null 2>&1
    done
    log "$1 N button: the car's note was reset too, put back"
}

seen() {     # seen left|right NOTES
    save notes-$1 "$2"
    case $1 in left) LN=$2 ;; right) RN=$2 ;; esac
}

remember() { # remember left|right MODE
    case $1 in left) L=$2 ;; right) R=$2 ;; esac
    save saved-$1 "$2"
    log "$1 N button: remembered $(name "$2")"
}

# look left|right GET SET WANTED NOTES: compares one button with the car
look() {
    current "$2" || return
    now=$CUR
    [ "$now" = "$4" ] && return
    # Nothing remembered and on N, which is also what a reset leaves: nothing to keep.
    mode "$4" || [ "$now" != 0 ] || return
    new=$(note $1) || return
    m=$(picked "$5" "$new")
    [ "$new" = "$5" ] || seen $1 "$new"
    if mode "$m"; then
        log "$1 N button: the car's notes went from $5 to $new"
        remember $1 "$m"
        [ "$now" = "$m" ] || put "$3" "$m"
    elif ! mode "$4"; then
        remember $1 "$now"
    elif [ $FIXES -lt $MAX_FIX ]; then
        FIXES=$((FIXES + 1)) FIXED=$NOW
        put "$3" "$4"
        log "$1 N button was reset to $(name "$now"): set to $(name "$4") again ($FIXES)"
    else
        status "The car does not keep the modes. Trying again after its next start."
        STUCK=1
    fi
}

# tapped left|right SET NOTES: after a send that did not ask first. A tap in that very moment was
# overwritten, and only the note still has it.
tapped() {
    new=$(note $1) || return
    [ "$new" = "$3" ] && return
    m=$(picked "$3" "$new")
    seen $1 "$new"
    mode "$m" && remember $1 "$m" && put "$2" "$m"
}

# asleep left|right NOTES: a note that changed while nobody looked. To a mode: a tap just before the
# car was turned off. To N: could be a reset that reached the note, so what is remembered stays.
asleep() {
    new=$(note $1) || return
    [ "$new" = "$2" ] && return
    m=$(picked "$2" "$new")
    if [ "$m" = 0 ]; then
        putback $1 "$2" "$new"
        new=$(note $1) || return
    elif mode "$m"; then
        remember $1 "$m"
    fi
    seen $1 "$new"
}

fresh() {    # after a start or a wake: the car may have forgotten, and may not listen yet
    current "$GET1"; was=$CUR
    current "$GET2"
    put "$SET1" "$L"   # before anything slower
    put "$SET2" "$R"
    log "$1: the head unit had left $(name "$was"), right $(name "$CUR")"
    clock
    SINCE=$NOW FIXES=0 FIXED=0 SENT=1 STUCK=0
    asleep left "$LN"
    asleep right "$RN"
}

if [ "$(get enabled)" != 1 ]; then
    status "Off. The car's Button settings work as without this package."
    idle
fi

L=$(get saved-left) R=$(get saved-right) LN=$(get notes-left) RN=$(get notes-right)
PRODUCT=$(getprop ro.build.product)

# The numbers of the calls, kept for this very firmware from the last start: with them the modes go out
# as soon as the car's service is there, well before Android is done starting.
KNOWN=0
set -- $(get calls)
if [ -n "$PRODUCT" ] && [ "$1" = "$PRODUCT" ] && use "$@"; then
    KNOWN=1
    if mode "$L" || mode "$R"; then
        while :; do
            case "$(service check "$SVC" 2>/dev/null)" in *": found"*) break ;; esac
            [ "$(getprop sys.boot_completed)" = 1 ] && break
            sleep 1
        done
        put "$SET1" "$L"
        put "$SET2" "$R"
    fi
fi

while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 1; done

if [ -z "$BOOTCLASSPATH" ] && [ -r /init.environ.rc ]; then
    while read -r x y z; do
        [ "$x" = export ] && [ "$y" = BOOTCLASSPATH ] && BOOTCLASSPATH=$z
    done < /init.environ.rc
fi
export BOOTCLASSPATH ANDROID_ROOT=/system ANDROID_DATA=/data

if [ $KNOWN = 0 ]; then
    if ! nbuttons; then
        status "This car has no N buttons that can be set. Nothing is sent."
        idle
    fi
    n=0
    until use $(codes); do
        n=$((n + 1))
        if [ $n -ge 3 ]; then
            status "This car's software has no N button setting that can be used. Nothing is sent."
            idle
        fi
        sleep 5
    done
    [ -n "$PRODUCT" ] && save calls "$PRODUCT $SVC $GET1 $GET2 $SET1 $SET2"
fi

fresh start
show
while :; do
    clock
    age=$((NOW - SINCE))
    # Sent without asking at 30 and 120 s as well as at once: until the car reports, the head unit only
    # knows its old value, and the car's side may get power later than the head unit.
    if { [ $SENT = 1 ] && [ $age -ge 30 ]; } || { [ $SENT = 2 ] && [ $age -ge 120 ]; }; then
        FIXES=0 STUCK=0 SENT=$((SENT + 1))
        put "$SET1" "$L"
        put "$SET2" "$R"
        tapped left "$SET1" "$LN"
        tapped right "$SET2" "$RN"
    fi
    if [ $STUCK = 0 ]; then
        [ $FIXES -gt 0 ] && [ $((NOW - FIXED)) -gt 300 ] && FIXES=0
        look left "$GET1" "$SET1" "$L" "$LN"
        look right "$GET2" "$SET2" "$R" "$RN"
        [ $STUCK = 0 ] && show
    fi
    if [ $age -lt $EARLY ]; then STEP=$FAST; else STEP=$SLOW; fi
    clock
    before=$NOW
    sleep $STEP
    # Asleep, the head unit's uptime goes on while sleep stands still.
    clock
    [ $((NOW - before)) -gt $((STEP + 30)) ] && fresh wake
done

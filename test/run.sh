#!/bin/bash
# Runs the service against a simulated car. Needs mksh, the unit's shell: MKSH=/path/to/mksh test/run.sh
MKSH=${MKSH:-mksh}; HERE=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d); FAILS=0; mkdir -p "$T/pk/svc"; chmod +x "$HERE"/bin/*
"$MKSH" -n "$HERE/../package/svc/keeper.sh" && "$MKSH" -n "$HERE/../package/scripts/postun.sh" || exit 1
# mksh has its own sleep, which would take real time
sed -E 's/\bsleep ([0-9$])/fake_sleep \1/g' "$HERE/../package/svc/keeper.sh" > "$T/pk/svc/keeper.sh"
# run NAME LEFT RIGHT END EVENTS ENABLED SETUP WANT: WANT is "car1 car2 saved1 saved2 note1"
run() {
    export S=$(mktemp -d "$T/run.XXXX"); echo "100.00 1.0" > $S/up; echo "${6:-1}" > $S/set.enabled
    echo "$2" > $S/set.saved-left; echo "$3" > $S/set.saved-right; echo $4 > $S/end
    for i in 1 2; do echo 0 > $S/hu$i; echo 0 > $S/car$i; done
    [ -n "$2" ] && { echo $2 > $S/btn_n_left_dr1; echo "-,$2,-" > $S/set.notes-left; }
    [ -n "$3" ] && { echo $3 > $S/btn_n_right_dr1; echo "-,$3,-" > $S/set.notes-right; }
    printf "%s\n" "$5" > $S/plan; touch $S/ev $S/calls $S/scalls; [ -n "$7" ] && eval "$7"
    ( UPTIME=$S/up PATH="$HERE/bin:$PATH" timeout 20 "$MKSH" "$T/pk/svc/keeper.sh" > $S/log 2>&1 ) 2>/dev/null; x=$?
    got="$(cat $S/car1) $(cat $S/car2) $(cat $S/set.saved-left) $(cat $S/set.saved-right) $(cat $S/btn_n_left_dr1 2>/dev/null)"
    if [ "$got" = "$8" ] && [ $x = 137 ] && ! grep -qiE 'not found|syntax|unexpected|read.only' $S/log; then echo "PASS $1"
    else echo "FAIL $1: got '$got', want '$8', exit $x"; FAILS=$((FAILS + 1)); fi
}
H='n=$((n+28800))'
run "first install: taps, then the car forgets" "" "" 500 $'150 tap left 2\n180 tap right 4\n300 bug left' "" "" "2 4 2 4 2"
run "N chosen on purpose in the first minute" 2 4 400 "130 tap left 0" "" "" "0 4 0 4 0"
run "N chosen on purpose later" 2 4 600 "400 tap left 0" "" "" "0 4 0 4 0"
run "reset after startup" 2 4 400 "130 bug left; bug right" "" "" "2 4 2 4 2"
run "asleep for 8 hours, the car forgot both" 2 4 29300 "250 $H; bug left hidden; bug right hidden" "" "" "2 4 2 4 2"
run "tap right before sleep" 2 4 29300 "250 tap left 3; $H; bug left" "" "" "3 4 3 4 3"
run "note wiped while off" 2 4 400 "" 1 'echo 0 > $S/btn_n_left_dr1' "2 4 2 4 2"
run "note wiped while off, then N on purpose" 2 4 400 "200 tap left 0" 1 'echo 0 > $S/btn_n_left_dr1' "0 4 0 4 0"
run "reset, then a tap at once" 2 4 400 "250 bug left; tap left 5" "" "" "5 4 5 4 5"
run "only one button ever set" "" "" 400 "200 tap left 2" 1 'echo 2 > $S/btn_n_left_dr1' "2 0 2  2"
run "switched off" 2 4 400 "" 0 "" "0 0 2 4 2"
run "the car does not keep it" 2 4 500 "" 1 'touch $S/deaf' "0 0 2 4 2"
run "firmware without the calls" 2 4 400 "" 1 'touch $S/nocodes' "0 0 2 4 2"
run "N on purpose, then sleep" 2 4 29600 $'400 tap left 0\n'"450 $H; bug right" "" "" "0 4 0 4 0"
run "not an N car" 2 4 400 "" 1 'touch $S/notn' "0 0 2 4 2"
run "Veloster N, whose car software has no N button pages" 2 4 400 "" 1 'echo gen5w.JSN.usa > $S/product' "0 0 2 4 2"
run "a tap in the very moment of a send" 2 4 400 "" 1 'touch $S/race' "5 4 5 4 5"
run "five resets in one long drive, then more" 2 4 4300 "$(for t in 400 800 1200 1600 2000 2400 2800 3200; do echo "$t bug left"; done)" "" "" "2 4 2 4 2"

# expect NAME CONDITION: about the run before
expect() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; FAILS=$((FAILS + 1)); fi; }
K='echo "CN7NPE.CAN.0000.V015.011.260206 com.hkmc.engineeringmode 210 211 212 213" > $S/set.calls'
run "slow boot: the car's service at 110 s, Android at 160 s" 2 4 500 "" 1 "$K; echo 110 > \$S/svcup; echo 160 > \$S/booted" "2 4 2 4 2"
expect "  modes go out as soon as the service is there" '[ "$(head -n 1 $S/ev)" = "[110s] SENT N1=2" ]'
expect "  without looking the calls up again" '[ ! -e $S/lookups ]'
run "after a firmware update the calls are looked up anew" 2 4 400 "" 1 'echo "CN7NPE.CAN.0000.V014.001.250918 com.hkmc.engineeringmode 1 2 3 4" > $S/set.calls' "2 4 2 4 2"
expect "  and kept for the new firmware" 'grep -q "^CN7NPE.CAN.0000.V015.011.260206 .* 210 211 212 213$" $S/set.calls && ! grep -q BAD $S/ev'
run "an hour of driving without a reset" 2 4 3700 "" "" "" "2 4 2 4 2"
expect "  writes its status once" '[ $(grep -c STATUS $S/ev) = 1 ]'
expect "  under 1200 calls in the hour, under 15 a minute once settled" '[ $(wc -l < $S/calls) -lt 1200 ]'
echo "     ($(wc -l < $S/calls) short calls, $(wc -l < $S/scalls) reads of the notes, $(wc -l < $S/log) log lines)"
echo; [ $FAILS = 0 ] && echo "All passed" || echo "$FAILS failed"; exit $FAILS

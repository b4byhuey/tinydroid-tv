#!/bin/bash
# tv.sh <tinydroid binary> <image>: the default television device, apps with phone and TV pages, and one with only the latter. Also the home screen and remote navigation.
B=$(realpath "$1"); I=$(realpath "$2"); cd "$(dirname "$0")/.."; T=$(mktemp -d); N=0; F=0
ok() { if eval "$2"; then N=$((N + 1)); else F=$((F + 1)); echo "FAILED: $1"; grep -aE ' tv: |unknown option|no launcher' $T/log | tail -8 | cut -c1-200; fi; }
sed 's/<activity android:name=".Phone">.*//; s/"Both"/"Only"/; s/package="id.tinydroid.tv"/package="id.tinydroid.only"/; s/android:name=".Tv"/android:name="id.tinydroid.tv.Tv"/' tests/tv/AndroidManifest.xml > $T/only.xml
cp -r tests/tv $T/only; mv $T/only.xml $T/only/AndroidManifest.xml
bash tests/apk.sh tests/tv $T/both.apk > $T/log 2>&1 && bash tests/apk.sh $T/only $T/only.apk >> $T/log 2>&1 || { cat $T/log; exit 1; }
mkdir -p $T/d/data/app; cp $T/both.apk $T/only.apk $T/d/data/app/
# the home screen looks into new apps; then one of them opens from there. The same folder each time: what is remembered about an app holds for both kinds of device
run() { local app=$1 s=$2; shift 2; $B --sys $I --data $T/d --log 4 --locale en-US "$@" --script "until tinydroid.home 20000; wait 1500; app $app; until $app 10000; wait 700; $s" > $T/log 2>&1; }
# the home screen has Both, Files, Only (on a television), Settings and the button for a file, four in a row
keys() { local s=$1; shift; $B --sys $I --data $T/d --log 4 --locale en-US "$@" --script "until tinydroid.home 20000; wait 1500; $s" > $T/log 2>&1; }
pages() { grep -aoE 'tv: page: .*' $T/log | tr -d '\r' | sed 's/.* of id.tinydroid.//' | paste -sd' '; }
has() { grep -aq "tv: $1" $T/log; }
lastPage() { grep -aoE 'tv: page: .*' "$T/log" | tail -1; }
run id.tinydroid.tv "key 20; key 66; key 3; until tinydroid.home 5000"
ok "TV mode is the default without --tv" "has 'page: Tv mode 4 4 touch 1 keys 2 features 1101 width 960'"
ok "sensor-landscape keeps the TV display landscape" "lastPage | grep -q 'orientation landscape'"
ok "the focus is there before a key is pressed, and follows the arrows" "[ \"\$(grep -aoE '(focus|pressed): .*' $T/log | tr -d '\r' | paste -sd'|')\" = 'focus: one|focus: two|pressed: two' ]"
run id.tinydroid.tv "" --tv --size 1280x720
ok "a smaller one shows as much" "has 'page: Tv mode 4 4 .* width 96[01]'"
run id.tinydroid.only ""
ok "an app that is made for televisions only" "has 'page: Tv mode 4 4 '"
$B --sys $I --data $T/e --log 4 --locale en-US $T/both.apk --script "until id.tinydroid.tv 20000; wait 500" > $T/log 2>&1
ok "a file that is opened directly" "has 'page: Tv mode 4 4 '"
run id.tinydroid.tv ""
ok "TV mode remains the default after reopening" "has 'page: Tv mode 4 4 '"
keys "key 22; key 66; until id.tinydroid.tv 10000; wait 700"
ok "the home screen uses remote navigation by default" "[ \"\$(pages)\" = tv ]"
keys "tap 108 720; until id.tinydroid.tv 10000; wait 700"
ok "a finger opens what it taps on" "[ \"\$(pages)\" = tv ]"
# (a wheel is a finger that moves, and with so few apps there is nothing to scroll)
keys "swipe 108 760 108 680 200; wait 2500"
ok "one that moves opens nothing, although it comes up on the same app" "[ -z \"\$(pages)\" ]"
keys "key 22; key 20; key 19; key 22; key 22; key 66; until id.tinydroid.only 10000; wait 700" --tv
ok "on that of a television the arrows go to another app, by way of the shorter last row" "[ \"\$(pages)\" = only ]"
keys "hold 66 900; wait 500; key 4; wait 300; key 66; until id.tinydroid.tv 10000; wait 700" --tv
ok "holding Enter shows the menu and opens nothing, and Back closes it" "[ \"\$(pages)\" = tv ]"
keys "key 21; key 21; key 66; until id.tinydroid.only 10000; wait 700" --tv --locale ar
ok "RTL navigation works and --tv remains accepted" "[ \"\$(pages)\" = only ]"
rm -rf $T; echo "$N ok, $F failed"; [ $F = 0 ]

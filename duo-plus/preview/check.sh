#!/usr/bin/env bash
# Run all poses in one app process. Keep measurements available on failures.
set -euo pipefail
bundle=$(plutil -extract CFBundleIdentifier raw "$APP/Info.plist")
xcrun simctl install "$SIM" "$APP"
mkdir -p "$RUNNER_TEMP/preview"
cd "$RUNNER_TEMP/preview"
launch=$(xcrun simctl launch "$SIM" "$bundle" -AppleLanguages '(zh-Hans)' \
    -AppleLocale zh_CN -needPopupAboutView20260215 YES -DuoPreview YES)
echo "$launch"
data=$(xcrun simctl get_app_container "$SIM" "$bundle" data)
report="$data/tmp/duo-report.txt"
failures=0

check() {
    local name=$1 display=$2 pose=$3 percent=$4
    local expected="pose=$pose scale=$percent.00 geometry=pass settings="
    if [[ "$name" != outer ]]; then expected+="pass"; fi
    for _ in {1..30}; do
        if [[ -f "$report" ]] && grep -Fq "$expected" "$report"; then break; fi
        sleep 1
    done
    if [[ -f "$report" ]]; then
        cp "$report" "$name.txt"
        cat "$name.txt"
    fi
    if ! grep -Fq "$expected" "$name.txt"; then
        echo "::error::$name expected $expected"
        failures=$((failures + 1))
    fi
    if ! xcrun simctl io "$SIM" screenshot --display="$display" "$name.png"; then
        echo "::error::No screenshot for $name"
        failures=$((failures + 1))
    fi
}

# The simulator's motion angle may settle away from the requested mechanical
# angle (notably at 90 degrees). Verify the actual UIKit pose reported by
# VoidLink, not a separate helper's sub-degree tolerance. Record both readings.
fold() {
    local before=$1 target=$2 pose=$3
    echo "Moving from $before to $target degrees"
    xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" sweep "$before" "$target" 1.2
    sleep 8
    if ! grep -Fq "pose=$pose " "$report"; then
        echo "No matching pose after sweep; sending the final position directly"
        xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" set "$target"
        sleep 6
    fi
    xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" get || echo "No CoreMotion sample"
}
sleep 12
check outer 1 1 100
fold 0 180 3
check inner 3 3 96
fold 180 90 2
check partial 3 2 100
fold 90 0 1
check closed 1 1 100
fold 0 180 3
check reopened 3 3 96
sips -g pixelWidth -g pixelHeight *.png
kill -0 "${launch##*: }"
test "$failures" -eq 0

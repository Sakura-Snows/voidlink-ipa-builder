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
    xcrun simctl io "$SIM" screenshot --display="$display" "$name.png"
}
sleep 12
check outer 1 1 100
xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" set 180 20
sleep 10
check inner 3 3 96
xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" set 90 20
sleep 8
check partial 3 2 100
xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" set 0 20
sleep 10
check closed 1 1 100
xcrun simctl spawn "$SIM" "$RUNNER_TEMP/hinge" set 180 20
sleep 10
check reopened 3 3 96
sips -g pixelWidth -g pixelHeight *.png
kill -0 "${launch##*: }"
test "$failures" -eq 0

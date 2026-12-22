#!/bin/zsh
# Takes the same pictures as docs/redesign/before: 15 screens, light and dark, normal and largest text.
#
#   ./scripts/take-screenshots.sh <simulator udid> <device name in the file> [folder]
#
# The simulator must be booted with a Debug build installed. Pictures come from made-up data
# (-DebugScreen), so no account is needed. Settings of the simulator are put back at the end.
set -eu
device=$1; name=$2; folder=${3:-docs/redesign/after}
app=com.kamash.FakeShoppe
screens=(start signIn createAccount verifyEmail forgotPassword resetPassword welcome shop search wishlist cart profile settings product)
mkdir -p "$folder"
work=$(mktemp -d)

xcrun simctl status_bar $device override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
restore() {
    xcrun simctl ui $device appearance light
    xcrun simctl ui $device content_size large
    xcrun simctl status_bar $device clear
}
trap restore EXIT

for appearance in light dark; do
    xcrun simctl ui $device appearance $appearance
    for size in default ax5; do
        [[ $size == ax5 ]] && content=accessibility-extra-extra-extra-large || content=large
        xcrun simctl ui $device content_size $content
        for screen in $screens; do
            xcrun simctl launch --terminate-running-process $device $app -DebugScreen $screen \
                -AppleLanguages "(en)" -AppleLocale en_US >/dev/null
            sleep ${WAIT:-4}
            picture=$work/$screen.png
            xcrun simctl io $device screenshot $picture >/dev/null 2>&1
            height=$(sips -g pixelHeight $picture | awk '/pixelHeight/ { print $2 }')
            sips -s format jpeg -s formatOptions 80 -Z $((height * 55 / 100)) $picture \
                --out "$folder/${screen}_${name}_${appearance}_${size}.jpg" >/dev/null
        done
    done
done
echo "$(ls "$folder" | grep -c "_${name}_") pictures of $name in $folder"

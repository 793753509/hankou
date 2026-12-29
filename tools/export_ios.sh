#!/bin/bash
# Regeneration preserves any signing settings in an earlier Xcode project.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/templates
if [[ ! -d game/.godot/imported ]]; then ./tools/godot --headless --import; fi
tpl=build/templates/ios.zip
if [[ ! -s "$tpl" ]]; then
    installed="$HOME/Library/Application Support/Godot/export_templates/4.8.stable/ios.zip"
    if [[ ! -s "$installed" ]]; then
        echo "请安装 Godot 4.8 的导出模板，或把对应的 ios.zip 放到 build/templates/ 下。" >&2
        exit 1
    fi
    cp "$installed" "$tpl"
fi
out="$PWD/build/ios"
if [[ -e "$out" ]]; then out=$(mktemp -d "$PWD/build/ios-XXXXXXXX"); fi
mkdir -p "$out"
log="$out/export.log"
./tools/godot --headless --log-file "$log" --export-release iOS "$out/Hankou.ipa" > "$out/godot.log" 2>&1 || {
    tail -c 1400 "$out/godot.log" >&2
    exit 1
}
if grep -Eq 'ERROR:|res://tests/' "$log" "$out/godot.log"; then
    grep -E 'ERROR:|res://tests/' "$out/godot.log" | head -c 1100 >&2
    exit 1
fi
project="$out/Hankou.xcodeproj"
settings="$project/project.pbxproj"
app="$out/Hankou"
# Opt-in local device QA counters. In ordinary sessions no sampler runs.
cat tools/field_metrics.mm >> "$app/dummy.cpp"
mv "$app/dummy.cpp" "$app/dummy.mm"
sed -i '' -e 's/dummy[.]cpp/dummy.mm/g' -e 's/sourcecode.cpp.cpp; path = dummy.mm/sourcecode.cpp.objcpp; path = dummy.mm/' "$settings"
# Godot requires a nonempty Team during export. Leave the actual team unset.
sed -i '' '/DevelopmentTeam = UNASSIGNED;/d; /DEVELOPMENT_TEAM = UNASSIGNED;/d' "$settings"
/usr/libexec/PlistBuddy -c 'Delete :teamID' "$app/export_options.plist"
# This slice only uses screen input and audio playback. Drop unused, empty
# usage prompts bundled in the Godot template.
info="$app/Hankou-Info.plist"
for key in NSCameraUsageDescription NSMicrophoneUsageDescription NSPhotoLibraryUsageDescription; do
    if [[ "$(/usr/libexec/PlistBuddy -c "Print :$key" "$info" 2>/dev/null || true)" == "" ]]; then
        /usr/libexec/PlistBuddy -c "Delete :$key" "$info" 2>/dev/null || true
    fi
done
for orient in Left Right; do
    plutil -extract UISupportedInterfaceOrientations json -o - "$info" | grep -q "UIInterfaceOrientationLandscape$orient"
done
grep -q 'res://art/font-license.txt' "$out/godot.log"
grep -q 'res://art/motion.json' "$out/godot.log"
plutil -lint "$settings" "$app/Hankou-Info.plist" "$app/export_options.plist" "$out/PrivacyInfo.xcprivacy"
test -s "$out/Hankou.pck"
test -s "$out/Hankou.xcframework/ios-arm64/libgodot.a"
test -s "$app/Images.xcassets/AppIcon.appiconset/Icon-1024.png"
grep -Eq 'TARGETED_DEVICE_FAMILY = "?1"?;' "$settings"
./tools/verify "$out/Hankou.pck"
echo "已验证导出的游戏资源和工程文件 $project"

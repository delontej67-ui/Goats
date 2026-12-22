#!/usr/bin/env bash
set -euo pipefail
TAG="3.1.0"

TMP=$(mktemp -d)
curl -sL "https://github.com/PlayCover/PlayCover/archive/refs/tags/$TAG.zip" -o "$TMP/pc.zip"
unzip -q "$TMP/pc.zip" -d "$TMP"
rsync -a --exclude '.git' --exclude '.github' "$TMP/PlayCover-$TAG/" .
rm -rf "$TMP"

[ -d .git ] || git init -q -b main
git add -A >/dev/null
git mv PlayCover.xcodeproj Goats.xcodeproj
git mv PlayCover Goats
git mv Goats/PlayCover-Bridging-Header.h Goats/Goats-Bridging-Header.h
git mv Goats/PlayCover.entitlements Goats/Goats.entitlements
git mv Goats/PlayCoverRelease.entitlements Goats/GoatsRelease.entitlements
git mv Goats/PlayCoverError.swift Goats/GoatsError.swift
git mv Goats.xcodeproj/xcshareddata/xcschemes/PlayCover.xcscheme \
       Goats.xcodeproj/xcshareddata/xcschemes/Goats.xcscheme 2>/dev/null || true

FILES=$(git ls-files)
sed -i '' -e 's|PlayCover/PlayCover|@@U1@@|g' -e 's|PlayCover/PlayTools|@@U2@@|g' $FILES
sed -i '' -e 's|PlayCover|Goats|g' $FILES
sed -i '' -e 's|@@U1@@|PlayCover/PlayCover|g' -e 's|@@U2@@|PlayCover/PlayTools|g' $FILES

# icon
git rm -rq Goats/AppIcon.icon Goats/AppIcon.dev.icon 2>/dev/null || true
mkdir -p Goats/Assets.xcassets/AppIcon.appiconset
for s in 16 32 128 256 512; do
  sips -z $s $s input/icon.png --out "Goats/Assets.xcassets/AppIcon.appiconset/i${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) input/icon.png --out "Goats/Assets.xcassets/AppIcon.appiconset/i${s}@2x.png" >/dev/null
done
python3 - <<'PY'
import json
sizes=[16,32,128,256,512]
imgs=[]
for s in sizes:
    imgs.append({"size":f"{s}x{s}","idiom":"mac","filename":f"i{s}.png","scale":"1x"})
    imgs.append({"size":f"{s}x{s}","idiom":"mac","filename":f"i{s}@2x.png","scale":"2x"})
json.dump({"images":imgs,"info":{"version":1,"author":"xcode"}},
          open("Goats/Assets.xcassets/AppIcon.appiconset/Contents.json","w"),indent=2)
PY

# signing off, so unsigned CI builds work
P=Goats.xcodeproj/project.pbxproj
sed -i '' -e 's|PROVISIONING_PROFILE_SPECIFIER = "[^"]*";|PROVISIONING_PROFILE_SPECIFIER = "";|g' \
          -e 's|CODE_SIGN_IDENTITY = "[^"]*";|CODE_SIGN_IDENTITY = "-";|g' \
          -e 's|CODE_SIGN_STYLE = Manual;|CODE_SIGN_STYLE = Automatic;|g' \
          -e 's|ENABLE_HARDENED_RUNTIME = YES;|ENABLE_HARDENED_RUNTIME = NO;|g' \
          -e 's|BUNDLE_ID_SUFFIX = ".dev";|BUNDLE_ID_SUFFIX = "";|g' $P

/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Goats" Goats/Info.plist
/usr/libexec/PlistBuddy -c "Set :NSSystemAdministrationUsageDescription Goats needs to read files to save apps" Goats/Info.plist

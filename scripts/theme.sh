#!/usr/bin/env bash
set -euo pipefail
BID=$(python3 -c "import json;print(json.load(open('input/theme.json'))['bundle_id'])")
CL=$(python3 -c "import json;print(json.load(open('input/theme.json'))['accent_light'])")
CD=$(python3 -c "import json;print(json.load(open('input/theme.json'))['accent_dark'])")
CR=$(python3 -c "import json;print(json.load(open('input/theme.json'))['copyright'])")

sed -i '' "s|io\.playcover\.Goats|$BID|g" $(git ls-files)
/usr/libexec/PlistBuddy -c "Set :NSHumanReadableCopyright $CR" Goats/Info.plist
/usr/libexec/PlistBuddy -c "Set :SUFeedURL https://raw.githubusercontent.com/${GITHUB_REPOSITORY:-you/Goats}/main/appcast.xml" Goats/Info.plist

mkdir -p Goats/Assets.xcassets/AccentColor.colorset
python3 - "$CL" "$CD" <<'PY'
import json,sys
def c(h):
    h=h.lstrip('#'); r,g,b=(int(h[i:i+2],16)/255 for i in (0,2,4))
    return {"color-space":"srgb","components":{"red":f"{r:.3f}","green":f"{g:.3f}","blue":f"{b:.3f}","alpha":"1.000"}}
json.dump({"colors":[{"color":c(sys.argv[1]),"idiom":"universal"},
                     {"color":c(sys.argv[2]),"idiom":"universal","appearances":[{"appearance":"luminosity","value":"dark"}]}],
           "info":{"version":1,"author":"xcode"}},
          open("Goats/Assets.xcassets/AccentColor.colorset/Contents.json","w"),indent=2)
PY

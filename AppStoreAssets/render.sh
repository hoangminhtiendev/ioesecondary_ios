#!/bin/zsh
# Render both assets with headless Chrome at 2x and save opaque (no alpha) PNGs.
cd "$(dirname "$0")"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
"$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --force-device-scale-factor=2 --window-size=1920,823 --virtual-time-budget=5000 --screenshot="$PWD/_h.png" "file://$PWD/header.html" 2>/dev/null
"$CHROME" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --force-device-scale-factor=2 --window-size=1920,1280 --virtual-time-budget=5000 --screenshot="$PWD/_s.png" "file://$PWD/search-result.html" 2>/dev/null
python3 -c "
from PIL import Image
for src, dst in [('_h.png','Header_21x9_3840x1646.png'), ('_s.png','SearchResult_3x2_3840x2560.png')]:
    im = Image.open(src).convert('RGB'); im.save(dst); print(dst, im.size, im.mode)
"
rm -f _h.png _s.png

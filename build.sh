#!/usr/bin/env bash
# Makes build/nac-nav-zh-tw/, the folder to copy to the unit. No factory file is needed or included.
# needs: python3, curl, and zig (https://ziglang.org) as $ZIG or in the PATH
set -euo pipefail; cd "$(dirname "$0")"; ZIG=${ZIG:-zig}; O=build/nac-nav-zh-tw; W=build/words
V=be42b296b2c1b1b88af8d5cc16592ea4b02a35c7                                          # McBopomofo, 2026-12-22
mkdir -p $W; rm -rf build/nac-nav-zh-tw; mkdir -p $O/app
for f in BPMFBase.txt BPMFMappings.txt heterophony1.list phrase.occ; do
 [[ -s $W/$f ]] || { curl -fsSL -o $W/$f.part "https://raw.githubusercontent.com/openvanilla/McBopomofo/$V/Source/Data/$f"; mv $W/$f.part $W/$f; }
done
(cd $W && sha256sum -c --quiet ../../tools/words.sha256)
python3 tools/pinyin.py $W build/zhpinyin.h; python3 tools/words.py $W $O/app/zhuyin-data.js
for l in zhnames zhsearch; do
 # -z lazy, no unwind tables: glibc 2.18 cannot load a library bound at once whose .rel.dyn and .rel.plt have something between them
 "$ZIG" cc -target arm-linux-gnueabihf.2.18 -mcpu=cortex_a9 -O2 -std=gnu11 -Wall -Wextra -s -shared -fPIC -Wl,-z,lazy -fno-unwind-tables -fno-asynchronous-unwind-tables -Ibuild -o $O/app/$l.so src/$l.c -ldl
done
cp keyboard/ZhuyinItem.qml keyboard/Sign.qml keyboard/KeyboardWidget.sed car/zh.sh $O/app/; cp car/{*.service,*.conf,*.sha256,common.sh,install.sh,uninstall.sh,INSTALL.md} $O/
cp LICENSE $O/; cp tools/McBopomofo-LICENSE.txt $O/
(cd $O && find . -type f ! -name SHA256SUMS | LC_ALL=C sort | xargs sha256sum > SHA256SUMS); tar -C build --owner=0 --group=0 -cf build/nac-nav-zh-tw.tar nac-nav-zh-tw
echo "ready: $O ($(du -sh $O | cut -f1)) and build/nac-nav-zh-tw.tar"

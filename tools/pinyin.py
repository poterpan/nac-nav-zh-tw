#!/usr/bin/env python3
"""pinyin.py MCBOPOMOFO_DATA OUT.h : for zhsearch.c, the pinyin of each character, and of the words in which a character
is read differently, from McBopomofo's open word list (MIT, see McBopomofo-LICENSE.txt)"""
import pathlib, sys
D, O = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
I = dict(zip("ㄅㄆㄇㄈㄉㄊㄋㄌㄍㄎㄏㄐㄑㄒㄓㄔㄕㄖㄗㄘㄙ", "b p m f d t n l g k h j q x zh ch sh r z c s".split()))
F = {"ㄧㄚ": "ia", "ㄧㄛ": "io", "ㄧㄝ": "ie", "ㄧㄞ": "iai", "ㄧㄠ": "iao", "ㄧㄡ": "iu", "ㄧㄢ": "ian", "ㄧㄣ": "in", "ㄧㄤ": "iang", "ㄧㄥ": "ing", "ㄨㄚ": "ua", "ㄨㄛ": "uo",
     "ㄨㄞ": "uai", "ㄨㄟ": "ui", "ㄨㄢ": "uan", "ㄨㄣ": "un", "ㄨㄤ": "uang", "ㄨㄥ": "ong", "ㄩㄝ": "üe", "ㄩㄢ": "üan", "ㄩㄣ": "ün", "ㄩㄥ": "iong", "ㄧ": "i", "ㄨ": "u", "ㄩ": "ü",
     **dict(zip("ㄚㄛㄜㄝㄞㄟㄠㄡㄢㄣㄤㄥㄦ", "a o e e ai ei ao ou an en ang eng er".split()))}
Z = {"i": "yi", "in": "yin", "ing": "ying", "iu": "you", "u": "wu", "ui": "wei", "un": "wen", "ong": "weng", "iong": "yong", "ü": "yu", "üe": "yue", "üan": "yuan", "ün": "yun"}
def py(b):
    b = b.strip("ˊˇˋ˙"); i = I.get(b[:1], ""); f = b[1:] if i else b
    if not f: return i + "i"                                # ㄓ ㄔ ㄕ ㄖ ㄗ ㄘ ㄙ alone
    f = F.get(f) or F[f[1:]]                                # ㄧㄜ: rare
    if not i: return Z.get(f) or ("y" + f[1:] if f[0] == "i" else "w" + f[1:] if f[0] == "u" else f)
    if i in "jqx": f = f.replace("ü", "u")
    return i + ("o" if f == "uo" and i in "bpmf" else f)
main, first, ok = {}, {}, set()
for l in open(D / "heterophony1.list", encoding="utf8"):
    p = l.split()
    if len(p) >= 2: main[p[0]] = p[1]
for l in open(D / "BPMFBase.txt", encoding="utf8"):
    p = l.split()
    if len(p) == 5 and "一" <= p[0] <= "鿿":
        first.setdefault(p[0], p[1])
R = {c: py(main.get(c, b)) for c, b in first.items()}
W = {}
for l in open(D / "BPMFMappings.txt", encoding="utf8"):
    p = l.split(); w = p[0] if p else ""
    if 2 <= len(w) <= 4 and len(p) == len(w) + 1 and all(c in R for c in w) and not any("_" in b for b in p[1:]):
        r = [py(b) for b in p[1:]]
        if r != [R[c] for c in w] and w not in W: W[w] = r
Y = sorted({*R.values(), *(y for r in W.values() for y in r)}); N = {y: i + 1 for i, y in enumerate(Y)}
with open(O, "w", encoding="utf8") as f:
    f.write("/* made by tools/pinyin.py from McBopomofo (MIT licence, Copyright (c) 2011-2026 Mengjuei Hsieh et al.) */\nstatic const char *const SYL[] = {\"\"," + ",".join(f'"{y}"' for y in Y).replace("ü", "\\374") + "};\n")
    f.write("static const unsigned short CHR[0x5200] = {" + ",".join(str(N.get(R.get(chr(c), ""), 0)) for c in range(0x4E00, 0xA000)) + "};\n")
    f.write("static const unsigned short WRD[] = {" + ",".join(",".join(map(str, [len(w), *map(ord, w), *(N[y] for y in r)])) for w, r in sorted(W.items(), key=lambda x: -len(x[0]))) + ",0};\n")
assert " ".join(map(py, "ㄓㄨㄥ ㄕㄢ ㄒㄩㄥˊ ㄧㄨㄥ ㄩㄥˇ ㄌㄩˋ ㄅㄛˊ ㄍㄨㄥ ㄋㄩˇ ㄑㄩㄢˊ ㄩㄢˊ ㄨㄟˋ ㄕˋ ㄌㄧㄡˊ ㄧㄡˇ".replace("ㄧㄨㄥ ", "").split())) == "zhong shan xiong yong lü bo gong nü quan yuan wei shi liu you"
print(len(R), "characters,", len(W), "words,", len(Y), "syllables;", " ".join(R[c] for c in "樂華夜市永和綠島基隆屈臣氏"), W.get("音樂"), W.get("銀行"))

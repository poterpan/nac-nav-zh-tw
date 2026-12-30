#!/usr/bin/env python3
"""words.py MCBOPOMOFO_DATA OUT.js : words and characters with their readings for the zhuyin keyboard, from McBopomofo's
open word list (MIT, see McBopomofo-LICENSE.txt), most frequent first."""
import collections, pathlib, sys
D, O = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
occ = {}
for l in open(D / "phrase.occ", encoding="utf8"):
    p = l.split()
    if len(p) >= 2 and p[1].isdigit(): occ[p[0]] = int(p[1])
main = {}                                                   # the usual reading of a character that has several
for l in open(D / "heterophony1.list", encoding="utf8"):
    p = l.split()
    if len(p) >= 2: main[p[0]] = p[1]
read = collections.defaultdict(list); rows = {}
for l in open(D / "BPMFBase.txt", encoding="utf8"):
    p = l.split()
    if len(p) == 5 and p[4] == "big5" and "一" <= p[0] <= "鿿": read[p[0]].append(p[1])
for c, rr in read.items():
    for r in rr: rows[(c, r)] = occ.get(c, 0) * (1 if main.get(c, rr[0]) == r else .05) + (.5 if main.get(c, rr[0]) == r else .1)
for l in open(D / "BPMFMappings.txt", encoding="utf8"):
    p = l.split(); w = p[0] if p else ""
    if 2 <= len(w) <= 5 and len(p) == len(w) + 1 and occ.get(w, 0) >= 3: rows[(w, " ".join(p[1:]))] = occ[w]
extra = """基隆市 新北市 台北市 桃園市 新竹市 新竹縣 苗栗縣 台中市 彰化縣 南投縣 雲林縣 嘉義市 嘉義縣 台南市 高雄市 屏東縣 宜蘭縣 花蓮縣 台東縣 澎湖縣 金門縣 連江縣
中山北路 中山南路 中正路 中山路 民生路 民權路 民族路 忠孝路 仁愛路 信義路 和平路 復興路 建國路 成功路 中華路 文化路 光復路 自由路 三民路 大同路 公園路 北路 南路 東路 西路 一段 二段 三段 四段 五段 六段 七段 街 巷 弄 號 路 段
火車站 高鐵站 捷運站 停車場 加油站 交流道 休息站 服務區 醫院 機場 百貨 夜市 大學 國小 國中 高中 市政府 區公所 郵局 銀行 餐廳 飯店 便利商店""".split()
for w in extra:                                             # places: readings put together from the characters
    if len(w) > 1:
        r = " ".join(main.get(c, read[c][0]) for c in w); k = [x for x in rows if x[0] == w]
        for x in k or [(w, r)]: rows[x] = max(rows.get(x, 0), 400)
group = collections.defaultdict(list)
for (w, r), n in rows.items(): group[r[0]].append((-n, w, r))
with open(O, "w", encoding="utf8") as f:
    f.write(".pragma library\n// from McBopomofo (MIT licence, Copyright (c) 2011-2026 Mengjuei Hsieh et al.); most frequent first\nvar D = {\n")
    for k in sorted(group): f.write('"%s":"\\n%s\\n",\n' % (k, "\\n".join(f"{w} {r}" for _, w, r in sorted(group[k]))))
    f.write('"":""};\n')
print("words:", len(rows))

#define _GNU_SOURCE
/* Preloaded into NavigationApp: searching with Chinese text. No file of the unit is changed.
   1. The program starts a search only from the third letter on. In Chinese two signs are a whole word: its own timer is started for them too.
   2. The map's index holds a Chinese name as one word, so Chinese text finds only names that begin with it; the pinyin of a name is
      indexed by syllable or by word. A search for points of interest is therefore made three times: pinyin by syllable, pinyin in one
      word (of both only the names that really contain the typed text are kept), and as it was typed (names that begin with it,
      categories). The engine gives at most 100 names, the nearest: with two very common syllables a name can be missed.
   Build: ../build.sh */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dlfcn.h>
#include "zhpinyin.h"
#define WIDE 250
typedef unsigned short u16;
struct qs { int ref, size; unsigned alloc, offset; };                       /* Qt 5: QString, QList */
struct ql { int ref, alloc, begin, end; void *a[]; };
static const u16 *text_of(const struct qs *q) { return (const u16 *)((const char *)q + q->offset); }
static int han(u16 c) { return c >= 0x3400 && c <= 0x9fff; }
static int count(const struct qs *q) { int n = 0; for (int i = 0; i < q->size; i++) n += han(text_of(q)[i]); return n; }
static void *next(const char *name) { return dlsym(RTLD_NEXT, name); }

/* 1: the text field */
static void typed(const char *name, void **real, void *self, struct qs *const *text) {
    static void (*timer)(void *); int brief = (*text)->size >= 1 && (*text)->size <= 2 && count(*text) == (*text)->size;
    if (!*real) *real = next(name);
    ((void (*)(void *, struct qs *const *))*real)(self, text);
    if (!timer) timer = (void (*)(void *))dlsym(RTLD_DEFAULT, "_ZN30CFreeTextSearchPanelController16startSearchTimerEv");
    if (brief && timer) timer(self);
}
#define TYPED(f) void f(void *self, struct qs *const *text) { static void *real; typed(#f, &real, self, text); }
TYPED(_ZN30CFreeTextSearchPanelController25sltFuzzySearchTextChangedE7QString)
TYPED(_ZN30CFreeTextSearchPanelController24sltCitySearchTextChangedE7QString)

/* 2: the search (CFreeTextSearchController). Its fields: +0x1c number of the answer, +0x24 what is searched, +0x28 names per answer */
enum { POI = 2, POI_AND_CATEGORY = 6, DONE = 10 };
static struct { int stage; unsigned id; void *self; const struct qs *text, *cond; struct ql *kept; } S;     /* stage 1: pinyin by syllable, 2: in one word, 3: as typed, 4: shown */
static struct qs *copy(const u16 *t, int n) {
    struct qs *q = malloc(sizeof *q + 2 * n + 2); if (!q) abort();
    *q = (struct qs){1, n, (unsigned)n + 1, sizeof *q}; memcpy(q + 1, t, 2 * n); ((u16 *)(q + 1))[n] = 0; return q;
}
static void drop(struct qs *q) { if (q && __atomic_sub_fetch(&q->ref, 1, __ATOMIC_ACQ_REL) == 0) free(q); }
static struct qs *pinyin(const struct qs *q, int apart) {
    u16 out[512]; int n = 0; const u16 *t = text_of(q);
    for (int i = 0; i < q->size && n < 480;) {
        const u16 *w = WRD, *syl = 0; int len = 1; u16 one;
        for (; *w; w += 1 + 2 * *w) if (*w <= q->size - i && !memcmp(w + 1, t + i, 2 * *w)) { len = *w; syl = w + 1 + len; break; }
        if (!syl && t[i] >= 0x4e00 && t[i] < 0xa000 && (one = CHR[t[i] - 0x4e00])) syl = &one;
        if (syl) for (int k = 0; k < len; k++) { if (apart && n && out[n - 1] != ' ') out[n++] = ' '; for (const char *c = SYL[syl[k]]; *c; c++) out[n++] = (unsigned char)*c; }
        else if (han(t[i])) return 0;
        else { if (n && i && han(t[i - 1]) && t[i] != ' ') out[n++] = ' '; out[n++] = t[i]; }
        i += len;
    }
    while (n && out[n - 1] == ' ') n--;
    return copy(out, n);
}
static u16 same(u16 c) { return c == 0x81fa ? 0x53f0 : c >= 'a' && c <= 'z' ? c - 32 : c; }          /* 臺 = 台 */
static int contains(const struct qs *name, const struct qs *want) {                               /* every part between spaces */
    const u16 *a = text_of(name), *b = text_of(want);
    for (int i = 0; i < want->size;) {
        if (b[i] == ' ') { i++; continue; }
        int n = 0, at = 0, k = 0; while (i + n < want->size && b[i + n] != ' ') n++;
        for (; at + n <= name->size; at++) { for (k = 0; k < n && same(a[at + k]) == same(b[i + k]); k++) {} if (k == n) break; }
        if (at + n > name->size) return 0;
        i += n;
    }
    return 1;
}
static const struct qs *field(const void *poi, int at) { return *(const struct qs *const *)((const char *)poi + at); }      /* 0xc name, 0x10 address */
static int equal(const struct qs *a, const struct qs *b) { return a->size == b->size && !memcmp(text_of(a), text_of(b), 2 * a->size); }
static void release(struct ql *l) {
    void (*end)(struct ql **) = (void (*)(struct ql **))dlsym(RTLD_DEFAULT, "_ZN5QListIN21freetextsearchservice14freetextsearch12SPoisElementEED1Ev");
    if (l && end) end(&l);
}
static int listed(const void *poi) {
    for (int i = 0; S.kept && i < S.kept->end; i++) if (equal(field(poi, 0xc), field(S.kept->a[i], 0xc)) && equal(field(poi, 0x10), field(S.kept->a[i], 0x10))) return 1;
    return 0;
}
static int metres(const void *poi) { return *(const int *)((const char *)poi + 0x40); }
static int keep(struct ql *l, int all) {                  /* moves the fitting new names into S.kept, nearest first; the others stay */
    int k = l->begin, n = S.kept ? S.kept->end : 0;
    struct ql *q = realloc(S.kept, sizeof *q + (n + l->end - l->begin + 1) * sizeof(void *)); if (!q) return 0;
    if (!S.kept) *q = (struct ql){1, 0, 0, 0};
    S.kept = q; q->alloc = n + l->end - l->begin + 1;
    for (int i = l->begin; i < l->end; i++) {
        void *poi = l->a[i]; if ((!all && !contains(field(poi, 0xc), S.text)) || listed(poi)) { l->a[k++] = poi; continue; }
        int at = q->end++; for (; at && metres(q->a[at - 1]) > metres(poi); at--) q->a[at] = q->a[at - 1];
        q->a[at] = poi;
    }
    l->end = k; return q->end - n;
}
static void forget(void) { drop((struct qs *)S.text); drop((struct qs *)S.cond); release(S.kept); memset(&S, 0, sizeof S); }

#define REQ _ZN25CFreeTextSearchController10ftsRequestERK7QStringS2_
#define RES _ZN25CFreeTextSearchController16sltFTSResultPOIsEs5QListIN21freetextsearchservice14freetextsearch12SPoisElementEEbt
#define END _ZN25CFreeTextSearchController10sltFTSDoneEsj
#define STR2(x) #x
#define STR(x) STR2(x)
static int (*req)(void *, const struct qs *const *, const struct qs *const *);
static void (*res)(void *, short, struct ql **, int, u16);
static void (*fin)(void *, short, unsigned);                                 /* number, status */
static int send(void *self, const struct qs *text, int pinyin) {
    unsigned *what = (unsigned *)((char *)self + 0x24); u16 *page = (u16 *)((char *)self + 0x28), usual = *page;
    if (pinyin) { *what = POI; *page = WIDE; }
    int ok = req(self, &text, &S.cond); S.id = *(u16 *)((char *)self + 0x1c);
    *what = POI_AND_CATEGORY; *page = usual; return ok;
}
int REQ(void *self, const struct qs *const *text, const struct qs *const *cond) {
    if (!req) req = next(STR(REQ));
    forget(); struct qs *p;
    if (*(unsigned *)((char *)self + 0x24) != POI_AND_CATEGORY || (*cond)->size || count(*text) < 2 || !(p = pinyin(*text, 1))) return req(self, text, cond);
    S.stage = 1; S.self = self; S.text = copy(text_of(*text), (*text)->size); S.cond = copy(text_of(*cond), 0);
    int ok = send(self, p, 1); drop(p); return ok;
}
void RES(void *self, short id, struct ql **list, int more, u16 last) {
    if (!res) res = next(STR(RES));
    if (S.stage && S.self == self && (u16)id == S.id) {
        int n = (*list)->end - (*list)->begin, k = keep(*list, S.stage > 2);
        if (S.stage < 3) { fprintf(stderr, "\nZHSEARCH stage %d: %d of %d names fit\n", S.stage, k, n); return; }
        if (S.stage == 3) { S.stage = 4; res(self, id, &S.kept, more, last); return; }
    }
    res(self, id, list, more, last);
}
void END(void *self, short id, unsigned status) {
    struct qs *p;
    if (!fin) fin = next(STR(END));
    if (!res) res = next(STR(RES));
    if (S.stage && S.stage < 4 && S.self == self && (u16)id == S.id) {
        if (S.stage == 1 && status == DONE) { S.stage = 2; p = pinyin(S.text, 0); int ok = send(self, p, 1); drop(p); if (ok) return; }
        if (S.stage == 2 && status == DONE) { S.stage = 3; if (send(self, S.text, 0)) return; }
        if (status == DONE && S.kept && S.kept->end) { S.stage = 4; res(self, id, &S.kept, 0, 0); }
        else if (status != DONE) forget();
    }
    fin(self, id, status);
}

#define _GNU_SOURCE
/* The map engine knows Traditional Chinese ("zh-TW", in its own list), but GenKit, which sits between the factory
   navigation program and the engine, has no entry for it, so the program stays on its start value. GenKit's tables have a
   fixed size; one entry, Afrikaans, belongs to no menu language of the unit. Preloaded into GenKit, this turns that entry into
   Chinese (four pointers in its data, before the tables are read): afr/ZAF then means "zh-TW". Every menu language keeps its own.
   The file on disk is not touched.
   Voice: NavigationApp has no entry for the Chinese menus either and stays on French sentences, read by the English voice.
   Preloaded into it too, this gives it "en-EN" for "OVIP_zh-ZH" (English sentences, English voice) and leaves a mark
   (MARK); while the mark is there GenKit takes the program's eng/GBR as afr/ZAF, that is, as zh-TW.
   Build: ../build.sh */
#include <stdio.h>
#include <string.h>
#include <link.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#define RUN "/run/nac-nav-zh-tw"
#define MARK RUN "/names/on"                    /* zh.sh makes the folder for the user the two programs run as */
static int one(struct dl_phdr_info *i, size_t z, void *d) {
    (void)z; (void)d; const ElfW(Phdr) *x = 0, *w = 0;
    for (int k = 0; k < i->dlpi_phnum; k++) { const ElfW(Phdr) *p = &i->dlpi_phdr[k]; if (p->p_type == PT_LOAD) { if (p->p_flags & PF_X) x = p; else if (p->p_flags & PF_W && !w) w = p; } }
    if (!x || !w) return 1;
    const char *a = (char *)i->dlpi_addr + x->p_vaddr, *e = a + x->p_filesz, **v = (const char **)(i->dlpi_addr + w->p_vaddr), *af = 0; int m = w->p_filesz / sizeof *v, n = 0, at = -1;
#define IS(q, t) ((q) >= a && (q) < e - sizeof t && !memcmp(q, t, sizeof t))
    for (int k = 0; k < m && at < 0; k++) if (IS(v[k], "af-ZA")) at = k;                 /* the list of locales; the other tables lie around it */
    int lo = at > 512 ? at - 512 : 0, hi = at + 512 < m ? at + 512 : m;
    for (int k = lo; at >= 0 && k + 1 < hi; k++) {
        if (IS(v[k], "afr") && IS(v[k + 1], "af")) { af = v[k + 1]; v[k + 1] = "zh"; n++; }
        else if (IS(v[k], "ZAF") && IS(v[k + 1], "ZA")) { v[k + 1] = "TW"; n++; }
    }
    for (int k = at; af && k < hi; k++) if (v[k] == af) { v[k] = "zh"; n++; }
    if (n == 3) { v[at] = "zh-TW"; n++; }
    fprintf(stderr, "ZHNAMES entries changed: %d\n", n);
    return 1;                       /* the program itself is the first; no library */
}
__attribute__((constructor)) static void start(void) {
    char n[64] = ""; FILE *f = fopen("/proc/self/cmdline", "r");
    if (f) { fread(n, 1, 63, f); fclose(f); }
    if (strstr(n, "GenKit")) dl_iterate_phdr(one, 0);
}

/* NavigationApp: static LocaleConfig::SetDefaultLocale(const QString &), CApplicationSettings::sltLanguageChanged(const QString &) */
struct qs { int ref, size; unsigned alloc, offset; unsigned short text[8]; };
static struct qs *const *english(struct qs *const *code) {
    static struct qs en = {-1, 5, 0, 16, {'e', 'n', '-', 'E', 'N'}}; static struct qs *const enp = &en;
    static const char zh[] = "OVIP_zh-ZH"; const struct qs *q = *code; int same = q->size == 10;
    const unsigned short *t = (const unsigned short *)((const char *)q + q->offset);
    for (int i = 0; same && i < 10; i++) same = t[i] == zh[i];
    if (!same) { unlink(MARK); return code; }
    mkdir(RUN, 0755); mkdir(RUN "/names", 0755); close(open(MARK, O_CREAT | O_WRONLY | O_CLOEXEC, 0644)); return &enp;
}
void _ZN12LocaleConfig16SetDefaultLocaleERK7QString(struct qs *const *code) {
    static void (*real)(struct qs *const *);
    if (!real) real = (void (*)(struct qs *const *))dlsym(RTLD_NEXT, "_ZN12LocaleConfig16SetDefaultLocaleERK7QString");
    real(english(code));
}
void _ZN20CApplicationSettings18sltLanguageChangedERK7QString(void *self, struct qs *const *code) {
    static void (*real)(void *, struct qs *const *);
    if (!real) real = (void (*)(void *, struct qs *const *))dlsym(RTLD_NEXT, "_ZN20CApplicationSettings18sltLanguageChangedERK7QString");
    code = english(code); real(self, code);
}
/* GenKit: the words of a call from the bus */
void g_dbus_gvariant_to_gvalue(void *variant, void *value) {
    static void (*real)(void *, void *); static const char *(*get)(void *); static void (*set)(void *, const char *);
    if (!real) {
        get = (const char *(*)(void *))dlsym(RTLD_DEFAULT, "g_value_get_string"); set = (void (*)(void *, const char *))dlsym(RTLD_DEFAULT, "g_value_set_string");
        real = (void (*)(void *, void *))dlsym(RTLD_NEXT, "g_dbus_gvariant_to_gvalue");
    }
    real(variant, value);
    if (*(unsigned long *)value != 16 << 2 || access(MARK, F_OK)) return;                /* G_TYPE_STRING */
    const char *w = get(value);
    if (w && !strcmp(w, "eng")) set(value, "afr"); else if (w && !strcmp(w, "GBR")) set(value, "ZAF");
}

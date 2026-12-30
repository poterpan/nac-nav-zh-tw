#define _GNU_SOURCE
/* The map engine knows Traditional Chinese ("zh-TW", in its own list), but GenKit, which sits between the factory
   navigation program and the engine, has no entry for it, so the program stays on its start value fra/FRA. Preloaded into
   GenKit, this changes that one entry of its tables (three words) in memory, before the table is built: fra/FRA then means "zh-TW".
   The file on disk is not touched.
   Voice: NavigationApp has no entry for the Chinese menus either and stays on French sentences, read by the English voice.
   Preloaded into it too, this gives it "en-EN" for "OVIP_zh-ZH" (English sentences, English voice) and leaves a mark
   (MARK); while the mark is there GenKit takes the program's eng/GBR as fra/FRA, that is, as zh-TW.
   Build: ../build.sh */
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <link.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#define RUN "/run/nac-nav-zh-tw"
#define MARK RUN "/names/on"                    /* zh.sh makes the folder for the user the two programs run as */
static int one(struct dl_phdr_info *i, size_t z, void *d) {
    (void)z; (void)d;
    for (int k = 0; k < i->dlpi_phnum; k++) {
        const ElfW(Phdr) *p = &i->dlpi_phdr[k];
        if (p->p_type != PT_LOAD || !(p->p_flags & PF_X)) continue;
        char *a = (char *)i->dlpi_addr + p->p_vaddr, *e = a + p->p_filesz, *c = memmem(a, e - a, "\0fr-FR", 7); int n = 0;
        if (!c) continue;
        static const char w[3][2][8] = {{"fr-FR", "zh-TW"}, {"fr", "zh"}, {"FR", "TW"}};      /* one table, close together */
        char *page = (char *)((unsigned long)c & ~4095ul); size_t len = 3 * 4096;
        if (mprotect(page, len, PROT_READ | PROT_WRITE | PROT_EXEC)) continue;
        for (int j = 0; j < 3; j++) {
            size_t l = strlen(w[j][0]); char k[10] = ""; memcpy(k + 1, w[j][0], l + 1);
            char *q = memmem(c, 1024, k, l + 2); if (q) { memcpy(q + 1, w[j][1], l); n++; }
        }
        mprotect(page, len, PROT_READ | PROT_EXEC);
        fprintf(stderr, "ZHNAMES entries changed: %d\n", n);
    }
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
    if (w && !strcmp(w, "eng")) set(value, "fra"); else if (w && !strcmp(w, "GBR")) set(value, "FRA");
}

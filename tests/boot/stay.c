/* stands in for GenKit, NavigationApp and HMIInternalApplication in the start test: says which of our libraries it was started with,
   stays, or (file /mnt/oip_rw_data/crash) ends with a crash when it has them */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
int main(int c, char **v) {
    (void)c; char l[512], had[64] = ""; FILE *f = fopen("/proc/self/maps", "r"), *k = fopen("/dev/kmsg", "w"); const char *n = strrchr(v[0], '/') + 1;
    while (fgets(l, sizeof l, f)) { if (strstr(l, "zhnames.so") && !strstr(had, "zhnames")) strcat(had, " zhnames"); if (strstr(l, "zhsearch.so") && !strstr(had, "zhsearch")) strcat(had, " zhsearch"); }
    fprintf(k, "LAB %s started with:%s (user %d)\n", n, had[0] ? had : " nothing", getuid()); fclose(k);
    if (had[0] && !strcmp(n, "GenKit") && !access("/mnt/oip_rw_data/crash", F_OK)) abort();
    for (;;) pause();
}

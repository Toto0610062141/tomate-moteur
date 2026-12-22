/* aide.c — tampon mutable adressé par octets pour le moteur TOM.
 * Côté TOM : `extern type Tampon` correspond ici à `struct tom_opaque_Tampon *`.
 * Toutes les fonctions ci-dessous sont appelées depuis des blocs `unsafe:`.
 */
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

struct tom_opaque_Tampon {
    unsigned char *p;
    int64_t n;
};

struct tom_opaque_Tampon *tampon_allouer(int64_t n) {
    struct tom_opaque_Tampon *t = (struct tom_opaque_Tampon *)malloc(sizeof(*t));
    if (!t) return NULL;
    t->n = n;
    t->p = (unsigned char *)malloc((size_t)(n > 0 ? n : 1));
    if (!t->p) { free(t); return NULL; }
    return t;
}

struct tom_opaque_Tampon *tampon_reallouer(struct tom_opaque_Tampon *t, int64_t n) {
    if (!t) return tampon_allouer(n);
    t->p = (unsigned char *)realloc(t->p, (size_t)(n > 0 ? n : 1));
    t->n = n;
    return t;
}

void tampon_liberer(struct tom_opaque_Tampon *t) {
    if (!t) return;
    free(t->p);
    free(t);
}

int64_t tampon_raz(struct tom_opaque_Tampon *t, int64_t off, int64_t n) {
    if (!t || !t->p || off < 0 || n <= 0) return 0;
    if (off + n > t->n) n = t->n - off;
    memset(t->p + off, 0, (size_t)n);
    return 0;
}

uint64_t tampon_lire_u64(struct tom_opaque_Tampon *t, int64_t off) {
    uint64_t v = 0;
    if (t && t->p && off >= 0 && off + 8 <= t->n) memcpy(&v, t->p + off, 8);
    return v;
}

int64_t tampon_ecrire_u64(struct tom_opaque_Tampon *t, int64_t off, uint64_t v) {
    if (!t || !t->p || off < 0 || off + 8 > t->n) return -1;
    memcpy(t->p + off, &v, 8);
    return 0;
}

int64_t tampon_lire_i64(struct tom_opaque_Tampon *t, int64_t off) {
    int64_t v = 0;
    if (t && t->p && off >= 0 && off + 8 <= t->n) memcpy(&v, t->p + off, 8);
    return v;
}

int64_t tampon_ecrire_i64(struct tom_opaque_Tampon *t, int64_t off, int64_t v) {
    if (!t || !t->p || off < 0 || off + 8 > t->n) return -1;
    memcpy(t->p + off, &v, 8);
    return 0;
}

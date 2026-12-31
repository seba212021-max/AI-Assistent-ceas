#include <zlib.h>
/* inflateInit2 și deflateInit2 sunt macrouri, pe care Swift nu le vede */
static inline int cz_inflate(z_streamp s) { return inflateInit2(s, -15); }
static inline int cz_deflate(z_streamp s, int nivel) { return deflateInit2(s, nivel, Z_DEFLATED, -15, 9, Z_DEFAULT_STRATEGY); }

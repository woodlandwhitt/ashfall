// Solid voxels of a triangle soup: rays along +x through every (y, z) cell centre, each crossing counted +1 or -1 by
// which way its triangle faces; a cell is solid where the running count is not zero (overlapping closed parts union).
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef struct { double x; int s; } Hit;
static int cmp(const void* a, const void* b) { double d = ((Hit*)a)->x - ((Hit*)b)->x; return d < 0 ? -1 : d > 0; }
void voxelize(int nt, const double* T, double ox, double oy, double oz, double h, int nx, int ny, int nz, unsigned char* out) {
    memset(out, 0, (size_t)nx * ny * nz);
    // per-triangle y/z bounds
    double* bb = malloc(sizeof(double) * 4 * nt);
    for (int t = 0; t < nt; t++) {
        const double* p = T + t * 9;
        double y0 = fmin(p[1], fmin(p[4], p[7])), y1 = fmax(p[1], fmax(p[4], p[7]));
        double z0 = fmin(p[2], fmin(p[5], p[8])), z1 = fmax(p[2], fmax(p[5], p[8]));
        bb[t*4] = y0; bb[t*4+1] = y1; bb[t*4+2] = z0; bb[t*4+3] = z1;
    }
    Hit* hits = malloc(sizeof(Hit) * 4096);
    for (int j = 0; j < ny; j++) {
        double y = oy + (j + 0.5) * h + 1.234e-7;
        for (int k = 0; k < nz; k++) {
            double z = oz + (k + 0.5) * h + 2.345e-7;
            int nh = 0;
            for (int t = 0; t < nt; t++) {
                if (y < bb[t*4] || y > bb[t*4+1] || z < bb[t*4+2] || z > bb[t*4+3]) continue;
                const double* a = T + t*9; const double* b = a + 3; const double* c = a + 6;
                // barycentric in the y-z plane
                double d = (b[1]-a[1])*(c[2]-a[2]) - (c[1]-a[1])*(b[2]-a[2]);
                if (fabs(d) < 1e-14) continue;
                double u = ((y-a[1])*(c[2]-a[2]) - (c[1]-a[1])*(z-a[2])) / d;
                double v = ((b[1]-a[1])*(z-a[2]) - (y-a[1])*(b[2]-a[2])) / d;
                if (u < 0 || v < 0 || u + v > 1) continue;
                double x = a[0] + u*(b[0]-a[0]) + v*(c[0]-a[0]);
                if (nh < 4096) { hits[nh].x = x; hits[nh].s = d > 0 ? 1 : -1; nh++; }
            }
            if (!nh) continue;
            qsort(hits, nh, sizeof(Hit), cmp);
            int cnt = 0, hi = 0;
            for (int i = 0; i < nx; i++) {
                double x = ox + (i + 0.5) * h;
                while (hi < nh && hits[hi].x < x) { cnt += hits[hi].s; hi++; }
                if (cnt != 0) out[((size_t)i * ny + j) * nz + k] = 1;
            }
        }
    }
    free(hits); free(bb);
}

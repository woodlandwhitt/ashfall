// z-buffered flat-shaded triangles: P (n x 3 x 3: screen x, screen y, depth), C (n x 3 bytes)
#include <math.h>
void raster(int n, const double* P, const unsigned char* C, int W, int H, unsigned char* img, double* zb) {
    for (int t = 0; t < n; t++) {
        const double* a = P + t * 9; const double* b = a + 3; const double* c = a + 6;
        if (a[2] <= 0 || b[2] <= 0 || c[2] <= 0) continue;
        int x0 = (int)floor(fmin(a[0], fmin(b[0], c[0]))), x1 = (int)ceil(fmax(a[0], fmax(b[0], c[0])));
        int y0 = (int)floor(fmin(a[1], fmin(b[1], c[1]))), y1 = (int)ceil(fmax(a[1], fmax(b[1], c[1])));
        if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 >= W) x1 = W - 1; if (y1 >= H) y1 = H - 1;
        double d = (b[0]-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(b[1]-a[1]);
        if (fabs(d) < 1e-12) continue;
        for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
            double px = x + 0.5, py = y + 0.5;
            double u = ((px-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(py-a[1])) / d;
            double v = ((b[0]-a[0])*(py-a[1]) - (px-a[0])*(b[1]-a[1])) / d;
            if (u < 0 || v < 0 || u + v > 1) continue;
            double z = a[2] + u*(b[2]-a[2]) + v*(c[2]-a[2]);
            int k = y * W + x;
            if (z < zb[k]) { zb[k] = z; img[k*3] = C[t*3]; img[k*3+1] = C[t*3+1]; img[k*3+2] = C[t*3+2]; }
        }
    }
}

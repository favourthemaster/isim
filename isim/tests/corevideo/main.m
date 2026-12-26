// CoreVideo CVMetalTextureCache + Metal library-data self-test: creates the cache over the CPU Metal device, maps a
// BGRA CVPixelBuffer (with its padded row stride) into a Metal texture and checks the pixels, checks invalid
// plane/size/format errors and Flush/release, rejects an unknown Apple-compiled MTLB with MTLLibraryErrorUnsupported
// and a SHA-256 digest, and keeps isim's source-backed ISIMMETALLIB compiling unchanged.
#import <Foundation/Foundation.h>
#import <CoreVideo/CoreVideo.h>
#import <Metal/Metal.h>
#include <string.h>

static int failures, checks;
#define CHECK(cond) do { \
    checks++; \
    if (cond) { printf("PASS  %s\n", #cond); } \
    else { failures++; printf("FAIL  %s\n", #cond); } \
    fflush(stdout); \
} while (0)

static dispatch_data_t data_of(const void *bytes, size_t n) {
    return dispatch_data_create(bytes, n, dispatch_get_main_queue(), ^{});
}

int main(void) {
    @autoreleasepool {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        CHECK(device != nil);

        const size_t W = 5, H = 3;
        CVPixelBufferRef pb = NULL;
        CVReturn r = CVPixelBufferCreate(kCFAllocatorDefault, W, H, kCVPixelFormatType_32BGRA, NULL, &pb);
        CHECK(r == kCVReturnSuccess && pb != NULL);
        CVPixelBufferLockBaseAddress(pb, 0);
        uint8_t *base = CVPixelBufferGetBaseAddress(pb);
        size_t bpr = CVPixelBufferGetBytesPerRow(pb);
        for (size_t y = 0; y < H; y++) for (size_t x = 0; x < W; x++) {
            uint8_t *p = base + y * bpr + x * 4;
            p[0] = (uint8_t)(x * 30 + 1); p[1] = (uint8_t)(y * 70 + 2); p[2] = (uint8_t)(x + y + 3); p[3] = 255;
        }
        CVPixelBufferUnlockBaseAddress(pb, 0);
        CHECK(CVPixelBufferGetWidth(pb) == W && CVPixelBufferGetHeight(pb) == H && bpr >= W * 4);

        CVMetalTextureCacheRef cache = NULL;
        r = CVMetalTextureCacheCreate(kCFAllocatorDefault, NULL, device, NULL, &cache);
        CHECK(r == kCVReturnSuccess && cache != NULL);
        CHECK(CFGetTypeID(cache) == CVMetalTextureCacheGetTypeID());
        CVMetalTextureCacheRef badCache = (CVMetalTextureCacheRef)0x1;
        CHECK(CVMetalTextureCacheCreate(NULL, NULL, nil, NULL, &badCache) == kCVReturnInvalidArgument && badCache == NULL);

        CVMetalTextureRef tex = NULL;
        r = CVMetalTextureCacheCreateTextureFromImage(kCFAllocatorDefault, cache, pb, NULL,
                                                       MTLPixelFormatBGRA8Unorm, W, H, 0, &tex);
        CHECK(r == kCVReturnSuccess && tex != NULL);
        CHECK(CFGetTypeID(tex) == CVMetalTextureGetTypeID());
        id<MTLTexture> mt = CVMetalTextureGetTexture(tex);
        CHECK(mt != nil);
        CHECK(mt.width == W && mt.height == H && mt.pixelFormat == MTLPixelFormatBGRA8Unorm);
        uint8_t out[5 * 3 * 4]; memset(out, 0, sizeof out);
        [mt getBytes:out bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
        int match = 1;
        for (size_t y = 0; y < H; y++) for (size_t x = 0; x < W; x++) {
            const uint8_t *a = base + y * bpr + x * 4, *b = out + (y * W + x) * 4;
            if (a[0] != b[0] || a[1] != b[1] || a[2] != b[2] || a[3] != b[3]) match = 0;
        }
        CHECK(match);

        CVMetalTextureRef bad = NULL;
        CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pb, NULL, MTLPixelFormatBGRA8Unorm, W, H, 1, &bad) == kCVReturnInvalidArgument && bad == NULL);
        CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pb, NULL, MTLPixelFormatBGRA8Unorm, W + 1, H, 0, &bad) == kCVReturnInvalidSize && bad == NULL);
        CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pb, NULL, MTLPixelFormatInvalid, W, H, 0, &bad) == kCVReturnInvalidPixelFormat && bad == NULL);

        // Flush drops cache references but a texture already handed out stays valid until released
        CVMetalTextureCacheFlush(cache, 0);
        uint8_t again[5 * 3 * 4]; memset(again, 0, sizeof again);
        [mt getBytes:again bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
        CHECK(memcmp(again, out, sizeof out) == 0);
        CVBufferRelease((CVBufferRef)tex);
        CVPixelBufferRelease(pb);
        CFRelease(cache);

        // Unknown Apple-compiled MTLB: unsupported error with the digest, never a fake/blank library
        uint8_t unknown_mtlb[16] = { 'M', 'T', 'L', 'B', 1, 0, 0, 0, 9, 8, 7, 6, 5, 4, 3, 2 };
        NSError *error = nil;
        id<MTLLibrary> unknown = [device newLibraryWithData:data_of(unknown_mtlb, sizeof unknown_mtlb) error:&error];
        BOOL unsupported = unknown == nil && [error.domain isEqualToString:MTLLibraryErrorDomain]
            && error.code == MTLLibraryErrorUnsupported
            && [error.localizedDescription rangeOfString:@"SHA-256"].location != NSNotFound;
        CHECK(unsupported);

        uint8_t junk[4] = { 1, 2, 3, 4 };
        error = nil;
        id<MTLLibrary> notLib = [device newLibraryWithData:data_of(junk, sizeof junk) error:&error];
        CHECK(notLib == nil && error != nil);

        // isim's own source-backed ISIMMETALLIB is still compiled by the runtime compiler
        const char *metal = "ISIMMETALLIB 1\n#include <metal_stdlib>\nusing namespace metal;\n"
                            "kernel void add_one(device float *v [[buffer(0)]], uint i [[thread_position_in_grid]]) { v[i] += 1.0; }\n";
        error = nil;
        id<MTLLibrary> srcLib = [device newLibraryWithData:data_of(metal, strlen(metal)) error:&error];
        id<MTLFunction> fn = [srcLib newFunctionWithName:@"add_one"];
        CHECK(srcLib != nil && fn != nil);

        printf("CoreVideo test: %d/%d passed\n", checks - failures, checks);
    }
    return failures;
}

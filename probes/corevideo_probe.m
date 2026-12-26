#import <Foundation/Foundation.h>
#import <CoreVideo/CoreVideo.h>
#import <Metal/Metal.h>
#include <string.h>

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"PASS: " __VA_ARGS__); } } while (0)

int main(void) {
    @autoreleasepool {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        CHECK(device != nil, "Metal device exists");
        const size_t W = 5, H = 3;
        CVPixelBufferRef pb = NULL;
        CVReturn r = CVPixelBufferCreate(kCFAllocatorDefault, W, H, kCVPixelFormatType_32BGRA, NULL, &pb);
        CHECK(r == kCVReturnSuccess && pb != NULL, "CVPixelBufferCreate 32BGRA 5x3 (%d)", r);
        CVPixelBufferLockBaseAddress(pb, 0);
        uint8_t *base = CVPixelBufferGetBaseAddress(pb);
        size_t bpr = CVPixelBufferGetBytesPerRow(pb);
        for (size_t y = 0; y < H; y++) for (size_t x = 0; x < W; x++) {
            uint8_t *p = base + y * bpr + x * 4;
            p[0] = (uint8_t)(x * 30 + 1); p[1] = (uint8_t)(y * 70 + 2); p[2] = (uint8_t)(x + y + 3); p[3] = 255;
        }
        CVPixelBufferUnlockBaseAddress(pb, 0);

        CVMetalTextureCacheRef cache = NULL;
        r = CVMetalTextureCacheCreate(kCFAllocatorDefault, NULL, device, NULL, &cache);
        CHECK(r == kCVReturnSuccess && cache != NULL, "CVMetalTextureCacheCreate (%d)", r);
        CHECK(CFGetTypeID(cache) == CVMetalTextureCacheGetTypeID(), "cache CF type id %lu", (unsigned long)CFGetTypeID(cache));
        CVMetalTextureCacheRef badCache = (CVMetalTextureCacheRef)0x1;
        CHECK(CVMetalTextureCacheCreate(NULL, NULL, nil, NULL, &badCache) == kCVReturnInvalidArgument && badCache == NULL, "cache create rejects nil device");

        CVMetalTextureRef tex = NULL;
        r = CVMetalTextureCacheCreateTextureFromImage(kCFAllocatorDefault, cache, pb, NULL, MTLPixelFormatBGRA8Unorm, W, H, 0, &tex);
        CHECK(r == kCVReturnSuccess && tex != NULL, "create Metal texture from BGRA pixel buffer (%d)", r);
        CHECK(CFGetTypeID(tex) == CVMetalTextureGetTypeID(), "texture CF type id %lu", (unsigned long)CFGetTypeID(tex));
        id<MTLTexture> mt = CVMetalTextureGetTexture(tex);
        CHECK(mt != nil, "CVMetalTextureGetTexture");
        if (mt) {
            CHECK(mt.width == W && mt.height == H && mt.pixelFormat == MTLPixelFormatBGRA8Unorm, "texture metadata %lux%lu fmt=%lu", (unsigned long)mt.width, (unsigned long)mt.height, (unsigned long)mt.pixelFormat);
            uint8_t out[5 * 3 * 4]; memset(out, 0, sizeof out);
            [mt getBytes:out bytesPerRow:W * 4 fromRegion:MTLRegionMake2D(0, 0, W, H) mipmapLevel:0];
            int match = 1;
            for (size_t y = 0; y < H; y++) for (size_t x = 0; x < W; x++) {
                const uint8_t *a = base + y * bpr + x * 4, *b = out + (y * W + x) * 4;
                if (a[0] != b[0] || a[1] != b[1] || a[2] != b[2] || a[3] != b[3]) match = 0;
            }
            CHECK(match, "Metal texture pixels match the pixel buffer (stride %lu -> %u)", (unsigned long)bpr, (unsigned)(W * 4));
        }
        CVMetalTextureRef bad = NULL;
        CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pb, NULL, MTLPixelFormatBGRA8Unorm, W, H, 1, &bad) == kCVReturnInvalidArgument && bad == NULL, "rejects BGRA plane 1");
        CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pb, NULL, MTLPixelFormatBGRA8Unorm, W + 1, H, 0, &bad) == kCVReturnInvalidSize, "rejects oversized dimensions");
        CHECK(CVMetalTextureCacheCreateTextureFromImage(NULL, cache, pb, NULL, MTLPixelFormatInvalid, W, H, 0, &bad) == kCVReturnInvalidPixelFormat && bad == NULL, "rejects invalid Metal pixel format");
        CVMetalTextureCacheFlush(cache, 0);
        CVBufferRelease((CVBufferRef)tex);
        CVPixelBufferRelease(pb);
        CFRelease(cache);
        NSLog(@"corevideo probe: %d failure(s)", failures);
    }
    return failures ? 1 : 0;
}

/* isim CoreVideo: CVMetalTextureCache over isim's memory-backed CVPixelBuffers and CPU Metal textures.
 * Adapted: a texture is a real Metal texture holding a copy of the requested pixel buffer plane; the cache tracks
 * live textures weakly and Flush drops those references (textures already handed out stay valid until released). */
#import <CoreVideo/CVMetalTextureCache.h>
#import <CoreVideo/CVPixelBuffer.h>
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <string.h>

/* CVMetalTextureRef objects are Objective-C objects in isim, while CVPixelBufferRef is a Swift CVBuffer. CoreVideo's
 * shared CVBufferRetain/Release functions are defined here so they can release whichever kind of object they are
 * given; pixel buffers are forwarded to the Swift overlay helpers. */
extern void *isim_swift_cvbuffer_retain(void *b);
extern void isim_swift_cvbuffer_release(void *b);
static pthread_mutex_t metal_wrappers_lock = PTHREAD_MUTEX_INITIALIZER;
static void *metal_wrappers[128];     /* live CVMetalTextureRef pointers (checked without dereferencing) */
static int wrapper_registered(void *p) {
    int found = 0;
    pthread_mutex_lock(&metal_wrappers_lock);
    for (size_t i = 0; i < sizeof metal_wrappers / sizeof *metal_wrappers; i++) if (metal_wrappers[i] == p) { found = 1; break; }
    pthread_mutex_unlock(&metal_wrappers_lock);
    return found;
}
static void wrapper_register(void *p) {
    pthread_mutex_lock(&metal_wrappers_lock);
    for (size_t i = 0; i < sizeof metal_wrappers / sizeof *metal_wrappers; i++) if (!metal_wrappers[i]) { metal_wrappers[i] = p; break; }
    pthread_mutex_unlock(&metal_wrappers_lock);
}
static void wrapper_unregister(void *p) {
    pthread_mutex_lock(&metal_wrappers_lock);
    for (size_t i = 0; i < sizeof metal_wrappers / sizeof *metal_wrappers; i++) if (metal_wrappers[i] == p) { metal_wrappers[i] = NULL; break; }
    pthread_mutex_unlock(&metal_wrappers_lock);
}
CVBufferRef CVBufferRetain(CVBufferRef buffer) {
    if (!buffer) return NULL;
    if (wrapper_registered((void *)buffer)) return (CVBufferRef)CFRetain((CFTypeRef)buffer);
    return (CVBufferRef)isim_swift_cvbuffer_retain((void *)buffer);
}
void CVBufferRelease(CVBufferRef buffer) {
    if (!buffer) return;
    if (wrapper_registered((void *)buffer)) { CFRelease((CFTypeRef)buffer); return; }
    isim_swift_cvbuffer_release((void *)buffer);
}

enum {
    ISIM_CV_METAL_TEXTURE_CACHE_TYPE_ID = 0x43564D43,   // 'CVMC'
    ISIM_CV_METAL_TEXTURE_TYPE_ID = 0x43564D54,         // 'CVMT'
};

@interface ISIMCVMetalTextureCache : NSObject
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, copy) NSDictionary *cacheAttributes;
@property (nonatomic, copy) NSDictionary *textureAttributes;
@property (nonatomic, strong) NSHashTable *liveTextures;
- (CFTypeID)_isimCFTypeID;
@end

@implementation ISIMCVMetalTextureCache
- (instancetype)init {
    if (!(self = [super init])) return nil;
    _liveTextures = [NSHashTable weakObjectsHashTable];
    return self;
}
- (CFTypeID)_isimCFTypeID { return ISIM_CV_METAL_TEXTURE_CACHE_TYPE_ID; }
@end

@interface ISIMCVMetalTexture : NSObject
@property (nonatomic, strong) id<MTLTexture> texture;
@property (nonatomic, assign) CVPixelBufferRef pixelBuffer;
@property (nonatomic, assign) BOOL flipped;
- (instancetype)initWithTexture:(id<MTLTexture>)texture pixelBuffer:(CVPixelBufferRef)pixelBuffer;
- (CFTypeID)_isimCFTypeID;
@end

@implementation ISIMCVMetalTexture
- (instancetype)initWithTexture:(id<MTLTexture>)texture pixelBuffer:(CVPixelBufferRef)pixelBuffer {
    if (!(self = [super init])) return nil;
    _texture = texture;
    _pixelBuffer = pixelBuffer ? CVPixelBufferRetain(pixelBuffer) : NULL;
    wrapper_register((__bridge void *)self);
    return self;
}
- (void)dealloc {
    wrapper_unregister((__bridge void *)self);
    if (_pixelBuffer) CVPixelBufferRelease(_pixelBuffer);
}
- (CFTypeID)_isimCFTypeID { return ISIM_CV_METAL_TEXTURE_TYPE_ID; }
@end

static size_t bytes_per_pixel(MTLPixelFormat format) {
    switch ((NSUInteger)format) {
    case MTLPixelFormatA8Unorm:
    case MTLPixelFormatR8Unorm:
    case MTLPixelFormatR8Unorm_sRGB:
    case MTLPixelFormatR8Snorm:
    case MTLPixelFormatR8Uint:
    case MTLPixelFormatR8Sint:
        return 1;
    case MTLPixelFormatR16Unorm:
    case MTLPixelFormatR16Snorm:
    case MTLPixelFormatR16Uint:
    case MTLPixelFormatR16Sint:
    case MTLPixelFormatR16Float:
    case MTLPixelFormatRG8Unorm:
    case MTLPixelFormatRG8Unorm_sRGB:
    case MTLPixelFormatRG8Snorm:
    case MTLPixelFormatRG8Uint:
    case MTLPixelFormatRG8Sint:
        return 2;
    case MTLPixelFormatR32Uint:
    case MTLPixelFormatR32Sint:
    case MTLPixelFormatR32Float:
    case MTLPixelFormatRGBA8Unorm:
    case MTLPixelFormatRGBA8Unorm_sRGB:
    case MTLPixelFormatRGBA8Snorm:
    case MTLPixelFormatRGBA8Uint:
    case MTLPixelFormatRGBA8Sint:
    case MTLPixelFormatBGRA8Unorm:
    case MTLPixelFormatBGRA8Unorm_sRGB:
    case MTLPixelFormatRGB10A2Unorm:
    case MTLPixelFormatRGB10A2Uint:
    case MTLPixelFormatBGR10A2Unorm:
        return 4;
    case MTLPixelFormatRGBA16Unorm:
    case MTLPixelFormatRGBA16Snorm:
    case MTLPixelFormatRGBA16Uint:
    case MTLPixelFormatRGBA16Sint:
    case MTLPixelFormatRGBA16Float:
        return 8;
    case MTLPixelFormatRGBA32Uint:
    case MTLPixelFormatRGBA32Sint:
    case MTLPixelFormatRGBA32Float:
        return 16;
    default:
        return 0;
    }
}

static inline ISIMCVMetalTextureCache *cache_from_ref(CVMetalTextureCacheRef ref) {
    return (__bridge ISIMCVMetalTextureCache *)(void *)ref;
}
static inline ISIMCVMetalTexture *texture_from_ref(CVMetalTextureRef ref) {
    return (__bridge ISIMCVMetalTexture *)(void *)ref;
}

CFTypeID CVMetalTextureCacheGetTypeID(void) { return ISIM_CV_METAL_TEXTURE_CACHE_TYPE_ID; }
CFTypeID CVMetalTextureGetTypeID(void) { return ISIM_CV_METAL_TEXTURE_TYPE_ID; }

CVReturn CVMetalTextureCacheCreate(CFAllocatorRef allocator, CFDictionaryRef cacheAttributes, id<MTLDevice> metalDevice,
                                   CFDictionaryRef textureAttributes, CVMetalTextureCacheRef *cacheOut) {
    (void)allocator;
    if (!cacheOut) return kCVReturnInvalidArgument;
    *cacheOut = NULL;
    if (!metalDevice) return kCVReturnInvalidArgument;
    ISIMCVMetalTextureCache *cache = [ISIMCVMetalTextureCache new];
    cache.device = metalDevice;
    cache.cacheAttributes = cacheAttributes ? [NSDictionary dictionaryWithDictionary:(__bridge NSDictionary *)cacheAttributes] : @{};
    cache.textureAttributes = textureAttributes ? [NSDictionary dictionaryWithDictionary:(__bridge NSDictionary *)textureAttributes] : @{};
    *cacheOut = (CVMetalTextureCacheRef)(__bridge_retained void *)cache;
    return kCVReturnSuccess;
}

CVReturn CVMetalTextureCacheCreateTextureFromImage(CFAllocatorRef allocator, CVMetalTextureCacheRef textureCache,
                                                   CVImageBufferRef sourceImage, CFDictionaryRef textureAttributes,
                                                   MTLPixelFormat pixelFormat, size_t width, size_t height, size_t planeIndex,
                                                   CVMetalTextureRef *textureOut) {
    (void)allocator;
    (void)textureAttributes;
    if (!textureOut) return kCVReturnInvalidArgument;
    *textureOut = NULL;
    ISIMCVMetalTextureCache *cache = cache_from_ref(textureCache);
    if (!cache || !cache.device || !sourceImage) return kCVReturnInvalidArgument;
    CVPixelBufferRef pixelBuffer = (CVPixelBufferRef)sourceImage;
    if (width == 0 || height == 0) return kCVReturnInvalidSize;

    const void *base = NULL;
    size_t sourceWidth = 0, sourceHeight = 0, sourceBytesPerRow = 0;
    if (CVPixelBufferIsPlanar(pixelBuffer)) {
        size_t planes = CVPixelBufferGetPlaneCount(pixelBuffer);
        if (planeIndex >= planes) return kCVReturnInvalidArgument;
        sourceWidth = CVPixelBufferGetWidthOfPlane(pixelBuffer, planeIndex);
        sourceHeight = CVPixelBufferGetHeightOfPlane(pixelBuffer, planeIndex);
        sourceBytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, planeIndex);
        base = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, planeIndex);
    } else {
        if (planeIndex != 0) return kCVReturnInvalidArgument;
        sourceWidth = CVPixelBufferGetWidth(pixelBuffer);
        sourceHeight = CVPixelBufferGetHeight(pixelBuffer);
        sourceBytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer);
        base = CVPixelBufferGetBaseAddress(pixelBuffer);
    }
    if (!base) return kCVReturnInvalidArgument;
    if (width > sourceWidth || height > sourceHeight) return kCVReturnInvalidSize;
    size_t bpp = bytes_per_pixel(pixelFormat);
    if (bpp == 0) return kCVReturnInvalidPixelFormat;
    if (sourceBytesPerRow < width * bpp) return kCVReturnInvalidSize;

    MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:pixelFormat
                                                                                           width:width
                                                                                          height:height
                                                                                       mipmapped:NO];
    descriptor.usage = MTLTextureUsageShaderRead;
    descriptor.storageMode = MTLStorageModeShared;
    id<MTLTexture> texture = [cache.device newTextureWithDescriptor:descriptor];
    if (!texture) return kCVReturnAllocationFailed;
    [texture replaceRegion:MTLRegionMake2D(0, 0, width, height)
               mipmapLevel:0
                 withBytes:base
               bytesPerRow:sourceBytesPerRow];

    ISIMCVMetalTexture *wrapper = [[ISIMCVMetalTexture alloc] initWithTexture:texture pixelBuffer:pixelBuffer];
    [cache.liveTextures addObject:wrapper];
    *textureOut = (CVMetalTextureRef)(__bridge_retained void *)wrapper;
    return kCVReturnSuccess;
}

void CVMetalTextureCacheFlush(CVMetalTextureCacheRef textureCache, CVOptionFlags options) {
    (void)options;
    ISIMCVMetalTextureCache *cache = cache_from_ref(textureCache);
    if (!cache) return;
    [cache.liveTextures removeAllObjects];
}

id<MTLTexture> CVMetalTextureGetTexture(CVMetalTextureRef image) {
    ISIMCVMetalTexture *wrapper = texture_from_ref(image);
    return wrapper ? wrapper.texture : nil;
}

bool CVMetalTextureIsFlipped(CVMetalTextureRef image) {
    ISIMCVMetalTexture *wrapper = texture_from_ref(image);
    return wrapper ? wrapper.flipped : false;
}

void CVMetalTextureGetCleanTexCoords(CVMetalTextureRef image, float lowerLeft[2], float lowerRight[2],
                                     float upperRight[2], float upperLeft[2]) {
    (void)image;
    if (lowerLeft) { lowerLeft[0] = 0.0f; lowerLeft[1] = 0.0f; }
    if (lowerRight) { lowerRight[0] = 1.0f; lowerRight[1] = 0.0f; }
    if (upperRight) { upperRight[0] = 1.0f; upperRight[1] = 1.0f; }
    if (upperLeft) { upperLeft[0] = 0.0f; upperLeft[1] = 1.0f; }
}

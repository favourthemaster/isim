#pragma once
#include <CoreVideo/CVBase.h>
#include <CoreVideo/CVReturn.h>
#include <CoreVideo/CVImageBuffer.h>
#if !defined(__swift__)
#include <Metal/Metal.h>
__BEGIN_DECLS
typedef struct CV_BRIDGED_TYPE(id) __CVMetalTextureCache *CVMetalTextureCacheRef;
typedef struct CV_BRIDGED_TYPE(id) __CVMetalTexture *CVMetalTextureRef;
CV_EXPORT CFTypeID CVMetalTextureCacheGetTypeID(void);
CV_EXPORT CVReturn CVMetalTextureCacheCreate(CFAllocatorRef allocator, CFDictionaryRef cacheAttributes, id<MTLDevice> metalDevice,
                                             CFDictionaryRef textureAttributes, CVMetalTextureCacheRef *cacheOut);
CV_EXPORT CVReturn CVMetalTextureCacheCreateTextureFromImage(CFAllocatorRef allocator, CVMetalTextureCacheRef textureCache,
                                                             CVImageBufferRef sourceImage, CFDictionaryRef textureAttributes,
                                                             MTLPixelFormat pixelFormat, size_t width, size_t height, size_t planeIndex,
                                                             CVMetalTextureRef *textureOut);
CV_EXPORT void CVMetalTextureCacheFlush(CVMetalTextureCacheRef textureCache, CVOptionFlags options);
CV_EXPORT CFTypeID CVMetalTextureGetTypeID(void);
CV_EXPORT id<MTLTexture> CVMetalTextureGetTexture(CVMetalTextureRef image);
CV_EXPORT bool CVMetalTextureIsFlipped(CVMetalTextureRef image);
CV_EXPORT void CVMetalTextureGetCleanTexCoords(CVMetalTextureRef image, float lowerLeft[2], float lowerRight[2],
                                               float upperRight[2], float upperLeft[2]);
__END_DECLS
#endif

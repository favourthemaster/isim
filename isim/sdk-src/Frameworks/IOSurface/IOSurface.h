#pragma once
/* isim IOSurface: a CFType holding an IOSurface's properties and a plain memory buffer. Adapted: no GPU sharing,
 * IOSurface-backed textures copy from this memory (CVMetalTextureCache, CAMetalLayer, Metal). */
#include <CoreFoundation/CoreFoundation.h>
#include <stddef.h>
#include <stdint.h>
#include <mach/kern_return.h>
#if !defined(__swift__)
__BEGIN_DECLS
#define IOS_EXPORT extern __attribute__((visibility("default")))
#define IOS_BRIDGED_TYPE(type) __attribute__((objc_bridge(type)))
typedef uint32_t IOSurfaceID;
typedef struct IOS_BRIDGED_TYPE(id) __IOSurface *IOSurfaceRef;
IOS_EXPORT const CFStringRef kIOSurfaceWidth;
IOS_EXPORT const CFStringRef kIOSurfaceHeight;
IOS_EXPORT const CFStringRef kIOSurfacePixelFormat;
IOS_EXPORT const CFStringRef kIOSurfaceBytesPerElement;
IOS_EXPORT const CFStringRef kIOSurfaceBytesPerRow;
IOS_EXPORT const CFStringRef kIOSurfaceAllocSize;
IOS_EXPORT const CFStringRef kIOSurfaceColorSpace;
IOS_EXPORT CFTypeID IOSurfaceGetTypeID(void);
IOS_EXPORT size_t IOSurfaceAlignProperty(CFStringRef property, size_t value);
IOS_EXPORT IOSurfaceRef _Nullable IOSurfaceCreate(CFDictionaryRef properties);
IOS_EXPORT void IOSurfaceSetValue(IOSurfaceRef buffer, CFStringRef key, CFTypeRef _Nullable value);
IOS_EXPORT CFTypeRef _Nullable IOSurfaceCopyValue(IOSurfaceRef buffer, CFStringRef key);
IOS_EXPORT size_t IOSurfaceGetWidth(IOSurfaceRef buffer);
IOS_EXPORT size_t IOSurfaceGetHeight(IOSurfaceRef buffer);
IOS_EXPORT size_t IOSurfaceGetBytesPerRow(IOSurfaceRef buffer);
IOS_EXPORT size_t IOSurfaceGetBytesPerElement(IOSurfaceRef buffer);
IOS_EXPORT size_t IOSurfaceGetAllocSize(IOSurfaceRef buffer);
IOS_EXPORT uint32_t IOSurfaceGetPixelFormat(IOSurfaceRef buffer);
IOS_EXPORT void *IOSurfaceGetBaseAddress(IOSurfaceRef buffer);
IOS_EXPORT IOSurfaceID IOSurfaceGetID(IOSurfaceRef buffer);
IOS_EXPORT Boolean IOSurfaceIsInUse(IOSurfaceRef buffer);
IOS_EXPORT kern_return_t IOSurfaceIncrementUseCount(IOSurfaceRef buffer);
IOS_EXPORT kern_return_t IOSurfaceDecrementUseCount(IOSurfaceRef buffer);
IOS_EXPORT kern_return_t IOSurfaceLock(IOSurfaceRef buffer, uint32_t options, uint32_t * _Nullable seed);
IOS_EXPORT kern_return_t IOSurfaceUnlock(IOSurfaceRef buffer, uint32_t options, uint32_t * _Nullable seed);
__END_DECLS
#endif

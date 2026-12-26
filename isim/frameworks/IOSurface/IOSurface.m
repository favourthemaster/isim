/* isim IOSurface: a CFType holding properties and memory. The GPU-facing APIs read these properties and memory
 * (CAMetalLayer, CVMetalTextureCache, Metal texture from IOSurface). */
#import <IOSurface/IOSurface.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#include <stdlib.h>
#include <string.h>

enum { ISIM_IOSURFACE_TYPE_ID = 0x494F5355 };   // 'IOSU'

const CFStringRef kIOSurfaceWidth = CFSTR("IOSurfaceWidth");
const CFStringRef kIOSurfaceHeight = CFSTR("IOSurfaceHeight");
const CFStringRef kIOSurfacePixelFormat = CFSTR("IOSurfacePixelFormat");
const CFStringRef kIOSurfaceBytesPerElement = CFSTR("IOSurfaceBytesPerElement");
const CFStringRef kIOSurfaceBytesPerRow = CFSTR("IOSurfaceBytesPerRow");
const CFStringRef kIOSurfaceAllocSize = CFSTR("IOSurfaceAllocSize");
const CFStringRef kIOSurfaceColorSpace = CFSTR("IOSurfaceColorSpace");

@interface ISIMIOSurface : NSObject {
@public
    NSMutableDictionary *_properties;
    NSMutableData *_storage;
    IOSurfaceID _surfaceID;
    uint32_t _useCount;
    uint32_t _lockCount;
}
- (CFTypeID)_isimCFTypeID;
@end

static uint32_t next_surface_id(void) {
    static uint32_t next = 1;
    return __sync_fetch_and_add(&next, 1);
}

static inline size_t number_for_key(ISIMIOSurface *s, CFStringRef key, size_t fallback);
@implementation ISIMIOSurface
- (instancetype)init {
    if (!(self = [super init])) return nil;
    _properties = [NSMutableDictionary dictionary];
    _storage = [NSMutableData data];
    _surfaceID = next_surface_id();
    return self;
}
- (CFTypeID)_isimCFTypeID { return ISIM_IOSURFACE_TYPE_ID; }
- (BOOL)isInUse { return _useCount > 0; }
/* UIKit's CALayer draws an IOSurface as its contents: snapshot the surface's pixels as a CGImage */
- (CGImageRef)_isimCopyCGImage {
    size_t w = number_for_key(self, kIOSurfaceWidth, 0), h = number_for_key(self, kIOSurfaceHeight, 0);
    size_t bpr = number_for_key(self, kIOSurfaceBytesPerRow, 0), alloc = number_for_key(self, kIOSurfaceAllocSize, 0);
    uint32_t fmt = (uint32_t)number_for_key(self, kIOSurfacePixelFormat, 0);
    if (!w || !h || !bpr || !alloc || alloc < bpr * h) return NULL;
    if (fmt != 0x42475241 && fmt != 0x52474241) return NULL;   /* 32BGRA / 32RGBA */
    CFDataRef data = CFDataCreate(kCFAllocatorDefault, self->_storage.bytes, (CFIndex)alloc);
    if (!data) return NULL;
    CGDataProviderRef provider = CGDataProviderCreateWithCFData(data);
    CFRelease(data);
    if (!provider) return NULL;
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGBitmapInfo info = kCGBitmapByteOrder32Little | (fmt == 0x42475241 ? kCGImageAlphaPremultipliedFirst : kCGImageAlphaPremultipliedLast);
    CGImageRef image = CGImageCreate(w, h, 8, 32, bpr, cs, info, provider, NULL, false, kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);
    CGDataProviderRelease(provider);
    return image;
}
@end

static inline ISIMIOSurface *surface_from_ref(IOSurfaceRef ref) {
    return (__bridge ISIMIOSurface *)(void *)ref;
}
static inline size_t number_for_key(ISIMIOSurface *s, CFStringRef key, size_t fallback) {
    id value = s->_properties[(__bridge NSString *)key];
    return [value isKindOfClass:[NSNumber class]] ? [(NSNumber *)value unsignedLongLongValue] : fallback;
}

CFTypeID IOSurfaceGetTypeID(void) { return ISIM_IOSURFACE_TYPE_ID; }

size_t IOSurfaceAlignProperty(CFStringRef property, size_t value) {
    (void)property;
    const size_t alignment = 16;
    return (value + alignment - 1) & ~(alignment - 1);
}

IOSurfaceRef _Nullable IOSurfaceCreate(CFDictionaryRef properties) {
    if (!properties) return NULL;
    NSDictionary *input = (__bridge NSDictionary *)properties;
    ISIMIOSurface *surface = [ISIMIOSurface new];
    for (id key in input) surface->_properties[key] = input[key];
    size_t width = number_for_key(surface, kIOSurfaceWidth, 0);
    size_t height = number_for_key(surface, kIOSurfaceHeight, 0);
    size_t bpe = number_for_key(surface, kIOSurfaceBytesPerElement, 4);
    size_t bpr = number_for_key(surface, kIOSurfaceBytesPerRow, 0);
    if (width == 0 || height == 0 || bpe == 0) return NULL;
    if (bpr == 0) bpr = IOSurfaceAlignProperty(kIOSurfaceBytesPerRow, width * bpe);
    size_t alloc = number_for_key(surface, kIOSurfaceAllocSize, 0);
    if (alloc == 0) alloc = IOSurfaceAlignProperty(kIOSurfaceAllocSize, bpr * height);
    if (alloc < bpr * height) return NULL;
    surface->_properties[(__bridge NSString *)kIOSurfaceBytesPerRow] = @(bpr);
    surface->_properties[(__bridge NSString *)kIOSurfaceAllocSize] = @(alloc);
    if (!surface->_properties[(__bridge NSString *)kIOSurfaceBytesPerElement]) {
        surface->_properties[(__bridge NSString *)kIOSurfaceBytesPerElement] = @(bpe);
    }
    surface->_storage = [NSMutableData dataWithLength:alloc];
    if (!surface->_storage) return NULL;
    return (IOSurfaceRef)(__bridge_retained void *)surface;
}

void IOSurfaceSetValue(IOSurfaceRef buffer, CFStringRef key, CFTypeRef _Nullable value) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    if (!surface || !key) return;
    NSString *k = (__bridge NSString *)key;
    if (value) {
        id v = (__bridge id)value;
        surface->_properties[k] = v;
        if ([k isEqualToString:(__bridge NSString *)kIOSurfaceAllocSize] && [v isKindOfClass:[NSNumber class]]) {
            NSUInteger length = [(NSNumber *)v unsignedLongLongValue];
            if (length != surface->_storage.length) surface->_storage = [NSMutableData dataWithLength:length];
        }
    } else {
        [surface->_properties removeObjectForKey:k];
    }
}

CFTypeRef _Nullable IOSurfaceCopyValue(IOSurfaceRef buffer, CFStringRef key) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    if (!surface || !key) return NULL;
    id value = surface->_properties[(__bridge NSString *)key];
    return value ? CFRetain((__bridge CFTypeRef)value) : NULL;
}

size_t IOSurfaceGetWidth(IOSurfaceRef buffer) { return number_for_key(surface_from_ref(buffer), kIOSurfaceWidth, 0); }
size_t IOSurfaceGetHeight(IOSurfaceRef buffer) { return number_for_key(surface_from_ref(buffer), kIOSurfaceHeight, 0); }
size_t IOSurfaceGetBytesPerRow(IOSurfaceRef buffer) { return number_for_key(surface_from_ref(buffer), kIOSurfaceBytesPerRow, 0); }
size_t IOSurfaceGetBytesPerElement(IOSurfaceRef buffer) { return number_for_key(surface_from_ref(buffer), kIOSurfaceBytesPerElement, 1); }
size_t IOSurfaceGetAllocSize(IOSurfaceRef buffer) { return number_for_key(surface_from_ref(buffer), kIOSurfaceAllocSize, 0); }
uint32_t IOSurfaceGetPixelFormat(IOSurfaceRef buffer) { return (uint32_t)number_for_key(surface_from_ref(buffer), kIOSurfacePixelFormat, 0); }
void *IOSurfaceGetBaseAddress(IOSurfaceRef buffer) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    return surface ? surface->_storage.mutableBytes : NULL;
}
IOSurfaceID IOSurfaceGetID(IOSurfaceRef buffer) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    return surface ? surface->_surfaceID : 0;
}
Boolean IOSurfaceIsInUse(IOSurfaceRef buffer) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    return surface && surface->_useCount > 0;
}
kern_return_t IOSurfaceIncrementUseCount(IOSurfaceRef buffer) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    if (!surface) return -1;
    surface->_useCount++;
    return 0;
}
kern_return_t IOSurfaceDecrementUseCount(IOSurfaceRef buffer) {
    ISIMIOSurface *surface = surface_from_ref(buffer);
    if (!surface || surface->_useCount == 0) return -1;
    surface->_useCount--;
    return 0;
}
kern_return_t IOSurfaceLock(IOSurfaceRef buffer, uint32_t options, uint32_t * _Nullable seed) {
    (void)options; (void)seed;
    ISIMIOSurface *surface = surface_from_ref(buffer);
    if (!surface) return -1;
    surface->_lockCount++;
    return 0;
}
kern_return_t IOSurfaceUnlock(IOSurfaceRef buffer, uint32_t options, uint32_t * _Nullable seed) {
    (void)options; (void)seed;
    ISIMIOSurface *surface = surface_from_ref(buffer);
    if (!surface || surface->_lockCount == 0) return -1;
    surface->_lockCount--;
    return 0;
}

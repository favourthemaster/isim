#pragma once
/* isim IOKit (subset): the IOKit registry queries apps use (Flutter's GPU metrics probe). No IORegistry on Linux, so
 * matching services returns no iterator and callers take their "unavailable" path. */
#include <CoreFoundation/CoreFoundation.h>
#include <stdint.h>
#include <mach/kern_return.h>
#include <mach/mach_types.h>
#if !defined(__swift__)
__BEGIN_DECLS
#define IOKIT_EXPORT extern __attribute__((visibility("default")))
typedef unsigned int io_object_t;
typedef io_object_t io_iterator_t;
typedef io_object_t io_registry_entry_t;
typedef io_object_t io_service_t;
typedef uint64_t IOOptionBits;
enum {
    kIOReturnSuccess = 0,
    kIOReturnError = 0x2bc,
    kIOReturnNotFound = 0x2c2,
};
#define kIOServicePlane "IOService"
IOKIT_EXPORT const mach_port_t kIOMasterPortDefault;
IOKIT_EXPORT CFMutableDictionaryRef IOServiceNameMatching(const char *name);
IOKIT_EXPORT CFMutableDictionaryRef IOServiceMatching(const char *name);
IOKIT_EXPORT kern_return_t IOServiceGetMatchingServices(mach_port_t masterPort, CFDictionaryRef matching, io_iterator_t *existing);
IOKIT_EXPORT io_service_t IOServiceGetMatchingService(mach_port_t masterPort, CFDictionaryRef matching);
IOKIT_EXPORT io_object_t IOIteratorNext(io_iterator_t iterator);
IOKIT_EXPORT kern_return_t IOObjectRelease(io_object_t object);
IOKIT_EXPORT kern_return_t IORegistryEntryCreateCFProperties(io_registry_entry_t entry, CFMutableDictionaryRef *properties,
                                                          CFAllocatorRef allocator, IOOptionBits options);
__END_DECLS
#endif

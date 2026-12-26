/* isim IOKit: constants and registry lookups with no IORegistry (the host is Linux). */
#import <IOKit/IOKitLib.h>
#import <Foundation/Foundation.h>

const mach_port_t kIOMasterPortDefault = 0;

static CFMutableDictionaryRef matching_dictionary(const char *name) {
    if (!name) return NULL;
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    d[@"IONameMatch"] = [NSString stringWithUTF8String:name];
    return (CFMutableDictionaryRef)CFRetain((__bridge CFTypeRef)d);
}

CFMutableDictionaryRef _Nullable IOServiceNameMatching(const char *name) { return matching_dictionary(name); }
CFMutableDictionaryRef _Nullable IOServiceMatching(const char *name) { return matching_dictionary(name); }

kern_return_t IOServiceGetMatchingServices(mach_port_t masterPort, CFDictionaryRef _Nullable matching, io_iterator_t *existing) {
    (void)masterPort; (void)matching;
    if (existing) *existing = 0;
    return kIOReturnNotFound;
}
io_service_t IOServiceGetMatchingService(mach_port_t masterPort, CFDictionaryRef _Nullable matching) {
    (void)masterPort; (void)matching;
    return 0;
}
io_object_t IOIteratorNext(io_iterator_t iterator) { (void)iterator; return 0; }
kern_return_t IOObjectRelease(io_object_t object) { (void)object; return kIOReturnSuccess; }
kern_return_t IORegistryEntryCreateCFProperties(io_registry_entry_t entry, CFMutableDictionaryRef *properties,
                                                CFAllocatorRef allocator, IOOptionBits options) {
    (void)entry; (void)allocator; (void)options;
    if (properties) *properties = NULL;
    return kIOReturnNotFound;
}

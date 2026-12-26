/* Swift's autolink force-load marker for the CoreFoundation overlay. isim's Foundation overlay provides the
 * functionality; stock Swift binaries built against Apple's SDK link /usr/lib/swift/libswiftCoreFoundation.dylib. */
__attribute__((visibility("default"), used)) const unsigned char isim_force_load_swiftCoreFoundation
    __asm("__swift_FORCE_LOAD_$_swiftCoreFoundation") = 0;

/* Swift's autolink force-load marker for the CoreFoundation overlay. Stock Swift binaries built against Apple's SDK
 * link /usr/lib/swift/libswiftCoreFoundation.dylib and reference this marker. */
__attribute__((visibility("default"), used)) const unsigned char isim_force_load_swiftCoreFoundation
    __asm("__swift_FORCE_LOAD_$_swiftCoreFoundation") = 0;

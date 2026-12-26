/* Swift's autolink force-load marker for DataDetection. isim has no DataDetection APIs; this library lets stock Swift
 * binaries linked against Apple's SDK load and any actual DataDetection symbol fails at use, not launch. */
__attribute__((visibility("default"), used)) const unsigned char isim_force_load_swiftDataDetection
    __asm("__swift_FORCE_LOAD_$_swiftDataDetection") = 0;

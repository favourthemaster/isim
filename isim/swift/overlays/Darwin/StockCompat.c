/* Stock Swift ABI support for the Darwin overlay.
 * MacTypes.h has `noErr`, but the header is not part of isim's Swift Darwin module map, so stock Swift
 * binaries reference Darwin.noErr's exported getter symbol; define it as the constant 0 getter. */
int isim_darwin_noerr(void) __asm__("_$s6Darwin5noErrs5Int32Vvg");
int isim_darwin_noerr(void) { return 0; }

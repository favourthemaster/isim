/* Stock Swift binaries built with Apple's SDK call UIKit's Swift overlay function UIApplicationMain (a wrapper that
 * takes Swift Strings). isim's UIKit overlay imports the C UIApplicationMain directly and has no such symbol, so
 * apps built by Xcode fail to bind. Provide the symbol: bridge the Swift String arguments to NSString through
 * libswiftFoundation and call isim's C UIApplicationMain. */
#include <stdint.h>

extern int UIApplicationMain(int argc, char *argv[], void *principalClassName, void *delegateClassName);
extern void *isim_bridge_string(uint64_t bits, uint64_t owner)
    __asm("_$sSS10FoundationE19_bridgeToObjectiveCSo8NSStringCyF");

int isim_stock_ui_application_main(int argc, char **argv, uint64_t principal_bits, uint64_t principal_owner,
                                   uint64_t delegate_bits, uint64_t delegate_owner)
    __asm("_$s5UIKit17UIApplicationMainys5Int32VAD_SpySpys4Int8VGGSgSSSgAJtF");
int isim_stock_ui_application_main(int argc, char **argv, uint64_t principal_bits, uint64_t principal_owner,
                                   uint64_t delegate_bits, uint64_t delegate_owner) {
    void *principal = principal_bits ? isim_bridge_string(principal_bits, principal_owner) : 0;
    void *delegate = delegate_bits ? isim_bridge_string(delegate_bits, delegate_owner) : 0;
    return UIApplicationMain(argc, argv, principal, delegate);
}

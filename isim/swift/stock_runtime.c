/* Stock Swift ABI support compiled into libswiftCore.
 *
 * Swift binaries built with Apple's SDK reference __swift_stdlib_operatingSystemVersion for
 * availability checks. isim's stdlib is built without SWIFT_RUNTIME_OS_VERSIONING, so provide the
 * same C ABI here, answering the selected emulated iOS version (ISIM_OS_VERSION, default 18.0.0).
 */
#include <stdio.h>
#include <stdlib.h>

typedef struct { long major, minor, patch; } isim_ns_operating_system_version;

__attribute__((used, visibility("default")))
isim_ns_operating_system_version _swift_stdlib_operatingSystemVersion(void) {
    isim_ns_operating_system_version v = { 18, 0, 0 };
    const char *e = getenv("ISIM_OS_VERSION");
    if (e) sscanf(e, "%ld.%ld.%ld", &v.major, &v.minor, &v.patch);
    return v;
}

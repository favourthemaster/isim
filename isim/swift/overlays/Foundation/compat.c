// Binary compatibility for apps built before URLSession.AuthChallengeDisposition became @objc (Apple's
// NSURLSessionAuthChallengeDisposition, which Objective-C delegates such as WKNavigationDelegate's take): resilient
// clients look up enum case tags through these symbols.
__attribute__((used, visibility("default"))) const int $s10Foundation10URLSessionC24AuthChallengeDispositionO13useCredentialyA2EmFWC __asm__("_$s10Foundation10URLSessionC24AuthChallengeDispositionO13useCredentialyA2EmFWC") = 0;
__attribute__((used, visibility("default"))) const int $s10Foundation10URLSessionC24AuthChallengeDispositionO22performDefaultHandlingyA2EmFWC __asm__("_$s10Foundation10URLSessionC24AuthChallengeDispositionO22performDefaultHandlingyA2EmFWC") = 1;
__attribute__((used, visibility("default"))) const int $s10Foundation10URLSessionC24AuthChallengeDispositionO020cancelAuthenticationD0yA2EmFWC __asm__("_$s10Foundation10URLSessionC24AuthChallengeDispositionO020cancelAuthenticationD0yA2EmFWC") = 2;
__attribute__((used, visibility("default"))) const int $s10Foundation10URLSessionC24AuthChallengeDispositionO21rejectProtectionSpaceyA2EmFWC __asm__("_$s10Foundation10URLSessionC24AuthChallengeDispositionO21rejectProtectionSpaceyA2EmFWC") = 3;

/* Enum-case tag constants for the @frozen URLRequest C-equivalent enums (v0.36 ABI: stock
 * Swift binaries reference these as 4-byte constants). */
#define ISIM_ENUM_CASE(ident, sym, val) __attribute__((used, visibility("default"))) const int ident __asm__("_$s10Foundation" sym) = val
ISIM_ENUM_CASE(isim_urlreq_case_1, "10URLRequestV11CachePolicyO011useProtocolcD0yA2EmFWC", 0);
ISIM_ENUM_CASE(isim_urlreq_case_2, "10URLRequestV11CachePolicyO019reloadIgnoringLocalC4DatayA2EmFWC", 1);
ISIM_ENUM_CASE(isim_urlreq_case_3, "10URLRequestV11CachePolicyO06returnC12DataElseLoadyA2EmFWC", 2);
ISIM_ENUM_CASE(isim_urlreq_case_4, "10URLRequestV11CachePolicyO06returnC12DataDontLoadyA2EmFWC", 3);
ISIM_ENUM_CASE(isim_urlreq_case_5, "10URLRequestV11CachePolicyO028reloadIgnoringLocalAndRemoteC4DatayA2EmFWC", 4);
ISIM_ENUM_CASE(isim_urlreq_case_6, "10URLRequestV11CachePolicyO018reloadRevalidatingC4DatayA2EmFWC", 5);
ISIM_ENUM_CASE(isim_urlreq_case_7, "10URLRequestV18NetworkServiceTypeO7defaultyA2EmFWC", 0);
ISIM_ENUM_CASE(isim_urlreq_case_8, "10URLRequestV18NetworkServiceTypeO4voipyA2EmFWC", 1);
ISIM_ENUM_CASE(isim_urlreq_case_9, "10URLRequestV18NetworkServiceTypeO5videoyA2EmFWC", 2);
ISIM_ENUM_CASE(isim_urlreq_case_10, "10URLRequestV18NetworkServiceTypeO10backgroundyA2EmFWC", 3);
ISIM_ENUM_CASE(isim_urlreq_case_11, "10URLRequestV18NetworkServiceTypeO5voiceyA2EmFWC", 4);
ISIM_ENUM_CASE(isim_urlreq_case_12, "10URLRequestV18NetworkServiceTypeO14responsiveDatayA2EmFWC", 5);
ISIM_ENUM_CASE(isim_urlreq_case_13, "10URLRequestV18NetworkServiceTypeO11avStreamingyA2EmFWC", 6);
ISIM_ENUM_CASE(isim_urlreq_case_14, "10URLRequestV18NetworkServiceTypeO12responsiveAVyA2EmFWC", 7);
ISIM_ENUM_CASE(isim_urlreq_case_15, "10URLRequestV18NetworkServiceTypeO13callSignalingyA2EmFWC", 8);
ISIM_ENUM_CASE(isim_urlreq_case_16, "10URLRequestV11AttributionO9developeryA2EmFWC", 0);
ISIM_ENUM_CASE(isim_urlreq_case_17, "10URLRequestV11AttributionO4useryA2EmFWC", 1);

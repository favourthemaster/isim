/* Apple-ABI compatibility for stock Swift binaries that use DispatchQueue.
 *
 * Stock apps import DispatchQueue as OS_dispatch_queue with Swift overlay members emitted in the
 * Dispatch module (see StockDispatch.swift). This file provides the initializer symbol (which
 * constructs a dispatch queue object directly, matching Swift's allocating-init calling
 * convention) and the old main-queue getter used by the bridge probe's earlier hand-written shim. */
#include <dispatch/dispatch.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdint.h>
#include <string.h>

/* Swift String (_StringGuts, two registers) -> NSString (+1-ish; kept alive for the call below) */
extern void *isim_bridge_string(uint64_t bits, uint64_t owner)
    __asm("_$sSS10FoundationE19_bridgeToObjectiveCSo8NSStringCyF");

void *isim_swift_dispatch_main_queue(void) {
    dispatch_queue_t q = dispatch_get_main_queue();
    dispatch_retain(q);
    return (void *)q;
}

static const char *isim_ns_utf8(void *ns) {
    if (!ns) return "";
    const char *(*msg)(void *, void *) = (const char *(*)(void *, void *))(void *)objc_msgSend;
    return msg(ns, sel_registerName("UTF8String"));
}

/* _$sSo17OS_dispatch_queueC8DispatchE5label3qos10attributes20autoreleaseFrequency6targetABSS_AC0D3QoSVAbCE10AttributesVAbCE011AutoreleaseI0OABSgtcfC */
void *isim_stock_dispatch_queue_init(uint64_t label_bits, uint64_t label_owner, const void *qos,
                                     const uint64_t *attributes, const void *autorelease_frequency,
                                     void *target)
    __asm("_$sSo17OS_dispatch_queueC8DispatchE5label3qos10attributes20autoreleaseFrequency6targetABSS_AC0D3QoSVAbCE10AttributesVAbCE011AutoreleaseI0OABSgtcfC");
void *isim_stock_dispatch_queue_init(uint64_t label_bits, uint64_t label_owner, const void *qos,
                                     const uint64_t *attributes, const void *autorelease_frequency,
                                     void *target) {
    (void)qos; (void)autorelease_frequency;
    void *ns = isim_bridge_string(label_bits, label_owner);
    const char *label = isim_ns_utf8(ns);
    uint64_t bits = attributes ? *attributes : 0;
    dispatch_queue_attr_t attr = (bits & (1ull << 1)) ? DISPATCH_QUEUE_CONCURRENT : NULL;
    if (bits & (1ull << 2)) attr = dispatch_queue_attr_make_initially_inactive(attr);
    dispatch_queue_t q = dispatch_queue_create_with_target(label, attr, (dispatch_queue_t)target);
    return (void *)q;
}

__asm__(
    ".text\n"
    ".globl _$sSo17OS_dispatch_queueC8DispatchE4mainABvgZ\n"
    ".p2align 2\n"
    "_$sSo17OS_dispatch_queueC8DispatchE4mainABvgZ:\n"
    "  pushq %rbp\n"
    "  movq %rsp, %rbp\n"
    "  callq _isim_swift_dispatch_main_queue\n"
    "  popq %rbp\n"
    "  retq\n"
);

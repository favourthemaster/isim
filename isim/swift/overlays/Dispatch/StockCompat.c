/* Apple-ABI compatibility for stock Swift binaries that use DispatchQueue.
 *
 * The main-queue getter is provided as a C shim so both old and new Apple-ABI callers bind it;
 * the initializer and all other OS_dispatch_queue/OS_dispatch_group/OS_dispatch_semaphore members
 * live in StockDispatch.swift (emitting the Apple-mangled Swift symbols directly). */
#include <dispatch/dispatch.h>
#include <stdint.h>

void *isim_swift_dispatch_main_queue(void) {
    dispatch_queue_t q = dispatch_get_main_queue();
    dispatch_retain(q);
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

/* Frozen DispatchTimeoutResult (matching Apple's @frozen enum ABI) no longer emits the old
 * library-evolution case tag globals; keep the v0.36 exported symbols for ABI compatibility. */
__asm__(
    ".section __TEXT,__const\n"
    ".globl _$s8Dispatch0A13TimeoutResultO7successyA2CmFWC\n"
    ".p2align 2\n"
    "_$s8Dispatch0A13TimeoutResultO7successyA2CmFWC:\n"
    "  .long 0\n"
    ".globl _$s8Dispatch0A13TimeoutResultO8timedOutyA2CmFWC\n"
    ".p2align 2\n"
    "_$s8Dispatch0A13TimeoutResultO8timedOutyA2CmFWC:\n"
    "  .long 1\n"
);

/* Apple-ABI compatibility for stock Swift binaries that use DispatchQueue.
 *
 * Swift apps built with Xcode and Apple's SDK import DispatchQueue as the Objective-C class OS_dispatch_queue with
 * Swift methods in a Dispatch extension, so their calls bind to symbols like
 *   _$sSo17OS_dispatch_queueC8DispatchE4mainABvgZ
 *   _$sSo17OS_dispatch_queueC8DispatchE10asyncAfter8deadline3qos5flags7executeyAC0D4TimeV_AC0D3QoSVAC0D13WorkItemFlagsVyyXBtF
 * isim's own Swift overlay defines DispatchQueue as a Swift class instead; these shims implement the common Apple
 * symbols over the same libdispatch subset (Foundation's OS_dispatch_* objects). The x86_64 Swift calling convention
 * passes self in %r13, resilient struct arguments indirectly through pointers in %rdi, %rsi, %rdx, ..., and
 * returns a class value in %rax. */
#include <dispatch/dispatch.h>
#include <stdint.h>

void *isim_swift_dispatch_main_queue(void) {
    dispatch_queue_t q = dispatch_get_main_queue();
    dispatch_retain(q);
    return (void *)q;
}

void isim_swift_dispatch_async_after(void *self, const void *deadline, const void *qos, const void *flags, void *block) {
    (void)qos;
    (void)flags;
    uint64_t when = *(const uint64_t *)deadline;
    dispatch_after(when, (dispatch_queue_t)self, (dispatch_block_t)block);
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

    ".globl _$sSo17OS_dispatch_queueC8DispatchE10asyncAfter8deadline3qos5flags7executeyAC0D4TimeV_AC0D3QoSVAC0D13WorkItemFlagsVyyXBtF\n"
    ".p2align 2\n"
    "_$sSo17OS_dispatch_queueC8DispatchE10asyncAfter8deadline3qos5flags7executeyAC0D4TimeV_AC0D3QoSVAC0D13WorkItemFlagsVyyXBtF:\n"
    "  pushq %rbp\n"
    "  movq %rsp, %rbp\n"
    "  movq %rcx, %r8\n"       /* execute (block) */
    "  movq %rdx, %rcx\n"      /* flags */
    "  movq %rsi, %rdx\n"      /* qos */
    "  movq %rdi, %rsi\n"      /* deadline */
    "  movq %r13, %rdi\n"      /* self */
    "  callq _isim_swift_dispatch_async_after\n"
    "  xorl %eax, %eax\n"
    "  popq %rbp\n"
    "  retq\n"
);

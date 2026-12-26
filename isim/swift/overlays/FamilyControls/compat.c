/* Apple-ABI dispatch thunks for stock Swift binaries using FamilyControls' AuthorizationCenter.
 *
 * isim used to declare AuthorizationCenter as a final class, so its public methods were exported directly (the ABI
 * keep the direct symbols; final stays so they remain). Stock Swift apps built with Xcode call the dispatch thunks and
 * async function pointer that a non-final ObjC/Swift class exports (`...Tj` / `...TjTu`). These shims forward to the
 * direct implementations. The async function pointer's second word is the frame size passed to swift_task_alloc;
 * 0x90 is AuthorizationCenter.requestAuthorization(for:)'s frame size (the `...Tu` metadata emitted with it). */
__asm__(
    ".text\n"
    ".globl _$s14FamilyControls19AuthorizationCenterC19authorizationStatusAA0cF0OvgTj\n"
    "_$s14FamilyControls19AuthorizationCenterC19authorizationStatusAA0cF0OvgTj:\n"
    "  jmp _$s14FamilyControls19AuthorizationCenterC19authorizationStatusAA0cF0Ovg\n"

    ".globl _$s14FamilyControls19AuthorizationCenterC20$authorizationStatus7Combine9PublishedV9PublisherVyAA0cF0O_GvgTj\n"
    "_$s14FamilyControls19AuthorizationCenterC20$authorizationStatus7Combine9PublishedV9PublisherVyAA0cF0O_GvgTj:\n"
    "  jmp _$s14FamilyControls19AuthorizationCenterC20$authorizationStatus7Combine9PublishedV9PublisherVyAA0cF0O_Gvg\n"

    ".globl _$s14FamilyControls19AuthorizationCenterC07requestC017completionHandleryys6ResultOyyts5Error_pGc_tFTj\n"
    "_$s14FamilyControls19AuthorizationCenterC07requestC017completionHandleryys6ResultOyyts5Error_pGc_tFTj:\n"
    "  jmp _$s14FamilyControls19AuthorizationCenterC07requestC017completionHandleryys6ResultOyyts5Error_pGc_tF\n"

    ".globl _$s14FamilyControls19AuthorizationCenterC06revokeC017completionHandleryys6ResultOyyts5Error_pGc_tFTj\n"
    "_$s14FamilyControls19AuthorizationCenterC06revokeC017completionHandleryys6ResultOyyts5Error_pGc_tFTj:\n"
    "  jmp _$s14FamilyControls19AuthorizationCenterC06revokeC017completionHandleryys6ResultOyyts5Error_pGc_tF\n"

    ".globl _$s14FamilyControls19AuthorizationCenterC07requestC03foryAA0aB6MemberO_tYaKFTj\n"
    "_$s14FamilyControls19AuthorizationCenterC07requestC03foryAA0aB6MemberO_tYaKFTj:\n"
    "  jmp _$s14FamilyControls19AuthorizationCenterC07requestC03foryAA0aB6MemberO_tYaKF\n"

    ".data\n"
    ".p2align 3\n"
    ".globl _$s14FamilyControls19AuthorizationCenterC07requestC03foryAA0aB6MemberO_tYaKFTjTu\n"
    "_$s14FamilyControls19AuthorizationCenterC07requestC03foryAA0aB6MemberO_tYaKFTjTu:\n"
    "  .long _$s14FamilyControls19AuthorizationCenterC07requestC03foryAA0aB6MemberO_tYaKFTj - .\n"
    "  .long 0x90\n"
);

#pragma once
/* Stock Swift ABI compatibility: Apple's Swift Dispatch overlay imports libdispatch objects as
 * Objective-C classes (OS_dispatch_queue, OS_dispatch_group, OS_dispatch_semaphore, ...), so
 * extensions on them mangle as `So17OS_dispatch_queueC8DispatchE...`. isim's own Dispatch
 * overlay models them as C pointers + Swift wrapper classes; declaring the runtime classes (which
 * Foundation/Dispatch.mrc.m already implements) lets patched isim emit the Apple-ABI extensions
 * for stock Swift binaries. */
#import <objc/NSObject.h>

@interface OS_object : NSObject
@end
@interface OS_dispatch_object : OS_object
@end
@interface OS_dispatch_queue : OS_dispatch_object
@end
@interface OS_dispatch_group : OS_dispatch_object
@end
@interface OS_dispatch_semaphore : OS_dispatch_object
@end
@interface OS_dispatch_source : OS_dispatch_object
@end
@interface OS_dispatch_queue_attr : OS_dispatch_object
@end

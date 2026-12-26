#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <string.h>

int main(void) {
    @autoreleasepool {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        if (!device) { NSLog(@"FAIL: no Metal device"); return 1; }
        uint8_t bytes[32] = { 'M', 'T', 'L', 'B', 1, 0, 2, 0 };  /* an unknown compiled library */
        dispatch_data_t data = dispatch_data_create(bytes, sizeof bytes, dispatch_get_main_queue(), ^{});
        NSError *error = nil;
        id<MTLLibrary> lib = [device newLibraryWithData:data error:&error];
        BOOL ok = lib == nil && error && [error.domain isEqualToString:MTLLibraryErrorDomain] && error.code == MTLLibraryErrorUnsupported;
        NSString *desc = error.localizedDescription ?: @"(no error)";
        BOOL hasDigest = [desc rangeOfString:@"SHA-256"].location != NSNotFound;
        NSLog(@"%@ unknown MTLB rejected with unsupported error and digest", ok && hasDigest ? @"PASS:" : @"FAIL:");
        if (!(ok && hasDigest)) NSLog(@"  error=%@", desc);
        uint8_t junk[4] = { 1, 2, 3, 4 };
        dispatch_data_t badData = dispatch_data_create(junk, sizeof junk, dispatch_get_main_queue(), ^{});
        error = nil;
        lib = [device newLibraryWithData:badData error:&error];
        BOOL badOk = lib == nil && error != nil;
        NSLog(@"%@ invalid library data rejected", badOk ? @"PASS:" : @"FAIL:");
        return (ok && hasDigest && badOk) ? 0 : 1;
    }
}

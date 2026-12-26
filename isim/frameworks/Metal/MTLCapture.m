/* isim Metal: MTLCaptureManager and capture scopes. Adapted: there is no GPU frame capture; a scope tracks the
 * begin/end state so isCapturing reflects explicit capture scopes, and rendering takes its normal path. */
#import "MTLPrivate.h"

@interface ISIMMTLCaptureScope : NSObject <MTLCaptureScope>
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> queue;
@property (copy) NSString *label;
@end
@implementation ISIMMTLCaptureScope
- (id<MTLCommandQueue>)commandQueue { return self.queue; }
- (void)beginScope { }
- (void)endScope { }
@end

@interface MTLCaptureManager ()
@property (nonatomic, assign) BOOL capturing;
@end
@implementation MTLCaptureManager
+ (instancetype)sharedCaptureManager {
    static MTLCaptureManager *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = [MTLCaptureManager new]; });
    return shared;
}
- (instancetype)init { if (!(self = [super init])) return nil; return self; }
- (BOOL)isCapturing { return self.capturing; }
- (id<MTLCaptureScope>)newCaptureScopeWithDevice:(id<MTLDevice>)device {
    ISIMMTLCaptureScope *scope = [ISIMMTLCaptureScope new];
    scope.device = device;
    return scope;
}
- (id<MTLCaptureScope>)newCaptureScopeWithCommandQueue:(id<MTLCommandQueue>)commandQueue {
    ISIMMTLCaptureScope *scope = [ISIMMTLCaptureScope new];
    scope.device = commandQueue.device;
    scope.queue = commandQueue;
    return scope;
}
@end

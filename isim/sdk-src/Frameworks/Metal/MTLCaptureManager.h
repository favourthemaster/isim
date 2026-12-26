#pragma once
#import <Metal/MTLDefines.h>
#import <Metal/MTLDevice.h>
NS_ASSUME_NONNULL_BEGIN
@protocol MTLCommandQueue;
@protocol MTLCaptureScope <NSObject>
@property (nullable, copy) NSString *label;
@property (readonly) id<MTLDevice> device;
@property (nullable, readonly) id<MTLCommandQueue> commandQueue;
- (void)beginScope;
- (void)endScope;
@end
@interface MTLCaptureManager : NSObject
+ (instancetype)sharedCaptureManager NS_SWIFT_NAME(shared());
@property (readonly) BOOL isCapturing;
- (id<MTLCaptureScope>)newCaptureScopeWithDevice:(id<MTLDevice>)device;
- (id<MTLCaptureScope>)newCaptureScopeWithCommandQueue:(id<MTLCommandQueue>)commandQueue;
@end
NS_ASSUME_NONNULL_END

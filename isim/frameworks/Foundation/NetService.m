/* isim Foundation: NSNetService's TXT record encoding (and DNS-SD linked in Flutter's debug VM service publisher) and
 * NSAssertionHandler. The simulator has no Bonjour publication, so DNSServiceRegister reports Unsupported in libSystem
 * and the Flutter VM service publisher logs its normal error; TXT encoding itself works like Foundation's. */
#import <Foundation/Foundation.h>

@interface NSNetService : NSObject
+ (nullable NSData *)dataFromTXTRecordDictionary:(NSDictionary<NSString *, NSData *> *)txtDictionary;
+ (NSDictionary<NSString *, NSData *> *)dictionaryFromTXTRecordData:(NSData *)txtData;
@end
@implementation NSNetService
+ (NSData *)dataFromTXTRecordDictionary:(NSDictionary<NSString *, NSData *> *)txtDictionary {
    NSMutableData *out = [NSMutableData data];
    NSArray *keys = [[txtDictionary allKeys] sortedArrayUsingSelector:@selector(compare:)];
    for (NSString *key in keys) {
        NSData *value = txtDictionary[key];
        NSData *keyData = [key dataUsingEncoding:NSASCIIStringEncoding];
        if (![value isKindOfClass:[NSData class]]) return nil;
        NSUInteger total = keyData.length + 1 + value.length;
        if (total > 255) return nil;
        uint8_t len = (uint8_t)total;
        [out appendBytes:&len length:1];
        [out appendData:keyData];
        uint8_t eq = '=';
        [out appendBytes:&eq length:1];
        [out appendData:value];
    }
    if (out.length > 65535) return nil;
    return [out copy];
}
+ (NSDictionary<NSString *, NSData *> *)dictionaryFromTXTRecordData:(NSData *)txtData {
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    const uint8_t *p = txtData.bytes; NSUInteger n = txtData.length, i = 0;
    while (i < n) {
        uint8_t len = p[i++];
        if (i + len > n) break;
        NSData *item = [NSData dataWithBytes:p + i length:len];
        const uint8_t *eq = memchr(item.bytes, '=', len);
        if (eq) {
            NSString *key = [[NSString alloc] initWithBytes:item.bytes length:(NSUInteger)(eq - (const uint8_t *)item.bytes) encoding:NSASCIIStringEncoding];
            NSData *val = [NSData dataWithBytes:eq + 1 length:len - (NSUInteger)(eq - (const uint8_t *)item.bytes) - 1];
            if (key) out[key] = val;
        }
        i += len;
    }
    return out;
}
@end

@interface NSAssertionHandler : NSObject
+ (instancetype)currentHandler;
- (void)handleFailureInMethod:(SEL)selector object:(id)object file:(NSString *)fileName lineNumber:(NSInteger)line description:(NSString *)format, ...;
- (void)handleFailureInFunction:(NSString *)functionName file:(NSString *)fileName lineNumber:(NSInteger)line description:(NSString *)format, ...;
@end
@implementation NSAssertionHandler
+ (instancetype)currentHandler {
    static NSAssertionHandler *h;
    @synchronized(self) { if (!h) h = [[NSAssertionHandler alloc] init]; }
    return h;
}
- (void)handleFailureInMethod:(SEL)selector object:(id)object file:(NSString *)fileName lineNumber:(NSInteger)line
                  description:(NSString *)format, ... {
    va_list ap; va_start(ap, format);
    NSString *why = [[NSString alloc] initWithFormat:format arguments:ap];
    va_end(ap);
    [NSException raise:NSInternalInconsistencyException format:@"*** -[%@ %@]: %@ (%@:%ld)", object, NSStringFromSelector(selector), why, fileName, (long)line];
}
- (void)handleFailureInFunction:(NSString *)functionName file:(NSString *)fileName lineNumber:(NSInteger)line
                    description:(NSString *)format, ... {
    va_list ap; va_start(ap, format);
    NSString *why = [[NSString alloc] initWithFormat:format arguments:ap];
    va_end(ap);
    [NSException raise:NSInternalInconsistencyException format:@"*** %@: %@ (%@:%ld)", functionName, why, fileName, (long)line];
}
@end

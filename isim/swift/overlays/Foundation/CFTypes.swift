// isim Foundation overlay: Core Foundation types as dictionary keys / set members, as Apple's CoreFoundation overlay
// makes them (equality and hashing through CFEqual / CFHash). Lets apps write [CFString: Any] for ImageIO properties.
import CoreFoundation

extension CFString: @retroactive Equatable, @retroactive Hashable {
    public static func == (a: CFString, b: CFString) -> Bool { CFEqual(a, b) }
    public func hash(into h: inout Hasher) { h.combine(CFHash(self)) }
    /* explicit ABI members of the v0.36 overlay; the default _CFObject witnesses would otherwise replace them */
    public var hashValue: Int {
        var h = Hasher()
        h.combine(CFHash(self))
        return h.finalize()
    }
}
extension CFData: @retroactive Equatable, @retroactive Hashable {
    public static func == (a: CFData, b: CFData) -> Bool { CFEqual(a, b) }
    public func hash(into h: inout Hasher) { h.combine(CFHash(self)) }
    public var hashValue: Int {
        var h = Hasher()
        h.combine(CFHash(self))
        return h.finalize()
    }
}

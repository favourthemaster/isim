// isim CoreFoundation overlay: the hidden _CFObject protocol and its default witnesses, as Apple's CoreFoundation
// overlay declares them. Stock Swift frameworks bridging CF types to Objective-C (CFString <-> NSString) conform
// CFString/CFData/etc. to _CFObject through the Clang importer and use these defaults for Hashable.
@_exported import CoreFoundation

public protocol _CFObject: AnyObject, Hashable {}
extension _CFObject {
  public var hashValue: Int {
    return Int(bitPattern: CFHash(self))
  }
  public func hash(into hasher: inout Hasher) {
    hasher.combine(self.hashValue)
  }
  public static func ==(left: Self, right: Self) -> Bool {
    return CFEqual(left, right)
  }
}

// Apple Foundation ABI protocols for bridged NSError types. Stock Swift binaries built with Xcode
// link their NSError-bridging conformances (CocoaError, URLError, custom error enums) against these
// protocol descriptors and default implementations in Foundation; isim's overlay previously defined
// only the concrete error structs and the deprecated _ObjectiveCBridgeableError, so stock binaries
// stopped at missing _domain/_code protocol witnesses. Signatures follow Apple's Swift Foundation
// overlay (Swift 6.x ABI); the concrete error types below conform and get the defaults.

/// Errors that can be made from an NSError (already declared in Foundation.swift; this file adds the
/// bridged-stored protocols that refine it).
public protocol _ErrorCodeProtocol: Equatable {
    associatedtype _ErrorType: _BridgedStoredNSError
}
extension _ErrorCodeProtocol {
    /// Allow one to match an error code against an arbitrary error.
    public static func ~= (match: Self, error: Error) -> Bool {
        guard let specificError = error as? Self._ErrorType else { return false }
        if let a = match as? AnyHashable, let b = specificError.code as? AnyHashable { return a == b }
        return String(reflecting: match) == String(reflecting: specificError.code)
    }
}

/// Describes an error that stores an underlying NSError, with a typed code.
public protocol _BridgedStoredNSError: _ObjectiveCBridgeableError, CustomNSError, Hashable {
    associatedtype Code: _ErrorCodeProtocol, RawRepresentable where Code.RawValue: FixedWidthInteger
    var _nsError: NSError { get }
    init(_nsError error: NSError)
}
extension _BridgedStoredNSError {
    public var code: Code { Code(rawValue: numericCast(_nsError.code))! }
    public init(_ code: Code, userInfo: [String: Any] = [:]) {
        self.init(_nsError: NSError(domain: Self.errorDomain, code: numericCast(code.rawValue), userInfo: userInfo))
    }
    public init?(_bridgedNSError error: NSError) {
        guard error.domain == Self.errorDomain else { return nil }
        self.init(_nsError: error)
    }
    public static var errorDomain: String { String(reflecting: self) }
    public var errorCode: Int { _nsError.code }
    public var errorUserInfo: [String: Any] {
        var r: [String: Any] = [:]
        for (k, v) in _nsError.userInfo { r[k] = v }
        return r
    }
    public var userInfo: [String: Any] { errorUserInfo }
    public func hash(into hasher: inout Hasher) {
        hasher.combine(_nsError.domain)
        hasher.combine(_nsError.code)
    }
    public func _getEmbeddedNSError() -> AnyObject? { _nsError }
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs._nsError.domain == rhs._nsError.domain && lhs._nsError.code == rhs._nsError.code
    }
}

/// Describes a RawRepresentable error bridged to an NSError domain (older Foundation overlay ABI).
public protocol _BridgedNSError: _ObjectiveCBridgeableError, RawRepresentable, Hashable where RawValue: FixedWidthInteger {
    static var _nsErrorDomain: String { get }
}
extension _BridgedNSError {
    @_spi(ISIMCompat) public var _domain: String { Self._nsErrorDomain }
    @_spi(ISIMCompat) public var _code: Int { Int(rawValue) }
    public init?(_bridgedNSError error: __shared NSError) {
        guard error.domain == Self._nsErrorDomain, let v = RawValue(exactly: error.code) else { return nil }
        self.init(rawValue: v)
    }
    public func hash(into hasher: inout Hasher) { hasher.combine(rawValue) }
}

extension CocoaError.Code: _ErrorCodeProtocol { public typealias _ErrorType = CocoaError }
extension CocoaError: _BridgedStoredNSError {
    public var _nsError: NSError { NSError(domain: CocoaError.errorDomain, code: code.rawValue, userInfo: errorUserInfo) }
    public init(_nsError error: NSError) {
        var info: [String: Any] = [:]
        for (k, v) in error.userInfo { info[k] = v }
        self.init(CocoaError.Code(rawValue: error.code), userInfo: info)
    }
}

extension URLError.Code: _ErrorCodeProtocol { public typealias _ErrorType = URLError }
extension URLError: _BridgedStoredNSError {
    public var _nsError: NSError { NSError(domain: URLError.errorDomain, code: code.rawValue, userInfo: errorUserInfo) }
    public init(_nsError error: NSError) {
        var info: [String: Any] = [:]
        for (k, v) in error.userInfo { info[k] = v }
        self.init(URLError.Code(rawValue: error.code), userInfo: info)
    }
}

extension POSIXErrorCode: _ErrorCodeProtocol { public typealias _ErrorType = POSIXError }
extension POSIXError: _BridgedStoredNSError {
    public var _nsError: NSError { NSError(domain: POSIXError.errorDomain, code: Int(code.rawValue), userInfo: errorUserInfo) }
    public init(_nsError error: NSError) {
        var info: [String: Any] = [:]
        for (k, v) in error.userInfo { info[k] = v }
        self.init(POSIXErrorCode(rawValue: Int32(truncatingIfNeeded: error.code)) ?? .EINVAL, userInfo: info)
    }
}

extension MachErrorCode: _ErrorCodeProtocol { public typealias _ErrorType = MachError }
extension MachError: _BridgedStoredNSError {
    public var _nsError: NSError { NSError(domain: MachError.errorDomain, code: Int(code.rawValue), userInfo: errorUserInfo) }
    public init(_nsError error: NSError) {
        var info: [String: Any] = [:]
        for (k, v) in error.userInfo { info[k] = v }
        self.init(MachErrorCode(rawValue: Int32(truncatingIfNeeded: error.code)) ?? .success, userInfo: info)
    }
}

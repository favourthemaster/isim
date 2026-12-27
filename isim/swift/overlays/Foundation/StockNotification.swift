// Apple's Swift Foundation value type for notifications (stock Swift apps expect the nominal
// Foundation.Notification struct, not NSNotification's typealias). Bridges to isim's NSNotification.
public struct Notification: Equatable, Hashable, CustomReflectable, _ObjectiveCBridgeable, @unchecked Sendable {
    public typealias ReferenceType = NSNotification
    public typealias Name = NSNotification.Name

    /// A tag identifying the notification.
    public var name: Name

    /// An object that the poster wishes to send to observers.
    public var object: Any?

    /// Storage for values or objects related to this notification.
    public var userInfo: [AnyHashable: Any]?

    public init(name: Name, object: Any? = nil, userInfo: [AnyHashable: Any]? = nil) {
        self.name = name
        self.object = object
        self.userInfo = userInfo
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(name)
        var commutativeKeyHash = 0
        if let userInfo = userInfo {
            for (k, _) in userInfo {
                var nestedHasher = hasher
                nestedHasher.combine(k)
                commutativeKeyHash ^= nestedHasher.finalize()
            }
        }
        hasher.combine(commutativeKeyHash)
    }

    public var description: String {
        return "name = \(name.rawValue), object = \(String(describing: object)), userInfo = \(String(describing: userInfo))"
    }

    public var debugDescription: String { description }

    public var customMirror: Mirror {
        var children: [(label: String?, value: Any)] = []
        children.append((label: "name", value: self.name.rawValue))
        if let o = self.object { children.append((label: "object", value: o)) }
        if let u = self.userInfo { children.append((label: "userInfo", value: u)) }
        return Mirror(self, children: children, displayStyle: Mirror.DisplayStyle.class)
    }

    public static func == (lhs: Notification, rhs: Notification) -> Bool {
        if lhs.name.rawValue != rhs.name.rawValue { return false }
        if let lhsObj = lhs.object {
            if let rhsObj = rhs.object {
                if lhsObj as AnyObject !== rhsObj as AnyObject { return false }
            } else {
                return false
            }
        } else if rhs.object != nil {
            return false
        }
        if lhs.userInfo != nil {
            if rhs.userInfo != nil {
                return lhs._bridgeToObjectiveC() == rhs._bridgeToObjectiveC()
            } else {
                return false
            }
        } else if rhs.userInfo != nil {
            return false
        }
        return true
    }
}

extension Notification: _ObjectiveCBridgeable {
    public static func _getObjectiveCType() -> Any.Type { NSNotification.self }

    public func _bridgeToObjectiveC() -> NSNotification {
        return NSNotification(name: name, object: object, userInfo: userInfo)
    }

    public static func _forceBridgeFromObjectiveC(_ x: NSNotification, result: inout Notification?) {
        if !_conditionallyBridgeFromObjectiveC(x, result: &result) {
            fatalError("Unable to bridge NSNotification to Notification")
        }
    }

    public static func _conditionallyBridgeFromObjectiveC(_ x: NSNotification, result: inout Notification?) -> Bool {
        result = Notification(name: x.name, object: x.object, userInfo: x.userInfo)
        return true
    }

    @_effects(readonly)
    public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNotification?) -> Notification {
        guard let src = source else { return Notification(name: Notification.Name("")) }
        return Notification(name: src.name, object: src.object, userInfo: src.userInfo)
    }
}

extension NSNotification: _HasCustomAnyHashableRepresentation {
    @nonobjc
    public func _toCustomAnyHashable() -> AnyHashable? {
        return AnyHashable(self as Notification)
    }
}

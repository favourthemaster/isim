// Apple-ABI extensions on libdispatch's Objective-C classes for stock Swift binaries.
// Stock apps built with Xcode import DispatchQueue as OS_dispatch_queue and call methods/properties
// defined in Apple's Swift Dispatch overlay (mangled `So17OS_dispatch_queueC8DispatchE...`).
// isim's own Swift apps continue to use the Swift wrapper classes in Dispatch.swift; these
// extensions speak to the same underlying dispatch objects in Foundation/Dispatch.mrc.m.
import _OSDispatchCompat

extension OS_dispatch_queue {
    public struct Attributes: OptionSet, Sendable {
        public let rawValue: UInt64
        public init(rawValue: UInt64) { self.rawValue = rawValue }
        public static let concurrent = Attributes(rawValue: 1 << 1)
        public static let initiallyInactive = Attributes(rawValue: 1 << 2)
    }
    public enum AutoreleaseFrequency: Sendable {
        case inherit, workItem, never
    }

    private var _isimRawQueue: dispatch_queue_t { unsafeBitCast(self, to: dispatch_queue_t.self) }

    public static func global(qos: DispatchQoS.QoSClass = .default) -> OS_dispatch_queue {
        return unsafeBitCast(DispatchQueue.global(qos: qos).queue, to: OS_dispatch_queue.self)
    }

    public var label: String { String(cString: dispatch_queue_get_label(_isimRawQueue)) }

    public func async(group: OS_dispatch_group? = nil, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
                      execute work: @escaping @convention(block) () -> Void) {
        if let group {
            dispatch_group_async(unsafeBitCast(group, to: dispatch_group_t.self), _isimRawQueue, work)
        } else if flags.contains(.barrier) {
            dispatch_barrier_async(_isimRawQueue, work)
        } else {
            dispatch_async(_isimRawQueue, work)
        }
    }

    public func async(execute workItem: DispatchWorkItem) {
        DispatchQueue(queue: _isimRawQueue).async(execute: workItem)
    }

    public func async(group: OS_dispatch_group, execute workItem: DispatchWorkItem) {
        dispatch_group_async(unsafeBitCast(group, to: dispatch_group_t.self), _isimRawQueue) { workItem.perform() }
    }

    public func sync<T>(execute work: () throws -> T) rethrows -> T {
        return try DispatchQueue(queue: _isimRawQueue).sync(execute: work)
    }

    public func sync<T>(flags: DispatchWorkItemFlags, execute work: () throws -> T) rethrows -> T {
        return try DispatchQueue(queue: _isimRawQueue).sync(flags: flags, execute: work)
    }

    public func sync(execute workItem: DispatchWorkItem) {
        DispatchQueue(queue: _isimRawQueue).sync(execute: workItem)
    }

    public func asyncAfter(deadline: DispatchTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
                           execute work: @escaping @convention(block) () -> Void) {
        DispatchQueue(queue: _isimRawQueue).asyncAfter(deadline: deadline, qos: qos, flags: flags, execute: work)
    }

    public func asyncAfter(deadline: DispatchTime, execute workItem: DispatchWorkItem) {
        DispatchQueue(queue: _isimRawQueue).asyncAfter(deadline: deadline, execute: workItem)
    }

    public func asyncAfter(wallDeadline: DispatchWallTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
                           execute work: @escaping @convention(block) () -> Void) {
        DispatchQueue(queue: _isimRawQueue).asyncAfter(wallDeadline: wallDeadline, qos: qos, flags: flags, execute: work)
    }

    public func asyncAfter(wallDeadline: DispatchWallTime, execute workItem: DispatchWorkItem) {
        DispatchQueue(queue: _isimRawQueue).asyncAfter(wallDeadline: wallDeadline, execute: workItem)
    }
}

// Stock Swift binaries call the Apple initializer symbol for DispatchQueue(label:qos:attributes:autoreleaseFrequency:target:);
// emit it with the exact Apple mangled name as a plain Swift function (same argument/return ABI).
@_silgen_name("$sSo17OS_dispatch_queueC8DispatchE5label3qos10attributes20autoreleaseFrequency6targetABSS_AC0D3QoSVAbCE10AttributesVAbCE011AutoreleaseI0OABSgtcfC")
public func _isimStockDispatchQueueInit(label: String, qos: DispatchQoS, attributes: OS_dispatch_queue.Attributes,
                                       autoreleaseFrequency: OS_dispatch_queue.AutoreleaseFrequency,
                                       target: OS_dispatch_queue?) -> OS_dispatch_queue {
    var attr: dispatch_queue_attr_t? = attributes.contains(.concurrent) ? _isim_dispatch_concurrent_attr() : nil
    if attributes.contains(.initiallyInactive) { attr = dispatch_queue_attr_make_initially_inactive(attr) }
    let targetQueue: dispatch_queue_t? = target.map { unsafeBitCast($0, to: dispatch_queue_t.self) }
    let q = label.withCString { dispatch_queue_create_with_target($0, attr, targetQueue) }!
    return unsafeBitCast(q, to: OS_dispatch_queue.self)
}

extension OS_dispatch_group {
    private var _isimRawGroup: dispatch_group_t { unsafeBitCast(self, to: dispatch_group_t.self) }

    public func wait(timeout: DispatchTime) -> DispatchTimeoutResult {
        dispatch_group_wait(_isimRawGroup, timeout.rawValue) == 0 ? .success : .timedOut
    }
    public func wait(wallTimeout: DispatchWallTime) -> DispatchTimeoutResult {
        dispatch_group_wait(_isimRawGroup, wallTimeout.rawValue) == 0 ? .success : .timedOut
    }
    public func wait() { _ = dispatch_group_wait(_isimRawGroup, DISPATCH_TIME_FOREVER) }
    public func enter() { dispatch_group_enter(_isimRawGroup) }
    public func leave() { dispatch_group_leave(_isimRawGroup) }
    public func notify(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
                       queue: OS_dispatch_queue, execute work: @escaping @convention(block) () -> Void) {
        dispatch_group_notify(_isimRawGroup, unsafeBitCast(queue, to: dispatch_queue_t.self), work)
    }
    public func notify(queue: OS_dispatch_queue, execute work: DispatchWorkItem) {
        dispatch_group_notify(_isimRawGroup, unsafeBitCast(queue, to: dispatch_queue_t.self)) { work.perform() }
    }
}

extension OS_dispatch_semaphore {
    private var _isimRawSema: dispatch_semaphore_t { unsafeBitCast(self, to: dispatch_semaphore_t.self) }

    public func wait() { _ = dispatch_semaphore_wait(_isimRawSema, DISPATCH_TIME_FOREVER) }
    public func wait(timeout: DispatchTime) -> DispatchTimeoutResult {
        dispatch_semaphore_wait(_isimRawSema, timeout.rawValue) == 0 ? .success : .timedOut
    }
    @discardableResult public func signal() -> Int { dispatch_semaphore_signal(_isimRawSema) }
}

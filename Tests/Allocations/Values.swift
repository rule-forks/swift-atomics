import Atomics

// The pointers the counted calls of the atomic storage operations act on. Each lives as long as the process.
enum Values {
    static let boolStorage: UnsafeMutablePointer<Bool.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.Bool.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(true))
        return unsafe pointer
    }()
    static let intStorage: UnsafeMutablePointer<Int.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.Int.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let int8Storage: UnsafeMutablePointer<Int8.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.Int8.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let int16Storage: UnsafeMutablePointer<Int16.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.Int16.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let int32Storage: UnsafeMutablePointer<Int32.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.Int32.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let int64Storage: UnsafeMutablePointer<Int64.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.Int64.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let uIntStorage: UnsafeMutablePointer<UInt.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UInt.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let uInt8Storage: UnsafeMutablePointer<UInt8.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UInt8.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let uInt16Storage: UnsafeMutablePointer<UInt16.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UInt16.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let uInt32Storage: UnsafeMutablePointer<UInt32.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UInt32.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let uInt64Storage: UnsafeMutablePointer<UInt64.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UInt64.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(1))
        return unsafe pointer
    }()
    static let doubleWordStorage: UnsafeMutablePointer<DoubleWord.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Atomics.DoubleWord.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(Atomics.DoubleWord(first: 1, second: 2)))
        return unsafe pointer
    }()
    static let unsafeRawPointerStorage: UnsafeMutablePointer<UnsafeRawPointer.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UnsafeRawPointer.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(Swift.UnsafeRawPointer(bitPattern: 8)!))
        return unsafe pointer
    }()
    static let unsafeMutableRawPointerStorage: UnsafeMutablePointer<UnsafeMutableRawPointer.AtomicRepresentation> = {
        let pointer = unsafe Swift.UnsafeMutablePointer<Swift.UnsafeMutableRawPointer.AtomicRepresentation>.allocate(capacity: 1)
        unsafe pointer.initialize(to: .init(Swift.UnsafeMutableRawPointer(bitPattern: 8)!))
        return unsafe pointer
    }()
}

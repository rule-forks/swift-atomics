// The counted calls `rule codes allocations --count` cannot write: generic storages over a class or a raw
// representable type, the pointer representations, `UnsafeAtomic` and the lazy references.

#if (os(macOS) || os(Linux)) && !DEBUG
    import Atomics
    import Benchmark
    import Testing

    private final class Referenced: AtomicReference {}

    private enum ReferencedValues {
        nonisolated(unsafe) static let first = Referenced()
        nonisolated(unsafe) static let second = Referenced()
    }

    private enum Numbered: Int, AtomicValue {
        case one = 1
        case two = 2
    }

    private struct Pointed: RawRepresentable, AtomicOptionalWrappable {
        typealias AtomicRepresentation = AtomicRawRepresentableStorage<Pointed>

        let rawValue: UnsafeRawPointer
    }

    /// A storage that leaves the single-ordering compare-exchange to the protocol's default.
    private struct Defaulted: AtomicStorage {
        typealias Value = Int

        var value: Int

        init(_ value: Int) { self.value = value }

        func dispose() -> Int { value }

        static func atomicLoad(at pointer: UnsafeMutablePointer<Self>, ordering: AtomicLoadOrdering) -> Int {
            unsafe pointer.pointee.value
        }

        static func atomicStore(_ desired: Int, at pointer: UnsafeMutablePointer<Self>, ordering: AtomicStoreOrdering) {
            unsafe pointer.pointee.value = desired
        }

        static func atomicExchange(_ desired: Int, at pointer: UnsafeMutablePointer<Self>, ordering: AtomicUpdateOrdering) -> Int {
            defer { unsafe pointer.pointee.value = desired }
            return unsafe pointer.pointee.value
        }

        static func atomicCompareExchange(
            expected: Int,
            desired: Int,
            at pointer: UnsafeMutablePointer<Self>,
            successOrdering: AtomicUpdateOrdering,
            failureOrdering: AtomicLoadOrdering
        ) -> (exchanged: Bool, original: Int) {
            let original = unsafe pointer.pointee.value
            if original == expected { unsafe pointer.pointee.value = desired }
            return (original == expected, original)
        }

        static func atomicWeakCompareExchange(
            expected: Int,
            desired: Int,
            at pointer: UnsafeMutablePointer<Self>,
            successOrdering: AtomicUpdateOrdering,
            failureOrdering: AtomicLoadOrdering
        ) -> (exchanged: Bool, original: Int) {
            unsafe atomicCompareExchange(
                expected: expected,
                desired: desired,
                at: pointer,
                successOrdering: successOrdering,
                failureOrdering: failureOrdering
            )
        }
    }

    private enum UnsafeRawPointerValues {
        nonisolated(unsafe) static let first: UnsafeRawPointer = UnsafeRawPointer(bitPattern: 8)!
        nonisolated(unsafe) static let second: UnsafeRawPointer = UnsafeRawPointer(bitPattern: 16)!
    }

    private enum UnsafeMutableRawPointerValues {
        nonisolated(unsafe) static let first: UnsafeMutableRawPointer = UnsafeMutableRawPointer(bitPattern: 8)!
        nonisolated(unsafe) static let second: UnsafeMutableRawPointer = UnsafeMutableRawPointer(bitPattern: 16)!
    }

    private enum UnsafePointerValues {
        nonisolated(unsafe) static let first: UnsafePointer<Int> = UnsafePointer<Int>(bitPattern: 8)!
        nonisolated(unsafe) static let second: UnsafePointer<Int> = UnsafePointer<Int>(bitPattern: 16)!
    }

    private enum UnsafeMutablePointerValues {
        nonisolated(unsafe) static let first: UnsafeMutablePointer<Int> = UnsafeMutablePointer<Int>(bitPattern: 8)!
        nonisolated(unsafe) static let second: UnsafeMutablePointer<Int> = UnsafeMutablePointer<Int>(bitPattern: 16)!
    }

    private enum UnmanagedValues {
        nonisolated(unsafe) static let first: Unmanaged<Referenced> = Unmanaged.passRetained(Referenced())
        nonisolated(unsafe) static let second: Unmanaged<Referenced> = Unmanaged.passRetained(Referenced())
    }

    extension Allocations {
        @Test
        func `UnsafeRawPointer.AtomicRepresentation by hand`() {
            typealias Storage = UnsafeRawPointer.Atomics::AtomicRepresentation
            let first: UnsafeRawPointer = UnsafeRawPointerValues.first
            let second: UnsafeRawPointer = UnsafeRawPointerValues.second
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafeRawPointer.AtomicRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafeRawPointer.AtomicRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafeRawPointer.AtomicRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafeRawPointer.AtomicRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeRawPointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeRawPointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeRawPointer.AtomicRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafeRawPointer.AtomicOptionalRepresentation by hand`() {
            typealias Storage = UnsafeRawPointer.Atomics::AtomicOptionalRepresentation
            let first: UnsafeRawPointer? = UnsafeRawPointerValues.first
            let second: UnsafeRawPointer? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeRawPointer.AtomicOptionalRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafeMutableRawPointer.AtomicRepresentation by hand`() {
            typealias Storage = UnsafeMutableRawPointer.Atomics::AtomicRepresentation
            let first: UnsafeMutableRawPointer = UnsafeMutableRawPointerValues.first
            let second: UnsafeMutableRawPointer = UnsafeMutableRawPointerValues.second
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeMutableRawPointer.AtomicRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafeMutableRawPointer.AtomicOptionalRepresentation by hand`() {
            typealias Storage = UnsafeMutableRawPointer.Atomics::AtomicOptionalRepresentation
            let first: UnsafeMutableRawPointer? = UnsafeMutableRawPointerValues.first
            let second: UnsafeMutableRawPointer? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeMutableRawPointer.AtomicOptionalRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafePointer.AtomicRepresentation by hand`() {
            typealias Storage = UnsafePointer<Int>.Atomics::AtomicRepresentation
            let first: UnsafePointer<Int> = UnsafePointerValues.first
            let second: UnsafePointer<Int> = UnsafePointerValues.second
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafePointer.AtomicRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafePointer.AtomicRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafePointer.AtomicRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafePointer.AtomicRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafePointer.AtomicRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafePointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafePointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafePointer.AtomicRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafePointer.AtomicOptionalRepresentation by hand`() {
            typealias Storage = UnsafePointer<Int>.Atomics::AtomicOptionalRepresentation
            let first: UnsafePointer<Int>? = UnsafePointerValues.first
            let second: UnsafePointer<Int>? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafePointer.AtomicOptionalRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafePointer.AtomicOptionalRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafeMutablePointer.AtomicRepresentation by hand`() {
            typealias Storage = UnsafeMutablePointer<Int>.Atomics::AtomicRepresentation
            let first: UnsafeMutablePointer<Int> = UnsafeMutablePointerValues.first
            let second: UnsafeMutablePointer<Int> = UnsafeMutablePointerValues.second
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafeMutablePointer.AtomicRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeMutablePointer.AtomicRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafeMutablePointer.AtomicOptionalRepresentation by hand`() {
            typealias Storage = UnsafeMutablePointer<Int>.Atomics::AtomicOptionalRepresentation
            let first: UnsafeMutablePointer<Int>? = UnsafeMutablePointerValues.first
            let second: UnsafeMutablePointer<Int>? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeMutablePointer.AtomicOptionalRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `Unmanaged.AtomicRepresentation by hand`() {
            typealias Storage = Unmanaged<Referenced>.Atomics::AtomicRepresentation
            let first: Unmanaged<Referenced> = UnmanagedValues.first
            let second: Unmanaged<Referenced> = UnmanagedValues.second
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("Unmanaged.AtomicRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("Unmanaged.AtomicRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("Unmanaged.AtomicRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("Unmanaged.AtomicRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("Unmanaged.AtomicRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("Unmanaged.AtomicRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("Unmanaged.AtomicRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("Unmanaged.AtomicRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `Unmanaged.AtomicOptionalRepresentation by hand`() {
            typealias Storage = Unmanaged<Referenced>.Atomics::AtomicOptionalRepresentation
            let first: Unmanaged<Referenced>? = UnmanagedValues.first
            let second: Unmanaged<Referenced>? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("Unmanaged.AtomicOptionalRepresentation.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("Unmanaged.AtomicOptionalRepresentation.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `AtomicReferenceStorage by hand`() {
            typealias Storage = AtomicReferenceStorage<Referenced>
            let first: Referenced = ReferencedValues.first
            let second: Referenced = ReferencedValues.second
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("AtomicReferenceStorage.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("AtomicReferenceStorage.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("AtomicReferenceStorage.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicReferenceStorage.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("AtomicReferenceStorage.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicReferenceStorage.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicReferenceStorage.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("AtomicReferenceStorage.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `AtomicOptionalReferenceStorage by hand`() {
            typealias Storage = AtomicOptionalReferenceStorage<Referenced>
            let first: Referenced? = ReferencedValues.first
            let second: Referenced? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("AtomicOptionalReferenceStorage.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("AtomicOptionalReferenceStorage.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("AtomicOptionalReferenceStorage.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicOptionalReferenceStorage.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("AtomicOptionalReferenceStorage.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicOptionalReferenceStorage.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicOptionalReferenceStorage.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("AtomicOptionalReferenceStorage.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `AtomicRawRepresentableStorage by hand`() {
            typealias Storage = AtomicRawRepresentableStorage<Numbered>
            let first: Numbered = Numbered.one
            let second: Numbered = Numbered.two
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("AtomicRawRepresentableStorage.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("AtomicRawRepresentableStorage.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("AtomicRawRepresentableStorage.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicRawRepresentableStorage.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("AtomicRawRepresentableStorage.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicRawRepresentableStorage.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicRawRepresentableStorage.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("AtomicRawRepresentableStorage.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `AtomicOptionalRawRepresentableStorage by hand`() {
            typealias Storage = AtomicOptionalRawRepresentableStorage<Pointed>
            let first: Pointed? = Pointed(rawValue: UnsafeRawPointerValues.first)
            let second: Pointed? = nil
            let pointer = unsafe UnsafeMutablePointer<Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Storage(first))
            Self.record("AtomicOptionalRawRepresentableStorage.init(_:)", expected: 0) {
                Benchmark.consume(Storage(first))
            }
            Self.record("AtomicOptionalRawRepresentableStorage.dispose()", expected: 0) {
                Benchmark.consume(Storage(first).dispose())
            }
            Self.record("AtomicOptionalRawRepresentableStorage.atomicLoad(at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicLoad(at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicOptionalRawRepresentableStorage.atomicStore(_:at:ordering:)", expected: 0) {
                unsafe Storage.atomicStore(second, at: pointer, ordering: .relaxed)
            }
            Self.record("AtomicOptionalRawRepresentableStorage.atomicExchange(_:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicExchange(second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicOptionalRawRepresentableStorage.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, ordering: .relaxed))
            }
            Self.record("AtomicOptionalRawRepresentableStorage.atomicCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("AtomicOptionalRawRepresentableStorage.atomicWeakCompareExchange(expected:desired:at:successOrdering:failureOrdering:)", expected: 0) {
                unsafe Benchmark.consume(Storage.atomicWeakCompareExchange(expected: first, desired: second, at: pointer, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
        }

        @Test
        func `UnsafeAtomic integer operations by hand`() {
            let number = UnsafeAtomic<Int>.create(1)
            defer { number.destroy() }
            Self.record("UnsafeAtomic.loadThenWrappingIncrement(by:ordering:)", expected: 0) {
                Benchmark.consume(number.loadThenWrappingIncrement(by: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.loadThenWrappingDecrement(by:ordering:)", expected: 0) {
                Benchmark.consume(number.loadThenWrappingDecrement(by: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.wrappingIncrementThenLoad(by:ordering:)", expected: 0) {
                Benchmark.consume(number.wrappingIncrementThenLoad(by: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.wrappingDecrementThenLoad(by:ordering:)", expected: 0) {
                Benchmark.consume(number.wrappingDecrementThenLoad(by: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.wrappingIncrement(by:ordering:)", expected: 0) {
                number.wrappingIncrement(by: 1, ordering: .relaxed)
            }
            Self.record("UnsafeAtomic.wrappingDecrement(by:ordering:)", expected: 0) {
                number.wrappingDecrement(by: 1, ordering: .relaxed)
            }
            Self.record("UnsafeAtomic.loadThenBitwiseAnd(with:ordering:)", expected: 0) {
                Benchmark.consume(number.loadThenBitwiseAnd(with: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.loadThenBitwiseOr(with:ordering:)", expected: 0) {
                Benchmark.consume(number.loadThenBitwiseOr(with: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.loadThenBitwiseXor(with:ordering:)", expected: 0) {
                Benchmark.consume(number.loadThenBitwiseXor(with: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.bitwiseAndThenLoad(with:ordering:)", expected: 0) {
                Benchmark.consume(number.bitwiseAndThenLoad(with: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.bitwiseOrThenLoad(with:ordering:)", expected: 0) {
                Benchmark.consume(number.bitwiseOrThenLoad(with: 1, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.bitwiseXorThenLoad(with:ordering:)", expected: 0) {
                Benchmark.consume(number.bitwiseXorThenLoad(with: 1, ordering: .relaxed))
            }
        }

        @Test
        func `UnsafeAtomic logical operations by hand`() {
            let flag = UnsafeAtomic<Bool>.create(false)
            defer { flag.destroy() }
            Self.record("UnsafeAtomic.loadThenLogicalAnd(with:ordering:)", expected: 0) {
                Benchmark.consume(flag.loadThenLogicalAnd(with: true, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.loadThenLogicalOr(with:ordering:)", expected: 0) {
                Benchmark.consume(flag.loadThenLogicalOr(with: true, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.loadThenLogicalXor(with:ordering:)", expected: 0) {
                Benchmark.consume(flag.loadThenLogicalXor(with: true, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.logicalAndThenLoad(with:ordering:)", expected: 0) {
                Benchmark.consume(flag.logicalAndThenLoad(with: true, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.logicalOrThenLoad(with:ordering:)", expected: 0) {
                Benchmark.consume(flag.logicalOrThenLoad(with: true, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.logicalXorThenLoad(with:ordering:)", expected: 0) {
                Benchmark.consume(flag.logicalXorThenLoad(with: true, ordering: .relaxed))
            }
        }

        @Test
        func `UnsafeAtomic by hand`() {
            let number = UnsafeAtomic<Int>.create(1)
            defer { number.destroy() }
            let pointer = unsafe UnsafeMutablePointer<Int.Atomics::AtomicRepresentation>.allocate(capacity: 1)
            unsafe pointer.initialize(to: .init(1))
            Self.record("UnsafeAtomic.init(at:)", expected: 0) {
                Benchmark.consume(unsafe UnsafeAtomic<Int>(at: pointer))
            }
            Self.record("UnsafeAtomic.load(ordering:)", expected: 0) {
                Benchmark.consume(number.load(ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.store(_:ordering:)", expected: 0) {
                number.store(2, ordering: .relaxed)
            }
            Self.record("UnsafeAtomic.exchange(_:ordering:)", expected: 0) {
                Benchmark.consume(number.exchange(2, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.compareExchange(expected:desired:ordering:)", expected: 0) {
                Benchmark.consume(number.compareExchange(expected: 1, desired: 2, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.compareExchange(expected:desired:successOrdering:failureOrdering:)", expected: 0) {
                Benchmark.consume(number.compareExchange(expected: 1, desired: 2, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeAtomic.weakCompareExchange(expected:desired:ordering:)", expected: 0) {
                Benchmark.consume(number.weakCompareExchange(expected: 1, desired: 2, ordering: .relaxed))
            }
            Self.record("UnsafeAtomic.weakCompareExchange(expected:desired:successOrdering:failureOrdering:)", expected: 0) {
                Benchmark.consume(number.weakCompareExchange(expected: 1, desired: 2, successOrdering: .sequentiallyConsistent, failureOrdering: .sequentiallyConsistent))
            }
            Self.record("UnsafeAtomic.create(_:)", expected: 1) {
                let made = UnsafeAtomic<Int>.create(1)
                made.destroy()
            }
            Self.record("UnsafeAtomic.destroy()", expected: 1) {
                let made = UnsafeAtomic<Int>.create(1)
                Benchmark.consume(made.destroy())
            }
        }

        @Test
        func `ManagedAtomicLazyReference by hand`() {
            let lazy = ManagedAtomicLazyReference<Referenced>()
            let value = ReferencedValues.first
            Benchmark.consume(lazy.storeIfNilThenLoad(value))
            Self.record("ManagedAtomicLazyReference.init()", expected: 1) {
                Benchmark.consume(ManagedAtomicLazyReference<Referenced>())
            }
            Self.record("ManagedAtomicLazyReference.storeIfNilThenLoad(_:)", expected: 0) {
                Benchmark.consume(lazy.storeIfNilThenLoad(value))
            }
            Self.record("ManagedAtomicLazyReference.load()", expected: 0) {
                Benchmark.consume(lazy.load())
            }
        }

        @Test
        func `UnsafeAtomicLazyReference by hand`() {
            typealias Lazy = UnsafeAtomicLazyReference<Referenced>
            let pointer = unsafe UnsafeMutablePointer<Lazy.Storage>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Lazy.Storage())
            let lazy = unsafe Lazy(at: pointer)
            let value = ReferencedValues.first
            Benchmark.consume(lazy.storeIfNilThenLoad(value))
            Self.record("UnsafeAtomicLazyReference.Storage.init()", expected: 0) {
                Benchmark.consume(Lazy.Storage())
            }
            Self.record("UnsafeAtomicLazyReference.Storage.dispose()", expected: 0) {
                var storage = Lazy.Storage()
                Benchmark.consume(storage.dispose())
            }
            Self.record("UnsafeAtomicLazyReference.init(at:)", expected: 0) {
                Benchmark.consume(unsafe Lazy(at: pointer))
            }
            Self.record("UnsafeAtomicLazyReference.storeIfNilThenLoad(_:)", expected: 0) {
                Benchmark.consume(lazy.storeIfNilThenLoad(value))
            }
            Self.record("UnsafeAtomicLazyReference.load()", expected: 0) {
                Benchmark.consume(lazy.load())
            }
            Self.record("UnsafeAtomicLazyReference.create()", expected: 1) {
                let made = Lazy.create()
                Benchmark.consume(made.destroy())
            }
            Self.record("UnsafeAtomicLazyReference.destroy()", expected: 1) {
                let made = Lazy.create()
                Benchmark.consume(made.destroy())
            }
        }

        @Test
        func `DoubleWord words by hand`() {
            Self.record("DoubleWord.init(first: UInt, second: UInt)", expected: 0) {
                Benchmark.consume(DoubleWord(first: 1, second: 2))
            }
        }

        @Test
        func `AtomicStorage defaults by hand`() {
            let pointer = unsafe UnsafeMutablePointer<Defaulted>.allocate(capacity: 1)
            unsafe pointer.initialize(to: Defaulted(1))
            Self.record("AtomicStorage.atomicCompareExchange(expected:desired:at:ordering:)", expected: 0) {
                unsafe Benchmark.consume(Defaulted.atomicCompareExchange(expected: 1, desired: 2, at: pointer, ordering: .relaxed))
            }
        }
    }
#endif

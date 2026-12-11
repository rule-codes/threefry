extension Threefry {

    @frozen public struct Key: Hashable, Sendable {
        public let first: UInt64

        public let second: UInt64

        public init(_ first: UInt64, _ second: UInt64) {
            self.first = first
            self.second = second
        }
    }
}

extension Threefry.Key {

    public init(seed: UInt64) {
        self.init(seed, 0x5EED)
    }
}

extension Threefry.Key {

    @inlinable
    public func derived(_ stream: UInt64) -> Self {
        Self(first &+ stream, second)
    }
}

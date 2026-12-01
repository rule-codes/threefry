extension Threefry {

    /// The 128-bit key: the seed.
    public struct Key: Hashable, Sendable {
        /// The first key word.
        public let first: UInt64

        /// The second key word.
        public let second: UInt64

        /// The key of the two words.
        public init(_ first: UInt64, _ second: UInt64) {
            self.first = first
            self.second = second
        }
    }
}

extension Threefry.Key {

    /// A key derived from a single 64-bit seed word.
    public init(seed: UInt64) {
        self.init(seed, 0x5EED)
    }
}

extension Threefry.Key {

    /// The key of the `stream`-th draw apart from this one: the first word moved on by `stream`, wrapping, and the
    /// second kept, so that one seed gives as many unrelated streams as are asked for.
    @inlinable
    public func derived(_ stream: UInt64) -> Self {
        Self(first &+ stream, second)
    }
}

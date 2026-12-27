public import Rational

extension Threefry.Jitter {

    @frozen public struct Iterator: Swift.IteratorProtocol, Hashable {
        @usableFromInline let jitter: Threefry.Jitter

        @usableFromInline var index: UInt64
    }
}

extension Threefry.Jitter.Iterator {

    public mutating func next() -> Rational? {
        defer { index &+= 1 }
        return jitter.weight(at: index)
    }
}

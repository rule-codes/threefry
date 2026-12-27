public import Rational

extension Threefry {

    @frozen public struct Jitter: Hashable {
        public let key: Key

        public let spread: Spread

        public let stream: UInt64

        private let step: Rational

        public init(key: Key, spread: Spread, stream: UInt64 = 0) {
            self.key = key
            self.spread = spread
            self.stream = stream
            self.step = spread.share * Self.part
        }
    }
}

extension Threefry.Jitter {

    private static let part: Rational = (0..<10).reduce(.one) { part, _ in part * .half }

    public func weight(at index: UInt64) -> Rational {
        let steps = Int(Threefry.block(key: key, counter: Threefry.Block(index, stream)).first >> 54)
        return 1 + step * Rational(2 * steps - 1024)
    }
}

extension Threefry.Jitter: Swift.Sequence {

    public func makeIterator() -> Iterator {
        Iterator(jitter: self, index: 1)
    }
}

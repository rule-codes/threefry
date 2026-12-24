public import Rational

extension Threefry {

    @frozen public struct Jitter: Hashable {
        public let key: Key

        public let spread: Rational

        public let stream: UInt64

        public init(key: Key, spread: Rational, stream: UInt64 = 0) {
            precondition(spread >= .zero && spread <= 1, "A jitter's spread lies from 0 to 1")
            self.key = key
            self.spread = spread
            self.stream = stream
        }
    }
}

extension Threefry.Jitter {

    public func weight(at index: UInt64) -> Rational {
        let steps = Int(Threefry.block(key: key, counter: Threefry.Block(index, stream)).first >> 54)
        do throws(Rational.Error) {
            return 1 + spread * (try Rational(numerator: 2 * steps - 1024, denominator: 1024))
        } catch {
            preconditionFailure("1024 is not zero")
        }
    }
}

extension Threefry.Jitter: Swift.Sequence {

    public func makeIterator() -> Iterator {
        Iterator(jitter: self, index: 1)
    }
}

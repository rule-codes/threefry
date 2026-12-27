public import Rational

extension Threefry.Jitter {

    @frozen public struct Spread: Hashable {
        public let share: Rational

        public init(_ share: Rational) throws(Error) {
            guard share >= .zero && share <= .one else { throw .outside(share) }
            self.share = share
        }
    }
}

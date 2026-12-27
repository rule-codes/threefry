public import Rational

extension Threefry.Jitter {

    @frozen public struct Spread: Hashable {
        public let share: Rational

        public init(_ share: Rational) throws(Error) {
            guard share >= .zero && share <= .one else { throw .outside(share) }
            self.share = share
        }

        private init(within share: Rational) {
            self.share = share
        }
    }
}

extension Threefry.Jitter.Spread {
    public static let half = Self(within: .half)
}

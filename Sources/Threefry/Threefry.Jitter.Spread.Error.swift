public import Rational

extension Threefry.Jitter.Spread {

    @frozen public enum Error: Swift.Error, Hashable {
        case outside(Rational)
    }
}

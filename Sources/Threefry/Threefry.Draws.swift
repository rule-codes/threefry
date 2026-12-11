extension Threefry {

    @frozen public struct Draws: Hashable, Sendable {
        public let key: Key

        public let item: UInt64

        public let stream: UInt64

        public init(key: Key, item: UInt64, stream: UInt64 = 0) {
            self.key = key
            self.item = item
            self.stream = stream
        }
    }
}

extension Threefry.Draws {

    public func block(at pair: UInt64) -> Threefry.Block {
        Threefry.block(key: key, counter: Threefry.Block(item, stream &<< 32 &+ pair))
    }

    public func unit<Value: BinaryFloatingPoint>(at index: UInt64, as _: Value.Type = Value.self) -> Value {
        let block = block(at: index &>> 1)
        return Threefry.unit(of: index & 1 == 0 ? block.first : block.second, as: Value.self)
    }

    public func pair<Value: BinaryFloatingPoint>(
        at pair: UInt64,
        as _: Value.Type = Value.self
    ) -> (first: Value, second: Value) {
        block(at: pair).units(as: Value.self)
    }
}

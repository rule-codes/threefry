@frozen public enum Threefry {}

extension Threefry {

    public static func block(key: Key, counter: Block) -> Block {
        let third = 0x1BD1_1BDA_A9FC_1A22 ^ key.first ^ key.second
        var first = counter.first &+ key.first
        var second = counter.second &+ key.second
        rounds(&first, &second, 16, 42, 12, 31)
        inject(&first, &second, key.second, third, 1)
        rounds(&first, &second, 16, 32, 24, 21)
        inject(&first, &second, third, key.first, 2)
        rounds(&first, &second, 16, 42, 12, 31)
        inject(&first, &second, key.first, key.second, 3)
        rounds(&first, &second, 16, 32, 24, 21)
        inject(&first, &second, key.second, third, 4)
        rounds(&first, &second, 16, 42, 12, 31)
        inject(&first, &second, third, key.first, 5)
        return Block(first, second)
    }

    public static func unit<Value: BinaryFloatingPoint>(
        key: Key,
        stream: UInt64 = 0,
        index: UInt64 = 0,
        as _: Value.Type = Value.self
    ) -> Value {
        unit(of: block(key: key, counter: Block(index, stream)).first, as: Value.self)
    }

    @inlinable
    public static func unit<Value: BinaryFloatingPoint>(of word: UInt64, as _: Value.Type = Value.self) -> Value {
        let bits = Swift.min(Value.significandBitCount + 1, UInt64.bitWidth)
        let step = Value(sign: .plus, exponent: Value.Exponent(-bits), significand: 1)
        return Value(word >> UInt64(UInt64.bitWidth - bits)) * step
    }

    @inline(__always)
    private static func rounds(
        _ first: inout UInt64,
        _ second: inout UInt64,
        _ a: UInt64,
        _ b: UInt64,
        _ c: UInt64,
        _ d: UInt64
    ) {
        mix(&first, &second, a)
        mix(&first, &second, b)
        mix(&first, &second, c)
        mix(&first, &second, d)
    }

    @inline(__always)
    private static func mix(_ first: inout UInt64, _ second: inout UInt64, _ rotation: UInt64) {
        first &+= second
        second = (second &<< rotation | second &>> (64 &- rotation)) ^ first
    }

    @inline(__always)
    private static func inject(
        _ first: inout UInt64,
        _ second: inout UInt64,
        _ low: UInt64,
        _ high: UInt64,
        _ injection: UInt64
    ) {
        first &+= low
        second &+= high &+ injection
    }
}

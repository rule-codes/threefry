extension Threefry {

    // UNFROZEN: its private cache of the current block may change
    public struct Generator: Sendable {
        public let key: Key

        public let stream: UInt64

        public private(set) var index: UInt64

        public private(set) var offset: UInt8

        private var current: Block

        public init(key: Key, stream: UInt64 = 0, index: UInt64 = 0) {
            self.key = key
            self.stream = stream
            self.index = index
            self.offset = 0
            self.current = Threefry.block(key: key, counter: Block(index, stream))
        }
    }
}

extension Threefry.Generator {

    public func block(at index: UInt64) -> Threefry.Block {
        Threefry.block(key: key, counter: Threefry.Block(index, stream))
    }

    public mutating func byte() -> UInt8 {
        let word = offset < 8 ? current.first : current.second
        let value = UInt8(truncatingIfNeeded: word &>> (UInt64(offset % 8) &* 8))
        offset += 1
        if offset == 16 { advance() }
        return value
    }

    private mutating func advance() {
        index &+= 1
        offset = 0
        current = block(at: index)
    }

    public mutating func unit<Value: BinaryFloatingPoint>(as _: Value.Type = Value.self) -> Value {
        Threefry.unit(of: next(), as: Value.self)
    }

    public mutating func value<Value: BinaryFloatingPoint>(in range: ClosedRange<Value>) -> Value {
        range.lowerBound + (range.upperBound - range.lowerBound) * unit(as: Value.self)
    }

    public mutating func index(below count: UInt64) -> UInt64 {
        precondition(count > 0, "Upper bound must be positive")
        return Swift.min(count - 1, UInt64(unit(as: Double.self) * Double(count)))
    }

    public mutating func occurs<Value: BinaryFloatingPoint>(probability: Value) -> Bool {
        unit(as: Value.self) < probability
    }
}

extension Threefry.Generator: Hashable {

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.key == rhs.key && lhs.stream == rhs.stream && lhs.index == rhs.index && lhs.offset == rhs.offset
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(key)
        hasher.combine(stream)
        hasher.combine(index)
        hasher.combine(offset)
    }
}

extension Threefry.Generator: Random.Generator {

    public mutating func fill(_ bytes: inout MutableRawSpan) {
        var position = 0
        while position < bytes.byteCount {
            if offset % 8 == 0 && bytes.byteCount - position >= 8 {
                bytes.storeBytes(of: next().littleEndian, toByteOffset: position, as: UInt64.self)
                position += 8
            } else {
                bytes.storeBytes(of: byte(), toByteOffset: position, as: UInt8.self)
                position += 1
            }
        }
    }
}

extension Threefry.Generator: Swift::RandomNumberGenerator {

    public mutating func next() -> UInt64 {
        switch offset {
        case 0:
            offset = 8
            return current.first

        case 8:
            let value = current.second
            advance()
            return value

        case 1..<8:
            let shift = UInt64(offset) &* 8
            offset += 8
            return current.first &>> shift | current.second &<< (64 &- shift)

        default:
            let shift = UInt64(offset - 8) &* 8
            let low = current.second &>> shift
            let resume = offset - 8
            advance()
            offset = resume
            return low | current.first &<< (64 &- shift)
        }
    }
}

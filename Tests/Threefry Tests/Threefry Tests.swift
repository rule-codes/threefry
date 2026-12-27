import Random_Test_Support
import Rational
import Testing
import Threefry

enum `Threefry Tests` {}

extension `Threefry Tests` {
    @Suite
    struct `Threefry block contracts` {
        @Test
        func `The published known-answer vectors hold`() {
            #expect(
                Threefry.block(key: .init(0, 0), counter: .init(0, 0))
                    == .init(0xc2b6_e3a8_c2c6_9865, 0x6f81_ed42_f350_084d)
            )
            let ones = UInt64.max
            #expect(
                Threefry.block(key: .init(ones, ones), counter: .init(ones, ones))
                    == .init(0xe02c_b7c4_d95d_277a, 0xd066_33d0_893b_8b68)
            )
            #expect(
                Threefry.block(
                    key: .init(0xa409_3822_299f_31d0, 0x082e_fa98_ec4e_6c89),
                    counter: .init(0x243f_6a88_85a3_08d3, 0x1319_8a2e_0370_7344)
                ) == .init(0x263c_7d30_bb0f_0af1, 0x56be_8361_d331_1526)
            )
        }
    }
}

extension `Threefry Tests`.`Threefry block contracts` {
    @Test
    func `Distinct counters under one key give distinct blocks`() {
        let key = Threefry.Key(0x0123_4567_89ab_cdef, 0xfedc_ba98_7654_3210)
        var seen = Set<Threefry.Block>()
        for first in (0..<64 as Range<UInt64>) {
            for second in (0..<64 as Range<UInt64>) {
                seen.insert(Threefry.block(key: key, counter: .init(first, second)))
            }
        }
        #expect(seen.count == 4096)
    }

    @Test
    func `Every key word and counter word changes the block`() {
        let base = Threefry.block(key: .init(1, 2), counter: .init(3, 4))
        #expect(Threefry.block(key: .init(0, 2), counter: .init(3, 4)) != base)
        #expect(Threefry.block(key: .init(1, 0), counter: .init(3, 4)) != base)
        #expect(Threefry.block(key: .init(1, 2), counter: .init(0, 4)) != base)
        #expect(Threefry.block(key: .init(1, 2), counter: .init(3, 0)) != base)
        #expect(Threefry.block(key: .init(1, 2), counter: .init(3, 4)) == base)
    }

    @Test
    func `A block reads as sixteen bytes with each word little-endian`() {
        let block = Threefry.Block(0x0807_0605_0403_0201, 0x100f_0e0d_0c0b_0a09)
        #expect(block.bytes.count == 16)
        for offset in block.bytes.indices {
            #expect(block.bytes[offset] == UInt8(offset + 1))
        }
    }
}

extension `Threefry Tests` {
    @Suite
    struct `Threefry generator contracts` {
        private let key = Threefry.Key(0x243f_6a88_85a3_08d3, 0x1319_8a2e_0370_7344)

        private func bytes(_ count: Int, from generator: inout Threefry.Generator) -> [UInt8] {
            var result = [UInt8](repeating: 0, count: count)
            do {
                var span = result.mutableSpan
                var buffer = span.mutableBytes
                generator.fill(&buffer)
            }
            return result
        }

        @Test
        func `The byte stream is the blocks at successive indices of the stream`() {
            var generator = Threefry.Generator(key: key, stream: 7)
            let stream = bytes(48, from: &generator)
            for index in (0..<3) {
                let block = Threefry.block(key: key, counter: .init(UInt64(index), 7))
                for offset in (0..<16) {
                    #expect(stream[index * 16 + offset] == block.bytes[offset])
                }
            }
            #expect(generator.index == 3)
            #expect(generator.offset == 0)
        }

        @Test
        func `Splitting a fill into pieces gives the same bytes`() {
            var whole = Threefry.Generator(key: key)
            let expected = bytes(100, from: &whole)
            for pieces in [[100], [1, 99], [15, 1, 16, 17, 51], [0, 33, 0, 67], [16, 16, 16, 16, 16, 20]] {
                var generator = Threefry.Generator(key: key)
                var collected: [UInt8] = []
                for piece in pieces { collected += bytes(piece, from: &generator) }
                #expect(collected == expected)
                #expect(generator == whole)
            }
        }

        @Test
        func `Single bytes and 64-bit values read the same stream`() {
            var reference = Threefry.Generator(key: key)
            let expected = bytes(40, from: &reference)

            var single = Threefry.Generator(key: key)
            #expect((0..<40).map { _ in single.byte() } == expected)

            var words = Threefry.Generator(key: key)
            _ = words.byte()
            for word in (0..<4) {
                var value: UInt64 = 0
                for position in (0..<8) {
                    value |= UInt64(expected[1 + word * 8 + position]) << UInt64(position * 8)
                }
                #expect(words.next() == value)
            }
            #expect(words.index == 2)
            #expect(words.offset == 1)
        }

        @Test
        func `Starting at an index equals skipping to it`() {
            var skipped = Threefry.Generator(key: key, stream: 3)
            _ = bytes(16 * 5, from: &skipped)
            var direct = Threefry.Generator(key: key, stream: 3, index: 5)
            #expect(direct == skipped)
            #expect(bytes(32, from: &direct) == bytes(32, from: &skipped))
            #expect(direct.block(at: 9) == Threefry.block(key: key, counter: .init(9, 3)))
        }

        @Test
        func `Streams and keys are independent of each other`() {
            var first = Threefry.Generator(key: key, stream: 0)
            var second = Threefry.Generator(key: key, stream: 1)
            var other = Threefry.Generator(key: .init(key.first, key.second ^ 1), stream: 0)
            let a = bytes(32, from: &first)
            #expect(a != bytes(32, from: &second))
            #expect(a != bytes(32, from: &other))
        }

        @Test
        func `An empty fill changes nothing and the index wraps after its last block`() {
            var generator = Threefry.Generator(key: key, index: .max)
            let before = generator
            #expect(bytes(0, from: &generator).isEmpty)
            #expect(generator == before)
            let last = bytes(16, from: &generator)
            #expect(generator.index == 0)
            var start = Threefry.Generator(key: key)
            #expect(bytes(16, from: &generator) == bytes(16, from: &start))
            #expect(last != bytes(16, from: &start))
        }

        @Test
        func `The generator keeps the laws of Random.Generator`() throws {
            #expect(try Random.Laws.stream(Threefry.Generator(key: key)))
            #expect(try Random.Laws.fresh(Threefry.Generator(key: key)))
        }

        @Test
        func `The generator serves as a random source and as a standard generator`() throws {
            var source: any Random.Generator = Threefry.Generator(key: key)
            var buffer = [UInt8](repeating: 0, count: 8)
            do {
                var span = buffer.mutableSpan
                var bytes = span.mutableBytes
                try source.fill(&bytes)
            }
            var reference = Threefry.Generator(key: key)
            #expect(buffer == bytes(8, from: &reference))

            var first = Threefry.Generator(key: key)
            var second = Threefry.Generator(key: key)
            let draws = (0..<32).map { _ in Int.random(in: 0..<1000, using: &first) }
            #expect(draws == (0..<32).map { _ in Int.random(in: 0..<1000, using: &second) })
            #expect(Set(draws).count > 16)
        }
    }
}

extension `Threefry Tests`.`Threefry generator contracts` {
    @Test
    func `The generator reproduces the values recorded before buffering`() {
        var generator = Threefry.Generator(key: key, stream: 5)
        var values = (0..<6).map { _ in generator.next() }
        _ = generator.byte()
        values += (0..<5).map { _ in generator.next() }
        let filled = bytes(13, from: &generator)
        values += (0..<3).map { _ in generator.next() }
        #expect(
            values == [
                0xf5ec_2fa1_912a_744c, 0xc6ec_9a3e_3ccb_836b, 0xd39e_5724_e8be_0c58,
                0x03e0_0fe2_cce4_f4a2, 0xa780_f788_f483_2815, 0x2356_b8dd_befc_ef55,
                0x2cf5_4dfc_7370_3e13, 0x41c9_2b4c_70e8_3a5a, 0x7a60_e586_cba4_a416,
                0x8245_04c6_2fff_c422, 0xc826_3ee3_d938_986b, 0x04fd_ab11_5721_c541,
                0x19c8_108c_4ff0_b788, 0xb89a_9e88_9566_9020,
            ]
        )
        #expect(filled == [234, 244, 145, 222, 190, 201, 116, 195, 135, 110, 46, 108, 143])
        #expect(generator.index == 7)
        #expect(generator.offset == 14)
    }
}

extension `Threefry Tests`.`Threefry generator contracts` {
    @Test
    func `A 64-bit value from any offset is the next eight bytes`() {
        var reference = Threefry.Generator(key: key, stream: 2)
        let expected = bytes(64, from: &reference)
        for start in (0..<16) {
            var generator = Threefry.Generator(key: key, stream: 2)
            _ = bytes(start, from: &generator)
            for word in (0..<4) {
                var value: UInt64 = 0
                for position in (0..<8) {
                    value |= UInt64(expected[start + word * 8 + position]) << UInt64(position * 8)
                }
                #expect(generator.next() == value)
            }
        }
    }

    @Test
    func `A keyed draw is the generator for its triple without stepping`() {
        var stepped = Threefry.Generator(key: key, stream: 11)
        _ = (0..<6).map { _ in stepped.next() }
        var keyed = Threefry.Generator(key: key, stream: 11, index: 3)
        #expect(keyed == stepped)
        #expect((0..<9).map { _ in keyed.next() } == (0..<9).map { _ in stepped.next() })
        let block = Threefry.block(key: key, counter: .init(3, 11))
        var fresh = Threefry.Generator(key: key, stream: 11, index: 3)
        #expect(fresh.next() == block.first)
        #expect(fresh.next() == block.second)
    }
}

extension `Threefry Tests` {
    @Suite
    struct `Threefry keyed unit draws` {
        static let triples: [(key: Threefry.Key, stream: UInt64, index: UInt64)] = [
            (Threefry.Key(0, 0), 0, 0),
            (Threefry.Key(930, 5), 17, 3),
            (Threefry.Key(.max, 1), .max, .max),
        ]

        @Test
        func `A keyed draw is the first draw of the generator for the triple`() {
            for (key, stream, index) in Self.triples {
                var generator = Threefry.Generator(key: key, stream: stream, index: index)
                let draw: Double = Threefry.unit(key: key, stream: stream, index: index)
                #expect(draw == generator.unit(as: Double.self))
                var single = Threefry.Generator(key: key, stream: stream, index: index)
                #expect(Threefry.unit(key: key, stream: stream, index: index, as: Float.self) == single.unit(as: Float.self))
            }
        }

        @Test
        func `A keyed draw is the top bits of the first word of the block`() {
            for (key, stream, index) in Self.triples {
                let block = Threefry.block(key: key, counter: Threefry.Block(index, stream))
                let draw = Threefry.unit(key: key, stream: stream, index: index, as: Double.self)
                #expect(draw == Double(block.first >> 11) * 0x1p-53)
                #expect(draw >= 0 && draw < 1)
            }
        }
    }
}

extension `Threefry Tests`.`Threefry keyed unit draws` {
    @Test
    func `A keyed draw is the same on every platform`() {
        let draws = Self.triples.map { Threefry.unit(key: $0.key, stream: $0.stream, index: $0.index, as: Double.self) }
        #expect(
            draws == [0x18_56dc_7518_58d3, 0x1f_c277_ea26_1c6b, 0x18_6a62_ab8a_a14e].map { Double($0) * 0x1p-53 }
        )
    }

    @Test
    func `A word as a unit value is its top bits as a share of one`() {
        #expect(Threefry.unit(of: 0, as: Double.self) == 0)
        #expect(Threefry.unit(of: .max, as: Double.self) == 1 - 0x1p-53)
        #expect(Threefry.unit(of: .max, as: Float.self) == 1 - 0x1p-24)
        #expect(Threefry.unit(of: 0x8000_0000_0000_07ff, as: Double.self) == 0.5)
        let key = Threefry.Key(930, 5)
        var generator = Threefry.Generator(key: key, stream: 4)
        let block = generator.block(at: 0)
        #expect(block.units(as: Double.self) == (generator.unit(as: Double.self), generator.unit(as: Double.self)))
        #expect(block.units(as: Float.self).first == Threefry.unit(of: block.first, as: Float.self))
    }
}

extension `Threefry Tests` {
    @Suite
    struct `Threefry addressed draws` {
        private let draws = Threefry.Draws(key: .init(930, 5), item: 17, stream: 3)

        @Test
        func `Addressed draws are the same on every platform`() {
            #expect(
                (0..<6).map { draws.unit(at: $0, as: Double.self) }
                    == [
                        0x07_9988_3eea_4eb7, 0x0e_0e32_e8e6_a6b5, 0x05_5c1a_7cb4_67e2,
                        0x1d_6882_eaab_aa91, 0x18_c6eb_0c30_5f62, 0x04_1a26_ea66_93d2,
                    ].map { Double($0) * 0x1p-53 }
            )
            let far = Threefry.Draws(key: .init(.max, 1), item: .max, stream: 0xffff_ffff)
            #expect(
                [far.unit(at: 0x1_ffff_fffe, as: Double.self), far.unit(at: 0x1_ffff_ffff, as: Double.self)]
                    == [0x18_6a62_ab8a_a14e, 0x1f_7565_2938_9677].map { Double($0) * 0x1p-53 }
            )
        }

        @Test
        func `Draws two k and two k plus one are the words of one block`() {
            for pair in (0..<5 as Range<UInt64>) {
                let block = Threefry.block(key: draws.key, counter: .init(17, 3 << 32 + pair))
                #expect(draws.block(at: pair) == block)
                #expect(draws.unit(at: 2 * pair, as: Double.self) == Threefry.unit(of: block.first, as: Double.self))
                #expect(draws.unit(at: 2 * pair + 1, as: Double.self) == Threefry.unit(of: block.second, as: Double.self))
            }
        }

        @Test
        func `A pair is the two single draws it holds`() {
            for pair in (0..<5 as Range<UInt64>) {
                let double = draws.pair(at: pair, as: Double.self)
                #expect(double.first == draws.unit(at: 2 * pair, as: Double.self))
                #expect(double.second == draws.unit(at: 2 * pair + 1, as: Double.self))
                let float = draws.pair(at: pair, as: Float.self)
                #expect(float.first == draws.unit(at: 2 * pair, as: Float.self))
                #expect(float.second == draws.unit(at: 2 * pair + 1, as: Float.self))
            }
        }

        @Test
        func `Streams below two to the 32 and indices below two to the 33 address distinct draws`() {
            let streams: [UInt64] = [0, 1, 2, 0xffff_fffe, 0xffff_ffff]
            let indices: [UInt64] = [0, 1, 2, 3, 0x1_ffff_fffe, 0x1_ffff_ffff]
            var seen = Set<Double>()
            for item: UInt64 in [0, 1, .max] {
                for stream in streams {
                    let draws = Threefry.Draws(key: draws.key, item: item, stream: stream)
                    for index in indices { seen.insert(draws.unit(at: index, as: Double.self)) }
                }
            }
            #expect(seen.count == 3 * streams.count * indices.count)
        }

        @Test
        func `Beyond those ranges the stream and the index share the counter`() {
            let first = Threefry.Draws(key: draws.key, item: 17, stream: 0)
            let next = Threefry.Draws(key: draws.key, item: 17, stream: 1)
            #expect(first.unit(at: 1 << 33, as: Double.self) == next.unit(at: 0, as: Double.self))
        }

        @Test
        func `The draws of an item are the generator layout with the item as index`() {
            for pair in (0..<3 as Range<UInt64>) {
                var generator = Threefry.Generator(key: draws.key, stream: 3 << 32 + pair, index: 17)
                let pairs = draws.pair(at: pair, as: Double.self)
                #expect(pairs.first == generator.unit(as: Double.self))
                #expect(pairs.second == generator.unit(as: Double.self))
                #expect(
                    pairs.first == Threefry.unit(key: draws.key, stream: 3 << 32 + pair, index: 17, as: Double.self)
                )
            }
        }
    }
}

extension `Threefry Tests` {
    @Suite
    struct `Threefry derived keys` {
        @Test
        func `a derived key moves the first word on by its stream, wrapping, and keeps the second`() {
            #expect(Threefry.Key(1, 2).derived(3) == Threefry.Key(4, 2))
            #expect(Threefry.Key(.max, 2).derived(1) == Threefry.Key(0, 2))
        }
    }
}

extension `Threefry Tests`.`Threefry generator contracts` {
    @Test
    func `Sequential reads move on one block for every sixteen bytes, however they are split`() {
        var generator = Threefry.Generator(key: key, stream: 6)
        #expect(generator.index == 0)
        #expect(generator.offset == 0)
        _ = generator.byte()
        _ = generator.next()
        _ = bytes(7, from: &generator)
        #expect(generator.index == 1)
        #expect(generator.offset == 0)
        _ = bytes(20, from: &generator)
        _ = generator.next()
        _ = generator.byte()
        _ = generator.byte()
        _ = bytes(1, from: &generator)
        #expect(generator.index == 2)
        #expect(generator.offset == 15)
        var fresh = Threefry.Generator(key: key, stream: 6, index: 2)
        _ = bytes(15, from: &fresh)
        #expect(generator == fresh)
    }

    @Test
    func `Reading a block by its index leaves the generator where it was`() {
        var generator = Threefry.Generator(key: key, stream: 8)
        _ = bytes(21, from: &generator)
        let before = generator
        #expect(generator.block(at: 40) == Threefry.block(key: key, counter: .init(40, 8)))
        #expect(generator.block(at: 0) == Threefry.block(key: key, counter: .init(0, 8)))
        #expect(generator == before)
        var reference = before
        #expect(bytes(16, from: &generator) == bytes(16, from: &reference))
    }

    @Test
    func `Generators are equal exactly when key, stream and position are, and equal ones give the same bytes`() {
        var first = Threefry.Generator(key: key, stream: 1, index: 4)
        var second = Threefry.Generator(key: key, stream: 1, index: 4)
        #expect(first == second)
        #expect(first.hashValue == second.hashValue)
        #expect(first != Threefry.Generator(key: .init(key.first ^ 1, key.second), stream: 1, index: 4))
        #expect(first != Threefry.Generator(key: key, stream: 2, index: 4))
        #expect(first != Threefry.Generator(key: key, stream: 1, index: 5))
        var moved = first
        _ = moved.byte()
        #expect(moved != first)
        #expect(bytes(40, from: &first) == bytes(40, from: &second))
        #expect(first == second)
        #expect(first.hashValue == second.hashValue)
    }
}

extension `Threefry Tests`.`Threefry generator contracts` {
    @Test
    func `A value in a range, an index below a count and a chance each read one unit draw`() {
        var units = Threefry.Generator(key: key, stream: 8)
        var values = units
        var indices = units
        var chances = units
        for _ in (0..<64) {
            let unit = units.unit(as: Double.self)
            #expect(values.value(in: -2.0...6.0) == -2 + 8 * unit)
            #expect(indices.index(below: 10) == UInt64(unit * 10))
            #expect(chances.occurs(probability: 0.25) == (unit < 0.25))
        }
        #expect(values == units && indices == units && chances == units)
        #expect(indices.index(below: 1) == 0)
        let (never, always) = (chances.occurs(probability: 0.0), chances.occurs(probability: 1.0))
        #expect(!never && always)
    }
}

extension `Threefry Tests`.`Threefry derived keys` {
    @Test
    func `a key made from one seed holds it in its first word, and its second word stays as it was`() {
        #expect(Threefry.Key(seed: 7) == Threefry.Key(7, 0x5EED))
    }
}

extension `Threefry Tests` {
    fileprivate static func spread(_ numerator: Int, _ denominator: Int) throws(Threefry.Jitter.Spread.Error) -> Threefry.Jitter.Spread {
        try Threefry.Jitter.Spread(ratio(numerator, denominator))
    }

    fileprivate static func ratio(_ numerator: Int, _ denominator: Int) -> Rational {
        do throws(Rational.Error) {
            return try Rational(numerator: numerator, denominator: denominator)
        } catch {
            preconditionFailure("The tests divide by no zero")
        }
    }
}

extension `Threefry Tests` {
    @Suite
    struct Jitter {
        fileprivate static let key = Threefry.Key(0x0123_4567_89AB_CDEF, 0xFEDC_BA98_7654_3210)

        @Test
        func `A key's weights are pinned: one plus the spread times the draw in 1024ths from minus to plus one`() throws {
            let jitter = Threefry.Jitter(key: Self.key, spread: try `Threefry Tests`.spread(1, 2))
            let expected: [(Int, Int)] = [(711, 1024), (1125, 1024), (453, 512), (35, 32), (599, 512), (747, 1024), (617, 1024)]
            #expect((0...6).allSatisfy { jitter.weight(at: UInt64($0)) == `Threefry Tests`.ratio(expected[$0].0, expected[$0].1) })
            #expect(Array(jitter.prefix(4)) == (1...4).map { jitter.weight(at: UInt64($0)) })
        }

        @Test
        func `A weight takes the keyed unit draw down to a multiple of 1/1024, on its own stream`() throws {
            for stream in [UInt64(0), 3] {
                let spread = `Threefry Tests`.ratio(3, 4)
                let jitter = Threefry.Jitter(key: Self.key, spread: try Threefry.Jitter.Spread(spread), stream: stream)
                #expect(
                    (UInt64(0)..<256).allSatisfy { index in
                        let drawn = Threefry.unit(key: Self.key, stream: stream, index: index, as: Double.self)
                        let steps = Swift.min(Int((drawn * 1024).rounded(.down)), 1023)
                        return jitter.weight(at: index) == 1 + spread * `Threefry Tests`.ratio(2 * steps - 1024, 1024)
                    }
                )
            }
            let other = Threefry.Jitter(key: Self.key, spread: try `Threefry Tests`.spread(1, 2), stream: 1)
            let first = Threefry.Jitter(key: Self.key, spread: try `Threefry Tests`.spread(1, 2))
            #expect((1...8).map { other.weight(at: UInt64($0)) } != (1...8).map { first.weight(at: UInt64($0)) })
        }

        @Test
        func `Weights stay within the spread of one, and no spread is equal weights`() throws {
            let spread = `Threefry Tests`.ratio(2, 5)
            let jitter = Threefry.Jitter(key: Threefry.Key(7, 9), spread: try Threefry.Jitter.Spread(spread))
            #expect(jitter.prefix(500).allSatisfy { $0 >= 1 - spread && $0 < 1 + spread })
            let (none, full) = (try Threefry.Jitter.Spread(0), try Threefry.Jitter.Spread(1))
            #expect(Threefry.Jitter(key: Threefry.Key(7, 9), spread: none).prefix(50).allSatisfy { $0 == 1 })
            #expect(Threefry.Jitter(key: Threefry.Key(7, 9), spread: full).prefix(500).allSatisfy { $0 >= 0 })
        }

        @Test
        func `The half spread is the spread of one half`() throws {
            #expect(Threefry.Jitter.Spread.half == (try `Threefry Tests`.spread(1, 2)))
        }

        @Test
        func `A spread outside zero to one is refused, and its bounds are taken`() throws {
            #expect(try Threefry.Jitter.Spread(0).share == 0)
            #expect(try Threefry.Jitter.Spread(1).share == 1)
            for share in [`Threefry Tests`.ratio(-1, 1024), `Threefry Tests`.ratio(1025, 1024)] {
                #expect(throws: Threefry.Jitter.Spread.Error.outside(share)) { try Threefry.Jitter.Spread(share) }
            }
        }
    }
}

extension `Threefry Tests`.`Threefry generator contracts` {
    @Test
    func `An index below a count is the word's exact share of the count, and there is none below zero`() {
        var words = Threefry.Generator(key: key, stream: 9)
        var indices = words
        for count in [1, 2, 3, 1 << 53 + 1, .max - 1, .max] as [UInt64] {
            for _ in (0..<32) {
                let index = indices.index(below: count)
                #expect(index == UInt64((UInt128(words.next()) * UInt128(count)) >> 64))
                #expect(index.map { $0 < count } == true)
            }
        }
        let before = indices
        #expect(indices.index(below: 0) == nil)
        #expect(indices == before)
    }
}

extension `Threefry Tests`.`Threefry keyed unit draws` {
    @Test
    func `A unit value takes as many top bits as its type holds exactly`() {
        for word in [0, 1, 1 << 10, 1 << 11, 1 << 40, 1 << 53, 1 << 63, .max - 1, .max] as [UInt64] {
            #expect(Threefry.unit(of: word, as: Double.self) == Double(sign: .plus, exponent: -53, significand: Double(word >> 11)))
            #expect(Threefry.unit(of: word, as: Float.self) == Float(sign: .plus, exponent: -24, significand: Float(word >> 40)))
            #if arch(x86_64) && !os(Windows)
                #expect(Threefry.unit(of: word, as: Float80.self) == Float80(sign: .plus, exponent: -64, significand: Float80(word)))
            #endif
        }
    }
}

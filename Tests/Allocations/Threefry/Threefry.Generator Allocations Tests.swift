#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Threefry

    extension Allocations {
        @Test
        func `Threefry.Generator.fill(_:) makes no allocation`() {
            Self.record("Threefry.Generator.fill(_:)", expected: 0) {
                var generator = Threefry.Generator(key: Threefry.Key(seed: 7), stream: 1, index: 3)
                var buffer = InlineArray<21, UInt8>(repeating: 0)
                var span = buffer.mutableSpan
                var bytes = span.mutableBytes
                generator.fill(&bytes)
                Benchmark.consume(buffer[20])
            }
        }
    }
#endif

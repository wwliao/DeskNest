// Deterministic gestures for tests and feature demos. The desktop uses system randomness.
struct TestRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64 = 12345) { state = seed }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

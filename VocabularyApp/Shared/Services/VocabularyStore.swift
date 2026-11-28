import Foundation

/// Loads the bundled word list and picks "the word for a moment in time".
///
/// The pick is deterministic: the same level + interval + date always gives the
/// same word. That way the app, the widget and notifications agree without
/// having to sync any state.
final class VocabularyStore: @unchecked Sendable {
    static let shared = VocabularyStore()

    private let wordsByLevel: [Level: [VocabularyWord]]
    private let wordsByID: [String: VocabularyWord]

    init(bundle: Bundle = .main) {
        let words: [VocabularyWord]
        if let url = bundle.url(forResource: "words", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([VocabularyWord].self, from: data) {
            words = decoded
        } else {
            assertionFailure("words.json missing from bundle target membership")
            words = [.sample]
        }
        wordsByLevel = Dictionary(grouping: words, by: \.level)
            .mapValues { Self.shuffled($0, seed: 2026) }
        wordsByID = Dictionary(words.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func words(for level: Level) -> [VocabularyWord] {
        wordsByLevel[level] ?? []
    }

    func word(id: String) -> VocabularyWord? {
        wordsByID[id]
    }

    /// The word shown during the interval slot that contains `date`.
    func word(for date: Date, level: Level, interval: WordInterval) -> VocabularyWord {
        let list = words(for: level)
        guard !list.isEmpty else { return .sample }
        let slot = Int(floor(date.timeIntervalSince1970 / interval.seconds))
        return list[((slot % list.count) + list.count) % list.count]
    }

    /// Start of the slot that contains `date`.
    func slotStart(for date: Date, interval: WordInterval) -> Date {
        let slot = floor(date.timeIntervalSince1970 / interval.seconds)
        return Date(timeIntervalSince1970: slot * interval.seconds)
    }

    // Stable shuffle so the order doesn't change between launches.
    private static func shuffled(_ words: [VocabularyWord], seed: UInt64) -> [VocabularyWord] {
        var generator = SplitMix64(seed: seed)
        return words.sorted { $0.id < $1.id }.shuffled(using: &generator)
    }
}

private struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

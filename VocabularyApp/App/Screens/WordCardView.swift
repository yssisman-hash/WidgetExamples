import SwiftUI
import Translation

/// The word card: word + speaker, IPA in parentheses, definition, one example.
/// Tapping the card translates the definition and example on device.
struct WordCardView: View {
    let word: VocabularyWord

    @State private var showsTranslation = false
    @State private var translationConfig: TranslationSession.Configuration?
    @State private var translatedDefinition: String?
    @State private var translatedExample: String?
    @State private var translationFailed = false

    private let speech = SpeechService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            if let definition = word.definition {
                Text(definition)
                    .font(.body)
            }
            if let example = word.example {
                Text("“\(example)”")
                    .font(.body.italic())
                    .foregroundStyle(.secondary)
            }
            if word.definition == nil, word.example == nil {
                // The spreadsheet has no definitions or examples yet.
                Text("Definition and example coming soon.")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }

            Divider()

            if showsTranslation {
                translationSection
            } else {
                Label("Tap to see the Turkish translation", systemImage: "character.bubble")
                    .font(.footnote)
                    .foregroundStyle(.tint)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background.secondary, in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
        .onTapGesture { toggleTranslation() }
        .accessibilityAction(named: showsTranslation ? "Hide translation" : "Show translation") {
            toggleTranslation()
        }
        // Runs whenever translationConfig is set or invalidated.
        .translationTask(translationConfig) { session in
            await translate(using: session)
        }
        .onChange(of: word.id) {
            showsTranslation = false
            translatedDefinition = nil
            translatedExample = nil
            translationConfig = nil
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(word.word)
                    .font(.largeTitle.bold())
                Button {
                    speech.speak(word.word)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.title3)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel("Play pronunciation")
            }
            if let ipa = word.ipaInParentheses {
                Text(ipa)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var translationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let meaning = word.meaningTR {
                Text(meaning)
                    .font(.headline)
            }
            if let translatedDefinition {
                Text(translatedDefinition)
            }
            if let translatedExample {
                Text("“\(translatedExample)”")
                    .italic()
                    .foregroundStyle(.secondary)
            }
            if translationFailed {
                Text("Translation isn't available right now. Check that the Turkish language is downloaded in Settings › Apps › Translate.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func toggleTranslation() {
        withAnimation(.snappy) { showsTranslation.toggle() }
        guard showsTranslation, translatedDefinition == nil, translatedExample == nil else { return }
        guard word.definition != nil || word.example != nil else { return }
        if translationConfig == nil {
            translationConfig = .init(
                source: Locale.Language(identifier: "en"),
                target: Locale.Language(identifier: "tr")
            )
        } else {
            translationConfig?.invalidate()
        }
    }

    private func translate(using session: TranslationSession) async {
        let sources = [word.definition, word.example].compactMap { $0 }
        let requests = sources.enumerated().map {
            TranslationSession.Request(sourceText: $0.element, clientIdentifier: "\($0.offset)")
        }
        do {
            // First use may show a system prompt to download the language model.
            let responses = try await session.translations(from: requests)
            translationFailed = false
            for response in responses {
                if response.sourceText == word.definition {
                    translatedDefinition = response.targetText
                } else if response.sourceText == word.example {
                    translatedExample = response.targetText
                }
            }
        } catch {
            translationFailed = true
        }
    }
}

#Preview {
    WordCardView(word: .sample).padding()
}

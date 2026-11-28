import SwiftUI
import WidgetKit

extension DailyWordWidget {
    struct EntryView: View {
        @Environment(\.widgetFamily) private var family
        let entry: Entry

        private var word: VocabularyWord { entry.word }

        var body: some View {
            content
                .widgetURL(DeepLink.url(forWordID: word.id))
                .containerBackground(.fill.tertiary, for: .widget)
        }

        @ViewBuilder
        private var content: some View {
            switch family {
            case .accessoryInline:
                Text("\(word.word) · \(word.meaningTR ?? "")")
            case .accessoryRectangular:
                VStack(alignment: .leading) {
                    Text(word.word).font(.headline)
                    if let ipa = word.ipaInParentheses { Text(ipa).font(.caption) }
                    Text(word.definition ?? word.meaningTR ?? "")
                        .font(.caption)
                        .lineLimit(1)
                }
            case .systemSmall:
                VStack(alignment: .leading, spacing: 4) {
                    levelBadge
                    Spacer(minLength: 0)
                    Text(word.word)
                        .font(.title2.bold())
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    if let ipa = word.ipaInParentheses {
                        Text(ipa).font(.caption).foregroundStyle(.secondary)
                    }
                    Text(word.definition ?? word.meaningTR ?? "")
                        .font(.caption)
                        .lineLimit(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(word.word).font(.title2.bold())
                        if let ipa = word.ipaInParentheses {
                            Text(ipa).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        levelBadge
                    }
                    if let definition = word.definition {
                        Text(definition).font(.subheadline).lineLimit(2)
                    } else if let meaning = word.meaningTR {
                        Text(meaning).font(.subheadline)
                    }
                    if let example = word.example {
                        Text("“\(example)”")
                            .font(.caption.italic())
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        private var levelBadge: some View {
            Text(word.level.title)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.tint.opacity(0.2), in: .capsule)
        }
    }
}

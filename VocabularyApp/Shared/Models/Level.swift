import AppIntents
import Foundation

enum Level: String, Codable, CaseIterable, Identifiable, Sendable {
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"

    var id: String { rawValue }

    var title: String { rawValue }

    var subtitle: String {
        switch self {
        case .a2: "Elementary"
        case .b1: "Intermediate"
        case .b2: "Upper intermediate"
        case .c1: "Advanced"
        }
    }
}

// Lets the widget's "Edit Widget" sheet offer a level picker (AppIntentConfiguration).
extension Level: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Level"

    static let caseDisplayRepresentations: [Level: DisplayRepresentation] = [
        .a2: "A2 · Elementary",
        .b1: "B1 · Intermediate",
        .b2: "B2 · Upper intermediate",
        .c1: "C1 · Advanced",
    ]
}

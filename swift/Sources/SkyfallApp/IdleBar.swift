import Foundation
import SkyfallL10n

/// What is left of the bar while nothing goes on.
enum IdleBar: String, CaseIterable {
    /// The small round icon.
    case icon
    /// Nothing; the menu bar extra stays.
    case hidden
    /// The whole bar, as long as Skyfall listens or may act in every app.
    case open

    static let defaultsKey = "skyfall.idleBar"

    static func saved(in defaults: UserDefaults = .standard) -> IdleBar {
        defaults.string(forKey: defaultsKey).flatMap(Self.init) ?? .icon
    }

    func save(in defaults: UserDefaults = .standard) { defaults.set(rawValue, forKey: Self.defaultsKey) }

    func title(l10n: L10n) -> String { l10n.string("idleBar." + rawValue, table: .settings) }

    func detail(l10n: L10n) -> String { l10n.string("idleBar." + rawValue + ".detail", table: .settings) }
}

enum BarPresentation: String, CaseIterable {
    case classic = "Classic", ambient = "Ambient", invisible = "Invisible"
    static let key = "Skyfall.barPresentation"
    static var saved: Self {
        Self(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .ambient
    }
    var detail: String {
        switch self {
        case .classic: "Full request bar and card. Choose the idle appearance below."
        case .ambient: "Hidden at rest. Show the orb during work and the card for answers."
        case .invisible: "Keep the cursor and prompts. Hide spoken answers and the activity orb."
        }
    }
}

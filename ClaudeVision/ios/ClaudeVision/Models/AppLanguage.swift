import Foundation

/// The language the app runs in. Picking one in Settings switches the on-screen text,
/// speech recognition, the iPhone fallback voice, Home Assistant and the language
/// Claude replies in, without restarting the app.
enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case spanish = "es"
    case portuguese = "pt-BR"
    case italian = "it"
    case french = "fr"
    case german = "de"

    var id: String { rawValue }

    /// Each language's own name, so you can find yours whatever the app is showing.
    var nativeName: String {
        switch self {
        case .english: return "English"
        case .spanish: return "Español (Argentina)"
        case .portuguese: return "Português (Brasil)"
        case .italian: return "Italiano"
        case .french: return "Français"
        case .german: return "Deutsch"
        }
    }

    /// Locale for speech recognition and the iPhone voice.
    var speechLocale: String {
        switch self {
        case .english: return "en-US"
        case .spanish: return "es-AR"
        case .portuguese: return "pt-BR"
        case .italian: return "it-IT"
        case .french: return "fr-FR"
        case .german: return "de-DE"
        }
    }

    /// Language code sent to Home Assistant's Assist and to the Mac with each message.
    var code: String { rawValue }

    /// Set from the config whenever it changes; read by L() and the word lists.
    static var current: AppLanguage = .english

    // A static let is built once, safely, even when L() runs off the main thread.
    private static let bundles: [AppLanguage: Bundle] = Dictionary(uniqueKeysWithValues: allCases.map { lang in
        (lang, Bundle.main.path(forResource: lang.rawValue, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main)
    })

    /// The compiled translations for this language (Localizable.xcstrings → <code>.lproj).
    var bundle: Bundle { Self.bundles[self] ?? .main }
}

/// The on-screen text for `english` in the current language. The English text is the
/// key, so anything without a translation (like a custom mode's name) shows as is.
func L(_ english: String) -> String {
    guard AppLanguage.current != .english else { return english }
    return AppLanguage.current.bundle.localizedString(forKey: english, value: english, table: nil)
}

/// Same, with printf-style arguments: L("Active: %@", name).
func L(_ english: String, _ args: CVarArg...) -> String {
    String(format: L(english), arguments: args)
}

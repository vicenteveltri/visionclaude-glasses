import Foundation
import Security

/// Fast path for plain home commands ("turn off desk lamp").
///
/// Each sentence first goes to Home Assistant's built-in Assist agent, which
/// matches commands against device names locally in well under a second. If it
/// recognizes and handles the sentence, that's the answer. If it doesn't
/// (no match, unknown device, error, timeout), the caller sends the sentence to
/// Claude instead, with the glasses image, so "turn off that lamp" still works.
struct HomeAssistantClient {
    struct Result {
        let speech: String
    }

    /// Word lists for one language. Each language keeps its own, so a word that's
    /// harmless in one (Italian "mi", German "das") can't trip up another.
    private struct Words {
        var questionStarts: Set<String> = []
        /// Words about the user's own life; with a question, the sentence goes to Claude.
        var personal: Set<String> = []
        /// Point at something in view by themselves, so the camera turns on.
        var strong: Set<String> = []
        /// "that" + one of `things` ("that lamp") also turns the camera on.
        var that: Set<String> = []
        var things: Set<String> = []
        /// Need the glasses image, but too common to turn the camera on by themselves.
        var pointing: Set<String> = []
    }

    private static func words(for language: AppLanguage) -> Words {
        switch language {
        case .english:
            return Words(
                questionStarts: ["what", "what's", "whats", "when", "when's", "where", "where's", "who", "who's", "why",
                    "how", "how's", "is", "are", "do", "does", "did", "will", "can", "should", "which", "am"],
                personal: ["my", "i", "i'm", "me", "game", "practice", "schedule", "calendar", "shift", "work", "working",
                    "class", "school", "meeting", "event", "appointment", "tomorrow", "tonight", "week", "weekend",
                    "email", "text", "texts", "reminder", "reminders", "plex", "movie", "show"],
                strong: ["this", "these", "those", "look", "looking", "see", "seeing", "remember"],
                that: ["that"],
                things: ["lamp", "light", "lights", "thing", "one", "device", "speaker", "tv", "switch", "plug", "room"],
                pointing: ["that", "that's", "here", "it", "it's", "them", "there"])
        case .spanish:
            // No "me": it's in most commands ("¿me prendés la luz?"), which belong to the fast path.
            return Words(
                questionStarts: ["qué", "que", "cuándo", "cuando", "dónde", "donde", "quién", "quien", "por", "cómo", "como",
                    "cuál", "cual", "cuánto", "cuanto", "cuántos", "cuantos", "a", "tengo", "hay", "es", "está", "esta", "va"],
                personal: ["mi", "mis", "tengo", "partido", "práctica", "practica", "entrenamiento", "horario", "agenda",
                    "calendario", "turno", "trabajo", "laburo", "clase", "escuela", "colegio", "facultad", "reunión",
                    "reunion", "evento", "cita", "mañana", "noche", "semana", "finde", "mail", "mails", "correo",
                    "mensaje", "mensajes", "recordatorio", "recordatorios", "película", "pelicula", "serie"],
                strong: ["esto", "este", "esta", "estos", "estas", "mirá", "mira", "ver", "veo", "ves", "viendo", "mirando",
                    "mirame", "fijate", "acordate", "acá", "aca"],
                that: ["ese", "esa", "esos", "esas"],
                things: ["lámpara", "lampara", "luz", "luces", "cosa", "aparato", "parlante", "tele", "enchufe", "llave",
                    "pieza", "cuarto"],
                pointing: ["eso", "ese", "esa", "esos", "esas", "ahí", "ahi", "allá", "alla"])
        case .portuguese:
            return Words(
                questionStarts: ["o", "que", "quando", "onde", "quem", "por", "como", "qual", "quais", "quanto", "quantos",
                    "tenho", "tem", "é", "está", "vai"],
                personal: ["meu", "minha", "meus", "minhas", "tenho", "jogo", "treino", "horário", "horario", "agenda",
                    "calendário", "calendario", "turno", "trabalho", "aula", "escola", "faculdade", "reunião", "reuniao",
                    "evento", "consulta", "amanhã", "amanha", "noite", "semana", "email", "emails", "mensagem",
                    "mensagens", "lembrete", "lembretes", "filme", "série", "serie"],
                strong: ["isto", "isso", "este", "esta", "estes", "estas", "olha", "olhe", "olhando", "ver", "vejo", "vê",
                    "vendo", "lembra", "lembre", "aqui"],
                that: ["esse", "essa", "esses", "essas", "aquele", "aquela"],
                things: ["lâmpada", "lampada", "luz", "luzes", "coisa", "aparelho", "caixa", "tv", "televisão", "tomada",
                    "interruptor", "quarto", "sala"],
                pointing: ["esse", "essa", "aquilo", "aquele", "aquela", "aí", "ali", "lá"])
        case .italian:
            // No "mi": it's in most commands ("mi accendi la luce?").
            return Words(
                questionStarts: ["che", "cosa", "quando", "dove", "chi", "perché", "perche", "come", "quale", "quali",
                    "quanto", "quanti", "ho", "c'è", "è", "sta", "va"],
                personal: ["mio", "mia", "miei", "mie", "ho", "partita", "allenamento", "orario", "agenda", "calendario",
                    "turno", "lavoro", "lezione", "scuola", "università", "universita", "riunione", "evento",
                    "appuntamento", "domani", "stasera", "sera", "settimana", "weekend", "email", "mail", "messaggio",
                    "messaggi", "promemoria", "film", "serie"],
                strong: ["questo", "questa", "questi", "queste", "guarda", "guardi", "guardando", "vedi", "vedo", "vedendo",
                    "ricorda", "ricordati", "qui", "qua"],
                that: ["quel", "quella", "quello", "quei", "quelle"],
                things: ["lampada", "luce", "luci", "cosa", "dispositivo", "cassa", "altoparlante", "tv", "televisione",
                    "presa", "interruttore", "stanza", "camera"],
                pointing: ["quello", "quella", "quel", "lì", "là", "li"])
        case .french:
            // No "me"/"m'": they're in most commands ("tu m'allumes la lumière ?").
            return Words(
                questionStarts: ["qu'est", "que", "quoi", "quand", "où", "qui", "pourquoi", "comment", "quel", "quelle",
                    "quels", "quelles", "combien", "est", "j'ai", "y", "va"],
                personal: ["mon", "ma", "mes", "j'ai", "match", "entraînement", "entrainement", "horaire", "agenda",
                    "calendrier", "travail", "boulot", "cours", "école", "ecole", "fac", "réunion", "reunion",
                    "événement", "evenement", "rendez", "demain", "soir", "semaine", "weekend", "mail", "mails", "email",
                    "message", "messages", "rappel", "rappels", "film", "série", "serie"],
                strong: ["ceci", "regarde", "regardez", "regardant", "vois", "voit", "souviens", "ici"],
                that: ["ce", "cet", "cette", "ces"],
                things: ["lampe", "lumière", "lumiere", "lumières", "truc", "chose", "appareil", "enceinte", "télé", "tele",
                    "tv", "prise", "interrupteur", "pièce", "piece", "chambre"],
                pointing: ["ça", "ca", "cela", "celui", "celle", "là"])
        case .german:
            // No "das"/"die"/"der": they're articles in most commands ("mach das Licht aus").
            return Words(
                questionStarts: ["was", "wann", "wo", "wer", "warum", "wie", "welche", "welcher", "welches", "habe", "hab",
                    "ist", "sind", "gibt", "wird", "kann", "soll"],
                personal: ["mein", "meine", "meinen", "meinem", "meiner", "ich", "habe", "spiel", "training", "zeitplan",
                    "kalender", "schicht", "arbeit", "unterricht", "schule", "uni", "meeting", "besprechung", "termin",
                    "morgen", "abend", "woche", "wochenende", "email", "mail", "mails", "nachricht", "nachrichten",
                    "erinnerung", "erinnerungen", "film", "serie"],
                strong: ["dies", "diese", "dieser", "dieses", "diesen", "schau", "guck", "sieh", "siehst", "sehe",
                    "erinnere", "hier"],
                that: ["jene", "jener", "jenes"],
                things: ["lampe", "licht", "lichter", "ding", "gerät", "lautsprecher", "fernseher", "tv", "steckdose",
                    "schalter", "zimmer", "raum"],
                pointing: ["da", "dort", "drüben"])
        }
    }

    private static func tokens(_ text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.letters.union(CharacterSet(charactersIn: "'")).inverted)
            .filter { !$0.isEmpty }
    }

    /// Questions about the user's own life ("what time is my dentist appointment") go to Claude: Home Assistant's
    /// matcher is fuzzy and answers those with the current time.
    static func isPersonalQuestion(_ text: String) -> Bool {
        let w = words(for: AppLanguage.current)
        let words = tokens(text)
        guard let first = words.first else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let isQuestion = w.questionStarts.contains(first) || trimmed.hasSuffix("?") || trimmed.hasPrefix("¿")
        guard isQuestion else { return false }
        return !Set(words).isDisjoint(with: w.personal)
    }

    /// Narrower than needsVision: only phrases that clearly point at something in view,
    /// so the camera turns on by itself for "turn off that lamp" but not "is it going to rain".
    static func pointsAtSomething(_ text: String) -> Bool {
        let w = words(for: AppLanguage.current)
        let words = tokens(text)
        if !Set(words).isDisjoint(with: w.strong) { return true }
        for (i, word) in words.enumerated() where w.that.contains(word) && i + 1 < words.count && w.things.contains(words[i + 1]) {
            return true
        }
        return AppLanguage.current == .english && words.contains("here") && words.contains("in")
    }

    /// Sentences that point at something ("turn that off", "lights in here",
    /// "this is the floor lamp") need the glasses image, so they skip the fast
    /// path and go straight to Claude.
    static func needsVision(_ text: String) -> Bool {
        let w = words(for: AppLanguage.current)
        return !Set(tokens(text)).isDisjoint(with: w.strong.union(w.pointing))
    }

    let baseURL: URL
    let token: String
    var timeout: TimeInterval = 2.5

    /// Returns the spoken reply when Home Assistant handled the sentence,
    /// or nil when Claude should take it.
    func handle(_ text: String) async -> Result? {
        var request = URLRequest(url: baseURL.appendingPathComponent("api/conversation/process"))
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "text": text,
            "language": AppLanguage.current.code,
            // The built-in agent only: local intent matching, no LLM, so it's fast
            // and says "no match" instead of guessing.
            "agent_id": "conversation.home_assistant",
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = timeout
        cfg.timeoutIntervalForResource = timeout
        cfg.waitsForConnectivity = false
        let session = URLSession(configuration: cfg)
        defer { session.finishTasksAndInvalidate() }

        let started = Date()
        do {
            let (data, response) = try await session.data(for: request)
            let ms = Int(Date().timeIntervalSince(started) * 1000)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                print("[HA] HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0) in \(ms) ms → Claude")
                return nil
            }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let resp = json["response"] as? [String: Any],
                  let type = resp["response_type"] as? String else { return nil }
            let speech = ((resp["speech"] as? [String: Any])?["plain"] as? [String: Any])?["speech"] as? String ?? ""
            if type == "action_done" || type == "query_answer" {
                print("[HA] \(type) in \(ms) ms")
                return Result(speech: speech.isEmpty ? "Done." : speech)
            }
            let code = (resp["data"] as? [String: Any])?["code"] as? String ?? type
            print("[HA] not handled (\(code)) in \(ms) ms → Claude")
            return nil
        } catch {
            let ns = error as NSError
            print("[HA] \(ns.domain) \(ns.code) after \(Int(Date().timeIntervalSince(started) * 1000)) ms → Claude")
            return nil
        }
    }
}

/// The Home Assistant token lives in the iOS Keychain, not in UserDefaults.
enum HomeAssistantToken {
    private static let service = "visionclaude.homeassistant"
    private static let account = "token"

    static func load() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func save(_ token: String) {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(base as CFDictionary)
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(trimmed.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }
}

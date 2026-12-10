import Foundation

struct ClaudeConfig: Codable {
    var gatewayHost: String = ""  // your Mac's LAN IP, shown on the dashboard
    var gatewayPort: Int = 18790
    var videoFrameInterval: TimeInterval = 1.0
    var videoJPEGQuality: Double = 0.85
    var speechPauseThreshold: TimeInterval = 2.0
    var elevenLabsAPIKey: String = ""
    var elevenLabsVoiceId: String = "21m00Tcm4TlvDq8ikWAM" // Rachel (default)
    var channelToken: String = ""
    /// Optional second address for the same Mac, used when the home host can't be
    /// reached, e.g. the Mac's Tailscale name (my-mac.tailnet.ts.net) for use away from home.
    var awayHost: String = ""
    /// Home Assistant address, e.g. http://homeassistant.local:8123 or your
    /// server's Tailscale name. Blank = off. The token is in the Keychain.
    var homeAssistantURL: String = ""
    /// Try Home Assistant's own command matching before Claude.
    var homeAssistantFirst: Bool = true
    /// Filming a demo: camera stays on and requests send after a shorter pause.
    var filmingMode: Bool = false
    /// Home Assistant speech engine to speak replies with (e.g. a Fish Audio
    /// voice, "tts.my_voice"). Blank = ElevenLabs if set, else the iPhone voice.
    var homeAssistantVoice: String = ""
    /// "always": every sentence is sent. "wake": only sentences starting with
    /// "Hey Claude" (or the wake word), right after a glasses button press, or as
    /// a quick follow-up to a reply.
    var listenMode: String = "always"
    var wakeWord: String = "Claude"
    /// AppLanguage code: the app's text, speech recognition, voice and Claude's replies.
    var language: String = AppLanguage.english.rawValue

    var appLanguage: AppLanguage { AppLanguage(rawValue: language) ?? .english }

    /// Host with whitespace, any scheme, path, or ":port" stripped, so a pasted
    /// "http://192.168.1.20:18790/" can't crash URL building.
    var cleanHost: String { Self.clean(gatewayHost) }
    var cleanAwayHost: String { Self.clean(awayHost) }

    static func clean(_ raw: String) -> String {
        var h = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let r = h.range(of: "://") { h = String(h[r.upperBound...]) }
        if let slash = h.firstIndex(of: "/") { h = String(h[..<slash]) }
        if h.filter({ $0 == ":" }).count == 1, let colon = h.firstIndex(of: ":") { h = String(h[..<colon]) }
        return h
    }

    /// False when the host is blank or points at the phone itself (localhost),
    /// which can never reach the Mac.
    static func isUsable(_ cleaned: String) -> Bool {
        let loopback: Set<String> = ["", "localhost", "127.0.0.1", "::1", "0.0.0.0"]
        return !loopback.contains(cleaned.lowercased())
    }

    var hostIsUsable: Bool { Self.isUsable(cleanHost) }
    var awayHostIsUsable: Bool { Self.isUsable(cleanAwayHost) }
    /// At least one of the two hosts can be tried.
    var anyHostIsUsable: Bool { hostIsUsable || awayHostIsUsable }

    /// Same settings, pointed at a different host.
    func using(host: String) -> ClaudeConfig {
        var c = self
        c.gatewayHost = host
        return c
    }

    var hostProblem: String {
        cleanHost.isEmpty
            ? L("Enter your Mac's IP address in Settings → Host (it's shown on the dashboard at http://localhost:18790 on your Mac).")
            : L("\"%@\" is this iPhone, not your Mac. Enter your Mac's IP address in Settings → Host (shown on the dashboard).", cleanHost)
    }

    /// Normalized Home Assistant base URL (adds http:// and :8123 when missing).
    var homeAssistantBaseURL: URL? {
        var raw = homeAssistantURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        if !raw.contains("://") { raw = "http://" + raw }
        while raw.hasSuffix("/") { raw.removeLast() }
        guard var comps = URLComponents(string: raw), let host = comps.host, !host.isEmpty else { return nil }
        if comps.port == nil && comps.scheme == "http" { comps.port = 8123 }
        comps.path = ""
        return comps.url
    }

    var trimmedToken: String { channelToken.trimmingCharacters(in: .whitespacesAndNewlines) }

    var safePort: Int { (1...65535).contains(gatewayPort) ? gatewayPort : 18790 }

    var baseURL: URL {
        URL(string: "http://\(cleanHost.isEmpty ? "127.0.0.1" : cleanHost):\(safePort)") ?? URL(string: "http://127.0.0.1:18790")!
    }

    var wsURL: URL {
        var comps = URLComponents()
        comps.scheme = "ws"
        comps.host = cleanHost.isEmpty ? "127.0.0.1" : cleanHost
        comps.port = safePort
        comps.path = "/ws"
        // The token goes in the Authorization header (ClaudeBridge), not the URL,
        // because iOS includes the URL in error messages and logs.
        return comps.url ?? URL(string: "ws://127.0.0.1:18790/ws")!
    }

    var chatURL: URL { baseURL.appendingPathComponent("chat") }
    var healthURL: URL { baseURL.appendingPathComponent("health") }
    var toolsURL: URL { baseURL.appendingPathComponent("tools") }

    // MARK: - Persistence

    private static let storageKey = "ClaudeConfig"

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    static func load() -> ClaudeConfig {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let config = try? JSONDecoder().decode(ClaudeConfig.self, from: data) else {
            return ClaudeConfig()
        }
        // Set before any view or manager builds its first text.
        AppLanguage.current = config.appLanguage
        return config
    }
}

// Decoding in an extension keeps the memberwise/default initializers, and
// decodeIfPresent lets settings saved by an older build (without newer keys) still load.
extension ClaudeConfig {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        gatewayHost = try c.decodeIfPresent(String.self, forKey: .gatewayHost) ?? gatewayHost
        gatewayPort = try c.decodeIfPresent(Int.self, forKey: .gatewayPort) ?? gatewayPort
        videoFrameInterval = try c.decodeIfPresent(TimeInterval.self, forKey: .videoFrameInterval) ?? videoFrameInterval
        videoJPEGQuality = try c.decodeIfPresent(Double.self, forKey: .videoJPEGQuality) ?? videoJPEGQuality
        speechPauseThreshold = try c.decodeIfPresent(TimeInterval.self, forKey: .speechPauseThreshold) ?? speechPauseThreshold
        // 1.5 s (the old default) cut people off mid-thought; move it to the new default.
        if speechPauseThreshold == 1.5 { speechPauseThreshold = 2.0 }
        elevenLabsAPIKey = try c.decodeIfPresent(String.self, forKey: .elevenLabsAPIKey) ?? elevenLabsAPIKey
        elevenLabsVoiceId = try c.decodeIfPresent(String.self, forKey: .elevenLabsVoiceId) ?? elevenLabsVoiceId
        channelToken = try c.decodeIfPresent(String.self, forKey: .channelToken) ?? channelToken
        awayHost = try c.decodeIfPresent(String.self, forKey: .awayHost) ?? awayHost
        homeAssistantURL = try c.decodeIfPresent(String.self, forKey: .homeAssistantURL) ?? homeAssistantURL
        homeAssistantFirst = try c.decodeIfPresent(Bool.self, forKey: .homeAssistantFirst) ?? homeAssistantFirst
        filmingMode = try c.decodeIfPresent(Bool.self, forKey: .filmingMode) ?? filmingMode
        homeAssistantVoice = try c.decodeIfPresent(String.self, forKey: .homeAssistantVoice) ?? homeAssistantVoice
        listenMode = try c.decodeIfPresent(String.self, forKey: .listenMode) ?? listenMode
        wakeWord = try c.decodeIfPresent(String.self, forKey: .wakeWord) ?? wakeWord
        language = try c.decodeIfPresent(String.self, forKey: .language) ?? language
    }
}

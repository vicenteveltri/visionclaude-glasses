import SwiftUI

struct SettingsView: View {
    @Binding var config: ClaudeConfig
    @Binding var activeFrameSource: FrameSourceType
    let isConnected: Bool
    let frameSourceStatus: FrameSourceStatus
    let rayBanManager: RayBanManager
    @ObservedObject var modeManager: ModeManager
    let onConnect: () -> Void
    let onDisconnect: () -> Void
    let onConnectGlasses: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var testResult: String?
    @State private var isTesting = false
    @State private var showRayBanInstructions = false
    @State private var showAddCustomMode = false
    @State private var haToken: String = HomeAssistantToken.load()
    @State private var haTestResult: String?
    @State private var haVoices: [(id: String, name: String)] = []

    // Anthropic brand accent
    private let accentColor = Color(red: 232/255, green: 123/255, blue: 53/255)

    var body: some View {
        NavigationStack {
            List {
                // -- Connection Status --
                connectionStatusSection

                // -- Server Settings --
                serverSection
                homeAssistantSection

                // -- Voice & Speech --
                voiceSection
                elevenLabsSection

                // -- Meta Ray-Ban Glasses --
                rayBanSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.large)
            .tint(accentColor)
            .sheet(isPresented: $showRayBanInstructions) {
                RayBanInstructionsView()
            }
            .sheet(isPresented: $showAddCustomMode) {
                AddCustomModeView(modeManager: modeManager)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Listo") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        if isConnected { onDisconnect() } else { onConnect() }
                        dismiss()
                    } label: {
                        Text(isConnected ? "Desconectar" : "Conectar")
                            .fontWeight(.semibold)
                    }
                    .tint(isConnected ? .red : accentColor)
                }
            }
        }
    }

    // MARK: - Connection Status

    private var connectionStatusSection: some View {
        Section {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isConnected ? .green.opacity(0.15) : .red.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: isConnected ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(isConnected ? .green : .red)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(isConnected ? "Conectado" : "Desconectado")
                        .font(.headline)
                    Text(isConnected ? "El servidor responde" : "Tocá Conectar para iniciar la sesión")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Circle()
                    .fill(isConnected ? .green : .red)
                    .frame(width: 10, height: 10)
                    .shadow(color: isConnected ? .green.opacity(0.5) : .clear, radius: 4)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Server Settings

    private var serverSection: some View {
        Section {
            HStack(spacing: 14) {
                settingIcon("server.rack", color: .blue)
                Text("Servidor")
                Spacer()
                TextField("IP de la Mac, ej. 192.168.1.20", text: $config.gatewayHost)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 14) {
                settingIcon("globe", color: .blue)
                Text("Servidor afuera")
                Spacer()
                TextField("Opcional: tu-mac.tailnet.ts.net", text: $config.awayHost)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 14) {
                settingIcon("number", color: .blue)
                Text("Puerto")
                Spacer()
                TextField("18790", text: Binding(
                    get: { String(config.gatewayPort) },
                    set: { config.gatewayPort = Int($0) ?? 18790 }
                ))
                    .multilineTextAlignment(.trailing)
                    .keyboardType(.numberPad)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 14) {
                settingIcon("key.fill", color: .blue)
                Text("Token del canal")
                Spacer()
                SecureField("pegá el token", text: $config.channelToken)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            // Test Connection Button
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                testConnection()
            } label: {
                HStack(spacing: 14) {
                    settingIcon("bolt.horizontal.circle.fill", color: accentColor)

                    Text("Probar conexión")
                        .foregroundStyle(.primary)

                    Spacer()

                    if isTesting {
                        ProgressView()
                            .tint(accentColor)
                    } else if let result = testResult {
                        HStack(spacing: 4) {
                            Image(systemName: result.contains("OK") ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(result.contains("OK") ? .green : .red)
                            Text(result)
                                .font(.caption)
                                .foregroundStyle(result.contains("OK") ? .green : .red)
                        }
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        } header: {
            Label("Conexión con la Mac", systemImage: "network")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Home Assistant

    private var homeAssistantSection: some View {
        Section {
            HStack(spacing: 14) {
                settingIcon("house.fill", color: .orange)
                Text("Dirección")
                Spacer()
                TextField("server.tailnet.ts.net:8123", text: $config.homeAssistantURL)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 14) {
                settingIcon("key.fill", color: .orange)
                Text("Token de acceso")
                Spacer()
                SecureField("token de larga duración", text: $haToken)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: haToken) { _, newValue in HomeAssistantToken.save(newValue) }
            }

            HStack(spacing: 14) {
                settingIcon("waveform", color: .orange)
                Picker("Voz", selection: $config.homeAssistantVoice) {
                    Text("iPhone / ElevenLabs").tag("")
                    ForEach(haVoices, id: \.id) { v in Text(v.name).tag(v.id) }
                    if !config.homeAssistantVoice.isEmpty && !haVoices.contains(where: { $0.id == config.homeAssistantVoice }) {
                        Text(config.homeAssistantVoice).tag(config.homeAssistantVoice)
                    }
                }
            }
            .task(id: config.homeAssistantURL + haToken) { await loadHAVoices() }

            Toggle(isOn: $config.homeAssistantFirst) {
                HStack(spacing: 14) {
                    settingIcon("bolt.fill", color: .orange)
                    Text("Probar Home Assistant primero")
                }
            }

            Button {
                testHomeAssistant()
            } label: {
                HStack(spacing: 14) {
                    settingIcon("checkmark.seal.fill", color: .orange)
                    Text("Probar Home Assistant").foregroundStyle(.primary)
                    Spacer()
                    if let r = haTestResult {
                        Text(r).font(.caption).foregroundStyle(r.hasPrefix("OK") ? .green : .red)
                    }
                }
            }
        } header: {
            Label("Home Assistant", systemImage: "house")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    /// Lists Home Assistant's speech engines (tts.* entities) for the Voice picker.
    private func loadHAVoices() async {
        guard let base = config.homeAssistantBaseURL, !haToken.isEmpty else { haVoices = []; return }
        var req = URLRequest(url: base.appendingPathComponent("api/states"))
        req.timeoutInterval = 5
        req.setValue("Bearer \(haToken.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let states = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return }
        haVoices = states.compactMap { st in
            guard let id = st["entity_id"] as? String, id.hasPrefix("tts.") else { return nil }
            let name = (st["attributes"] as? [String: Any])?["friendly_name"] as? String ?? id
            return (id, name)
        }.sorted { $0.name < $1.name }
    }

    private func testHomeAssistant() {
        haTestResult = "…"
        Task {
            guard let base = config.homeAssistantBaseURL, !haToken.isEmpty else {
                haTestResult = "Falta la dirección o el token"
                return
            }
            var req = URLRequest(url: base.appendingPathComponent("api/"))
            req.timeoutInterval = 5
            req.setValue("Bearer \(haToken.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
            do {
                let (_, resp) = try await URLSession.shared.data(for: req)
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                haTestResult = code == 200 ? "OK" : (code == 401 ? "Token rechazado" : "HTTP \(code)")
            } catch {
                haTestResult = "No responde"
            }
        }
    }

    // MARK: - Modes Section

    private var modesSection: some View {
        Section {
            // Active mode display
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(modeManager.activeMode.swiftColor.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: modeManager.activeMode.icon)
                        .font(.system(size: 18))
                        .foregroundStyle(modeManager.activeMode.swiftColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Activo: \(modeManager.activeMode.name)")
                        .font(.headline)
                    Text(modeManager.activeMode.systemPrompt.prefix(60) + "...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.vertical, 2)

            // Built-in modes with visibility toggles
            ForEach(VisionMode.builtInModes) { mode in
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(mode.swiftColor.opacity(0.15))
                            .frame(width: 30, height: 30)
                        Image(systemName: mode.icon)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(mode.swiftColor)
                    }
                    Text(mode.name)
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { modeManager.isBuiltInModeVisible(mode.id) },
                        set: { _ in modeManager.toggleBuiltInModeVisibility(id: mode.id) }
                    ))
                    .labelsHidden()
                }
            }

            // Custom modes (swipe to delete)
            let customModes = modeManager.allModes.filter { !$0.isBuiltIn }
            if !customModes.isEmpty {
                ForEach(customModes) { mode in
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(mode.swiftColor.opacity(0.15))
                                .frame(width: 30, height: 30)
                            Image(systemName: mode.icon)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(mode.swiftColor)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(mode.name)
                                .font(.body)
                            Text("Personalizado")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(mode.swiftColor.opacity(0.6))
                    }
                }
                .onDelete { indexSet in
                    for index in indexSet {
                        let mode = customModes[index]
                        modeManager.deleteCustomMode(id: mode.id)
                    }
                }
            }

            // Add Custom Mode button
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showAddCustomMode = true
            } label: {
                HStack(spacing: 14) {
                    settingIcon("plus.circle.fill", color: accentColor)
                    Text("Agregar modo personalizado")
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        } header: {
            Label("Modos de visión", systemImage: "eye.circle")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Camera Source

    private var cameraSection: some View {
        Section {
            Picker("Fuente", selection: $activeFrameSource) {
                ForEach(FrameSourceType.allCases) { source in
                    Label(source.label, systemImage: source.icon)
                        .tag(source)
                }
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

            HStack(spacing: 14) {
                settingIcon("camera.badge.ellipsis", color: .purple)
                Text("Estado")
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(frameStatusDotColor)
                        .frame(width: 8, height: 8)
                    Text(frameSourceStatus.label)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    settingIcon("timer", color: .purple)
                    Text("Intervalo entre fotos")
                    Spacer()
                    Text("\(config.videoFrameInterval, specifier: "%.1f")s")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $config.videoFrameInterval, in: 0.5...5.0, step: 0.5)
                    .tint(accentColor)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    settingIcon("photo.badge.checkmark", color: .purple)
                    Text("Calidad JPEG")
                    Spacer()
                    Text("\(Int(config.videoJPEGQuality * 100))%")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $config.videoJPEGQuality, in: 0.1...1.0, step: 0.1)
                    .tint(accentColor)
            }
        } header: {
            Label("Cámara", systemImage: "camera")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Ray-Ban Section

    private var rayBanSection: some View {
        Section {
            Toggle(isOn: $config.filmingMode) {
                HStack(spacing: 14) {
                    settingIcon("video.fill", color: .red)
                    Text("Modo filmación")
                }
            }

            // Device row
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(accentColor.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: "eyeglasses")
                        .font(.system(size: 18))
                        .foregroundStyle(accentColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(rayBanManager.glassesName)
                        .font(.body)
                    if activeFrameSource == .rayBan {
                        Text("Transmisión: \(frameSourceStatus.label)")
                            .font(.caption)
                            .foregroundStyle(frameSourceStatus.isConnected ? .green : accentColor)
                    }
                }

                Spacer()

                if rayBanManager.hasActiveDevice {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Vinculados")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(.vertical, 2)

            // Registration status
            HStack(spacing: 14) {
                settingIcon("person.badge.key", color: .mint)
                Text("Registro")
                Spacer()
                Text(rayBanManager.isRegistered ? "Registrada" : "Sin registrar")
                    .font(.subheadline)
                    .foregroundStyle(rayBanManager.isRegistered ? .green : accentColor)
            }

            // Connect button
            if !rayBanManager.isRegistered {
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    onConnectGlasses()
                } label: {
                    HStack(spacing: 14) {
                        settingIcon("link.circle.fill", color: accentColor)
                        Text("Conectar anteojos con Meta AI")
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            // Setup instructions
            Button {
                showRayBanInstructions = true
            } label: {
                HStack(spacing: 14) {
                    settingIcon("book.closed.fill", color: .indigo)
                    Text("Instrucciones de configuración")
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        } header: {
            Label("Anteojos Meta Ray-Ban", systemImage: "eyeglasses")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Voice Section

    private var voiceSection: some View {
        Section {
            HStack(spacing: 14) {
                settingIcon("ear", color: .green)
                Picker("Escuchar", selection: $config.listenMode) {
                    Text("Siempre").tag("always")
                    Text("Palabra clave o botón").tag("wake")
                }
            }

            if config.listenMode == "wake" {
                HStack(spacing: 14) {
                    settingIcon("text.bubble", color: .green)
                    Text("Palabra clave")
                    Spacer()
                    TextField("Claude", text: $config.wakeWord)
                        .multilineTextAlignment(.trailing)
                        .autocorrectionDisabled()
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    settingIcon("waveform", color: .green)
                    Text("Pausa para enviar")
                    Spacer()
                    Text("\(config.speechPauseThreshold, specifier: "%.1f")s")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $config.speechPauseThreshold, in: 0.5...3.0, step: 0.5)
                    .tint(accentColor)
            }

            HStack(spacing: 14) {
                settingIcon("speaker.wave.3.fill", color: .green)
                Text("Voz que habla")
                Spacer()
                Text(config.homeAssistantVoice.isEmpty ? "iPhone" : "Home Assistant")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.fill.tertiary, in: Capsule())
            }
        } header: {
            Label("Voz y habla", systemImage: "mic.circle")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - ElevenLabs Section

    private var elevenLabsSection: some View {
        Section {
            HStack(spacing: 14) {
                settingIcon("key.fill", color: .cyan)
                Text("API key")
                Spacer()
                SecureField("API key de ElevenLabs", text: $config.elevenLabsAPIKey)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }

            if !config.elevenLabsAPIKey.isEmpty {
                let isCustom = !ElevenLabsVoice.allVoices.contains { $0.id == config.elevenLabsVoiceId }
                let selectedVoice = ElevenLabsVoice.voice(for: config.elevenLabsVoiceId)

                // Voice picker (Navigation-style for better UX)
                Picker(selection: $config.elevenLabsVoiceId) {
                    ForEach(ElevenLabsVoice.allVoices) { voice in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(voice.name)
                                    .font(.body)
                                Text(voice.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tag(voice.id)
                    }
                    if isCustom {
                        Text("Personalizado").tag(config.elevenLabsVoiceId)
                    }
                } label: {
                    HStack(spacing: 14) {
                        settingIcon("person.wave.2.fill", color: .cyan)
                        Text("Voz")
                        Spacer()
                        Text(isCustom ? "Personalizada" : selectedVoice.name)
                            .foregroundStyle(.secondary)
                    }
                }

                // Any voice from the ElevenLabs library, e.g. one with an Argentine accent
                HStack(spacing: 14) {
                    settingIcon("number", color: .cyan)
                    Text("ID de voz")
                    Spacer()
                    TextField("pegá un ID de voz", text: $config.elevenLabsVoiceId)
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .foregroundStyle(.secondary)
                }
                .onChange(of: config.elevenLabsVoiceId) { _, newValue in
                    let voice = ElevenLabsVoice.voice(for: newValue)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    print("[Settings] Voice changed to: \(voice.name)")
                }
            }
        } header: {
            Label("Voz de ElevenLabs", systemImage: "waveform.circle")
                .textCase(nil)
                .font(.subheadline.weight(.semibold))
        }
    }

    // MARK: - Helpers

    private func settingIcon(_ name: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(color.opacity(0.15))
                .frame(width: 30, height: 30)
            Image(systemName: name)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(color)
        }
    }

    private var frameStatusDotColor: Color {
        switch frameSourceStatus {
        case .connected: return .green
        case .connecting: return .yellow
        case .error: return .red
        default: return .gray
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil

        Task {
            do {
                let bridge = ClaudeBridge(config: config)
                let health = try await bridge.checkHealth()
                testResult = "OK (\(health.status), \(bridge.activeRoute))"
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch {
                testResult = "Falló"
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
            isTesting = false
        }
    }
}

// MARK: - Add Custom Mode Sheet

struct AddCustomModeView: View {
    @ObservedObject var modeManager: ModeManager
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedIcon = "star.fill"
    @State private var selectedColor = "#E87B35"
    @State private var systemPrompt = ""
    @State private var quickActionsText = ""

    private let accentColor = Color(red: 232/255, green: 123/255, blue: 53/255)

    // Grid of common SF Symbols for the icon picker
    private let iconOptions: [String] = [
        "star.fill", "heart.fill", "flame.fill", "leaf.fill",
        "hammer.fill", "paintbrush.fill", "wrench.fill", "scissors",
        "cart.fill", "bag.fill", "creditcard.fill", "house.fill",
        "building.2.fill", "car.fill", "airplane", "bus.fill",
        "cross.case.fill", "stethoscope", "pill.fill", "syringe.fill",
        "book.fill", "graduationcap.fill", "pencil", "ruler.fill",
        "music.note", "film.fill", "camera.fill", "photo.fill",
        "gamecontroller.fill", "sportscourt.fill", "figure.walk", "dumbbell.fill",
        "cup.and.saucer.fill", "fork.knife", "wineglass.fill", "birthday.cake.fill",
        "pawprint.fill", "globe", "map.fill", "location.fill",
        "magnifyingglass", "lightbulb.fill", "antenna.radiowaves.left.and.right", "wifi",
        "lock.fill", "key.fill", "shield.fill", "checkmark.seal.fill",
        "chart.bar.fill", "chart.pie.fill", "function", "number"
    ]

    // Preset colors for the color picker
    private let colorOptions: [String] = [
        "#E87B35", "#EF4444", "#F59E0B", "#EAB308",
        "#22C55E", "#06B6D4", "#3B82F6", "#6366F1",
        "#A855F7", "#EC4899", "#F43F5E", "#84CC16"
    ]

    var body: some View {
        NavigationStack {
            Form {
                // Name
                Section("Nombre del modo") {
                    TextField("ej. Cocinero, Jardinero, Profe", text: $name)
                }

                // Icon
                Section("Ícono") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                        ForEach(iconOptions, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                Image(systemName: icon)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(selectedIcon == icon ? .white : .primary)
                                    .frame(width: 36, height: 36)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(selectedIcon == icon ? previewColor : Color(.systemGray5))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Color
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(colorOptions, id: \.self) { hex in
                            let color = hexToColor(hex)
                            Button {
                                selectedColor = hex
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(color)
                                        .frame(width: 36, height: 36)
                                    if selectedColor == hex {
                                        Circle()
                                            .strokeBorder(.white, lineWidth: 2.5)
                                            .frame(width: 36, height: 36)
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // System Prompt
                Section {
                    TextEditor(text: $systemPrompt)
                        .frame(minHeight: 100)
                        .font(.body)
                } header: {
                    Text("Instrucciones para Claude")
                }

                // Quick Actions
                Section {
                    TextField("¿Qué es esto?, Revisá el estado, Leé la etiqueta", text: $quickActionsText)
                } header: {
                    Text("Acciones rápidas (separadas por comas)")
                }

                // Preview
                Section("Vista previa") {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(previewColor.opacity(0.15))
                                .frame(width: 40, height: 40)
                            Image(systemName: selectedIcon)
                                .font(.system(size: 20, weight: .medium))
                                .foregroundStyle(previewColor)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name.isEmpty ? "Modo sin nombre" : name)
                                .font(.headline)
                            Text(systemPrompt.isEmpty ? "Sin instrucciones" : String(systemPrompt.prefix(50)) + "...")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .navigationTitle("Nuevo modo personalizado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Guardar") {
                        saveMode()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || systemPrompt.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private var previewColor: Color {
        hexToColor(selectedColor)
    }

    private func hexToColor(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return .orange }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }

    private func saveMode() {
        let actions = quickActionsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        modeManager.addCustomMode(
            name: name.trimmingCharacters(in: .whitespaces),
            icon: selectedIcon,
            color: selectedColor,
            prompt: systemPrompt.trimmingCharacters(in: .whitespaces),
            quickActions: actions
        )

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

// MARK: - Ray-Ban Setup Instructions Sheet

struct RayBanInstructionsView: View {
    @Environment(\.dismiss) private var dismiss
    private let accentColor = Color(red: 232/255, green: 123/255, blue: 53/255)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(accentColor.opacity(0.15))
                                .frame(width: 56, height: 56)
                            Image(systemName: "eyeglasses")
                                .font(.system(size: 28))
                                .foregroundStyle(accentColor)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Configurar Meta Ray-Ban")
                                .font(.title2.bold())
                            Text("Configuración del modo desarrollador")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.bottom, 4)

                    Divider()

                    // Prerequisites
                    sectionHeader("Requisitos", icon: "checkmark.circle")
                    bulletPoint("Anteojos Meta Ray-Ban o Ray-Ban Display")
                    bulletPoint("La app Meta AI instalada en este iPhone")
                    bulletPoint("Los anteojos vinculados y conectados con la app Meta AI")
                    linkButton("Bajar la app Meta AI", url: "https://apps.apple.com/app/meta-ai/id1662457680")

                    Divider()

                    // Step-by-step
                    sectionHeader("Paso 1: vinculá los anteojos", icon: "wave.3.right")
                    stepView(1, "Abrí la app Meta AI en el iPhone")
                    stepView(2, "Entrá con tu cuenta de Meta")
                    stepView(3, "Seguí los pasos de la app para conectar los anteojos por Bluetooth")
                    stepView(4, "Fijate que los anteojos estén actualizados (la app Meta AI te avisa si hace falta)")

                    Divider()

                    sectionHeader("Paso 2: activá el modo desarrollador", icon: "wrench.and.screwdriver")
                    stepView(5, "En la app Meta AI, andá a:\nAjustes → Información de la app, y tocá 5 veces el número de versión")
                    stepView(6, "Activá el modo desarrollador para tus anteojos (se puede desactivar solo después de actualizar Meta AI o el firmware)")
                    stepView(7, "Reiniciá los anteojos con el interruptor: apagalos, esperá 5 segundos y prendelos")

                    Divider()

                    sectionHeader("Paso 3: conectalos en VisionClaude", icon: "eyeglasses")
                    stepView(8, "Volvé a VisionClaude")
                    stepView(9, "Tocá \"Conectar anteojos con Meta AI\" y aprobá VisionClaude en la app Meta AI")
                    stepView(10, "De vuelta en VisionClaude, elegí Meta Ray-Ban como cámara")
                    stepView(11, "La primera vez, Meta AI pide permiso para la cámara: tocá Permitir. Tené puestos los anteojos con las patillas abiertas")
                    stepView(12, "Una vez conectados, vas a ver la cámara de los anteojos en VisionClaude")

                    Divider()

                    sectionHeader("Si algo falla", icon: "questionmark.circle")
                    bulletPoint("\"Dispositivo no disponible\" o \"la sesión se corta\": apagá y prendé los anteojos con el interruptor y volvé a elegir Meta Ray-Ban")
                    bulletPoint("Falla el registro: fijate que el modo desarrollador siga activado en Meta AI (las actualizaciones lo pueden apagar). Meta AI admite una sola app en modo desarrollador a la vez")
                    bulletPoint("No encuentra los anteojos: tienen que estar prendidos, con las patillas abiertas y conectados a este iPhone en Meta AI")
                    bulletPoint("Los anteojos piden actualización: abrí Meta AI e instalá el firmware nuevo (el SDK de Meta necesita la versión V130 o posterior)")
                    bulletPoint("La app no abre después de una semana: con un Apple ID gratis hay que volver a firmarla cada 7 días; corré ./setup.sh de nuevo con el iPhone conectado")
                    linkButton("Documentación de DAT para desarrolladores", url: "https://wearables.developer.meta.com/docs/develop/")
                    linkButton("SDK de Meta en GitHub", url: "https://github.com/meta/meta-wearables-dat-ios")

                    Spacer(minLength: 40)
                }
                .padding(20)
            }
            .navigationTitle("Configurar Ray-Ban")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(accentColor)
    }

    private func bulletPoint(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "circle.fill")
                .font(.system(size: 5))
                .foregroundStyle(accentColor)
                .padding(.top, 7)
            Text(text)
                .font(.body)
        }
        .padding(.leading, 4)
    }

    private func stepView(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(accentColor)
                    .frame(width: 28, height: 28)
                Text("\(number)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
            Text(text)
                .font(.body)
        }
        .padding(.leading, 4)
    }

    private func linkButton(_ title: String, url: String) -> some View {
        Link(destination: URL(string: url)!) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.up.right.square")
                Text(title)
            }
            .font(.subheadline)
            .foregroundStyle(accentColor)
        }
        .padding(.leading, 18)
    }
}

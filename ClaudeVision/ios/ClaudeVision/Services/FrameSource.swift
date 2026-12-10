import Foundation
import Combine

enum FrameSourceType: String, CaseIterable, Identifiable {
    case iPhone = "iPhone Camera"
    case rayBan = "Meta Ray-Ban"

    var id: String { rawValue }

    // rawValue is saved in UserDefaults, so the on-screen name lives here.
    var label: String { L(rawValue) }

    var icon: String {
        switch self {
        case .iPhone: return "camera.fill"
        case .rayBan: return "eyeglasses"
        }
    }
}

@MainActor
protocol FrameSource: AnyObject {
    var latestFrame: Data? { get }
    var isRunning: Bool { get }
    var sourceType: FrameSourceType { get }
    var connectionStatus: FrameSourceStatus { get }
    func start() throws
    func stop()
    func consumeFrame() -> Data?
}

enum FrameSourceStatus {
    case disconnected
    case connecting
    case connected
    case error(String)

    var label: String {
        switch self {
        case .disconnected: return L("Disconnected")
        case .connecting: return L("Connecting...")
        case .connected: return L("Connected")
        case .error(let msg): return L("Error: %@", msg)
        }
    }

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}

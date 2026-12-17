import Foundation

@objc(FamilyRulesHelperXPCProtocol)
protocol FamilyRulesHelperXPCProtocol {
    func ping(_ reply: @escaping (String) -> Void)
    func updateAgentStatus(_ payload: Data, reply: @escaping (String) -> Void)
    func fetchLifecycleStatus(_ reply: @escaping (Data?, String?) -> Void)
    func fetchPlaybackSnapshot(_ reply: @escaping (Data?, String?) -> Void)
    func executeDeviceAction(_ payload: Data, reply: @escaping (String?, String?) -> Void)
}

enum HelperXPC {
    static let serviceName = "com.familyrules.agent.helper"
}

struct HelperRegistrationPayload: Codable, Equatable, Sendable {
    let serverURL: String
    let username: String
    let instanceId: String
    let instanceToken: String
    let instanceName: String
}

struct AgentStatusPayload: Codable, Equatable, Sendable {
    let registration: HelperRegistrationPayload
    let agentBundleIdentifier: String
    let lastObservedDeviceState: String
    let sentAt: Date
}

struct HelperLifecycleStatusPayload: Codable, Equatable, Sendable {
    let lastHeartbeatAt: Date?
    let lastObservedDeviceState: String
    let lastActionDescription: String?
}

struct HelperPlaybackSnapshotPayload: Codable, Equatable, Sendable {
    let identifier: String
    let name: String?
    let pid: Int32?
    let isPlaying: Bool
}

enum HelperDeviceAction: String, Codable, Equatable, Sendable {
    case lockScreen = "LOCK_SCREEN"
    case logout = "LOGOUT"
    case switchUser = "SWITCH_USER"
    case terminateApp = "TERMINATE_APP"
}

struct HelperDeviceActionRequest: Codable, Equatable, Sendable {
    let action: HelperDeviceAction
    let targetIdentifier: String?
    let requestedAt: Date

    init(action: HelperDeviceAction, targetIdentifier: String? = nil, requestedAt: Date) {
        self.action = action
        self.targetIdentifier = targetIdentifier
        self.requestedAt = requestedAt
    }
}

struct StateCountdownPresentation: Equatable, Sendable {
    let title: String
    let message: String
    let secondsRemaining: Int
}

enum LifecycleStateBridge {
    static func normalize(_ rawValue: String) -> String {
        let state = rawValue.uppercased()
        switch state {
        case "LOCK_SCREEN", "LOCKED":
            return "FULL_DEVICE_BLOCK"
        case "LOCK_SCREEN_WITH_TIMEOUT", "LOCKED_WITH_COUNTDOWN":
            return "FULL_DEVICE_BLOCK_WITH_TIMEOUT"
        case "LOGGED_OUT":
            return "LOGOUT"
        case "LOGGED_OUT_WITH_COUNTDOWN":
            return "LOGOUT_WITH_TIMEOUT"
        default:
            return state
        }
    }

    static func helperAction(for rawValue: String) -> HelperDeviceAction? {
        switch normalize(rawValue) {
        // Deprecated server states still switch user for existing rules.
        case "LOGOUT", "LOGOUT_WITH_TIMEOUT":
            return .switchUser
        default:
            return nil
        }
    }
}

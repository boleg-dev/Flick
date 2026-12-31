import Foundation
import Combine

struct Feedback: Encodable, Equatable {
    enum Kind: String, CaseIterable, Encodable {
        case bug, suggestion, other
    }

    static let characterLimit = 2000

    let id: UUID
    let kind: Kind
    let message: String
    let appVersion: String?
    let macOSVersion: String?
}

enum FeedbackError: LocalizedError {
    case invalid, busy, rateLimited, unavailable

    var errorDescription: String? {
        switch self {
        case .invalid: "Check your message and try again."
        case .busy: "Still processing your message. Try again in a minute."
        case .rateLimited: "Too many reports. Try again later."
        case .unavailable: "Couldn’t confirm delivery. Try again in a moment."
        }
    }
}

enum FeedbackClient {
    static let endpoint = URL(string: "https://flick-feedback.pages.dev/v1/feedback")!

    static func request(for feedback: Feedback) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Flick Feedback", forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONEncoder().encode(feedback)
        return request
    }

    static func send(_ feedback: Feedback) async throws {
        let config = URLSessionConfiguration.ephemeral
        config.urlCredentialStorage = nil
        config.httpCookieStorage = nil
        config.urlCache = nil
        config.timeoutIntervalForResource = 35
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }

        let (_, response) = try await session.data(for: request(for: feedback), delegate: RejectRedirects())
        try validate(status: (response as? HTTPURLResponse)?.statusCode)
    }

    static func validate(status: Int?) throws {
        switch status {
        case 204: return
        case 400, 413: throw FeedbackError.invalid
        case 409: throw FeedbackError.busy
        case 429: throw FeedbackError.rateLimited
        default: throw FeedbackError.unavailable
        }
    }

    private final class RejectRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
}

@MainActor
final class FeedbackForm: ObservableObject {
    @Published var kind: Feedback.Kind = .other { didSet { edited() } }
    @Published var message = "" { didSet { edited() } }
    @Published var includeVersions = false { didSet { edited() } }
    @Published private(set) var sending = false
    @Published private(set) var sent = false
    @Published private(set) var error: String?

    private var submissionID = UUID()
    private let deliver: (Feedback) async throws -> Void
    let appVersion: String?
    let macOSVersion: String

    init(appVersion: String? = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
         deliver: @escaping (Feedback) async throws -> Void = FeedbackClient.send) {
        self.appVersion = appVersion
        let os = ProcessInfo.processInfo.operatingSystemVersion
        self.macOSVersion = "\(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        self.deliver = deliver
    }

    var characterCount: Int { message.unicodeScalars.count }
    var canSend: Bool {
        !sending && !sent && characterCount <= Feedback.characterLimit
            && !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func edited() {
        if error != nil {
            submissionID = UUID()
            error = nil
        }
    }

    func submit() async {
        guard canSend else { return }
        let versions = includeVersions && appVersion != nil
        let feedback = Feedback(id: submissionID, kind: kind, message: message.trimmingCharacters(in: .whitespacesAndNewlines),
                                appVersion: versions ? appVersion : nil, macOSVersion: versions ? macOSVersion : nil)
        sending = true
        defer { sending = false }
        do {
            try await deliver(feedback)
            sent = true
            message = ""
            error = nil
        } catch let failure as FeedbackError {
            error = failure.errorDescription
        } catch {
            self.error = "Check your connection and try again."
        }
    }
}

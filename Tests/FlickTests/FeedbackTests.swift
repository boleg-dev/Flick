import AppKit
import XCTest
@testable import Flick

final class FeedbackTests: XCTestCase {
    @MainActor
    func testMenuOffersPrivateFeedback() throws {
        let delegate = AppDelegate.shared
        let item = delegate.feedbackMenuItem()
        XCTAssertEqual(item.title, "Send Feedback…")
        XCTAssertTrue(item.target === delegate)
        XCTAssertTrue(delegate.responds(to: try XCTUnwrap(item.action)))
        XCTAssertTrue(try XCTUnwrap(item.toolTip).contains("private"))
    }

    @MainActor
    func testOnlyExpectedDataLeavesTheAppByDefault() async throws {
        var received: [Feedback] = []
        let form = FeedbackForm(appVersion: "1.0") { received.append($0) }
        XCTAssertFalse(form.includeVersions)
        form.message = "   Hello 👋 \n"
        await form.submit()
        await form.submit()
        XCTAssertTrue(form.sent)
        XCTAssertTrue(form.message.isEmpty)
        XCTAssertEqual(received.count, 1)
        let request = try FeedbackClient.request(for: XCTUnwrap(received.first))
        XCTAssertEqual(request.url?.absoluteString, "https://flick-feedback.pages.dev/v1/feedback")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(request.value(forHTTPHeaderField: "User-Agent"), "Flick Feedback")
        let data = try XCTUnwrap(request.httpBody)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])
        XCTAssertEqual(object, ["id": received[0].id.uuidString, "message": "Hello 👋", "kind": "other"])
    }

    @MainActor
    func testOptInVersionsAndMessageLimits() async throws {
        var received: [Feedback] = []
        let form = FeedbackForm(appVersion: "1.0") { received.append($0) }
        form.kind = .suggestion
        form.includeVersions = true
        form.message = "   \n"
        await form.submit()
        form.message = String(repeating: "🌊", count: 2001)
        await form.submit()
        XCTAssertTrue(received.isEmpty)
        form.message.removeLast()
        await form.submit()
        let feedback = try XCTUnwrap(received.first)
        XCTAssertEqual(feedback.appVersion, "1.0")
        XCTAssertEqual(feedback.macOSVersion, form.macOSVersion)
        XCTAssertEqual(feedback.kind, .suggestion)
    }

    @MainActor
    func testRetryKeepsDraftAndIDUntilEdited() async {
        var attempts: [Feedback] = []
        let form = FeedbackForm { feedback in
            attempts.append(feedback)
            if attempts.count <= 2 { throw FeedbackError.unavailable }
        }
        form.kind = .bug
        form.message = "Keep this draft"
        await form.submit()
        XCTAssertNotNil(form.error)
        XCTAssertEqual(form.message, "Keep this draft")
        XCTAssertTrue(form.canSend)
        await form.submit()
        XCTAssertEqual(attempts[0], attempts[1])
        form.message += " and this edit"
        XCTAssertNil(form.error)
        await form.submit()
        XCTAssertNotEqual(attempts[1].id, attempts[2].id)
        XCTAssertTrue(form.sent)
        XCTAssertFalse(form.canSend)
    }

    func testOnlyConfirmedDeliveryCountsAsSuccess() {
        for code in [nil, 200, 201, 202, 301, 307, 400, 409, 413, 429, 500, 503] {
            XCTAssertThrowsError(try FeedbackClient.validate(status: code))
        }
        XCTAssertNoThrow(try FeedbackClient.validate(status: 204))
    }
}

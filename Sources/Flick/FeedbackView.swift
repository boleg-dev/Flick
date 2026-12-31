import AppKit
import SwiftUI

@MainActor
final class FeedbackWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var form: FeedbackForm?

    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
        } else {
            let form = FeedbackForm()
            let host = NSHostingController(rootView: FeedbackView(form: form) {
                [weak self] in self?.window?.performClose(nil)
            })
            let window = NSWindow(contentViewController: host)
            window.setContentSize(host.view.fittingSize)
            window.title = "Flick"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.isRestorable = false
            window.delegate = self
            self.window = window
            self.form = form
            window.center()
            window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        form?.sending != true
    }

    func windowWillClose(_ notification: Notification) {
        window = nil
        form = nil
    }
}

struct FeedbackView: View {
    @ObservedObject var form: FeedbackForm
    var close: () -> Void
    @FocusState private var writing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 44, height: 44)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Send Feedback")
                        .font(.system(size: 20, weight: .semibold))
                    Text("Send a private message to Flick’s developer.")
                        .foregroundStyle(.secondary)
                }
            }

            if form.sent {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.green)
                    Text("Feedback sent").font(.title2.bold())
                    Text("Thanks for helping improve Flick.").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .combine)
                HStack {
                    Spacer()
                    Button("Done", action: close).keyboardShortcut(.defaultAction)
                }
                .onExitCommand(perform: close)
            } else {
                editor.disabled(form.sending)
                HStack(spacing: 10) {
                    if form.sending {
                        ProgressView().controlSize(.small)
                        Text("Sending…").foregroundStyle(.secondary)
                    } else if let error = form.error {
                        Text(error).font(.callout).foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Button("Cancel", action: close)
                        .keyboardShortcut(.cancelAction)
                        .disabled(form.sending)
                    Button("Send Feedback") { Task { await form.submit() } }
                        .keyboardShortcut(.return, modifiers: .command)
                        .buttonStyle(.borderedProminent)
                        .disabled(!form.canSend)
                }
                .frame(height: 34)
            }
        }
        .padding(24)
        .frame(width: 466, height: 384)
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Type of feedback", selection: $form.kind) {
                ForEach(Feedback.Kind.allCases, id: \.self) { kind in
                    Text(kind.rawValue.capitalized).tag(kind)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: form.kind) { writing = true }

            TextEditor(text: $form.message)
                .font(.body)
                .scrollContentBackground(.hidden)
                .focused($writing)
                .accessibilityLabel("Your message")
                .overlay(alignment: .topLeading) {
                    if form.message.isEmpty {
                        Text(prompt)
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 5)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .padding(8)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(writing ? Color.accentColor : Color(nsColor: .separatorColor),
                                lineWidth: writing ? 2 : 1)
                }
                .onAppear { writing = true }

            HStack {
                if let version = form.appVersion {
                    Toggle("Include Flick \(version) and macOS \(form.macOSVersion)", isOn: $form.includeVersions)
                        .toggleStyle(.checkbox)
                }
                Spacer()
                Text("\(form.characterCount) / \(Feedback.characterLimit)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(form.characterCount > Feedback.characterLimit ? Color.red : Color.secondary)
            }
        }
    }

    private var prompt: String {
        switch form.kind {
        case .bug: "What did you do, and what happened instead?"
        case .suggestion: "What would make Flick better for you?"
        case .other: "What’s on your mind?"
        }
    }
}

import AppKit

struct FileMintCustomFileInput {
    let baseName: String
    let fileExtension: String
    let usesTextContent: Bool
}

@MainActor
enum FileCreationPrompt {
    static func requestBaseName(
        title: String,
        fileExtension: String,
        initialName: String
    ) -> String? {
        let nameField = makeTextField(value: initialName, placeholder: "Filename")
        let session = FileCreationPromptSession(
            heading: "Create \(title)",
            message: "Enter a filename for .\(fileExtension).",
            fields: [PromptField(label: "Name", control: nameField)],
            initialFirstResponder: nameField,
            initialSize: NSSize(width: 620, height: 280),
            minimumSize: NSSize(width: 520, height: 240),
            frameAutosaveName: "FileMintCreateFilePanel"
        )

        guard session.run() else {
            return nil
        }

        return nameField.stringValue
    }

    static func requestCustomFile(initialName: String) -> FileMintCustomFileInput? {
        let nameField = makeTextField(value: initialName, placeholder: "Filename")
        let extensionField = makeTextField(value: "", placeholder: "Extension")
        let payloadPicker = NSPopUpButton(frame: .zero, pullsDown: false)
        payloadPicker.addItems(withTitles: ["Empty file", "Text file"])

        let session = FileCreationPromptSession(
            heading: "Create Custom File",
            message: "Enter a filename and extension. The extension can be anything valid for macOS.",
            fields: [
                PromptField(label: "Name", control: nameField),
                PromptField(label: "Extension", control: extensionField),
                PromptField(label: "Content", control: payloadPicker)
            ],
            initialFirstResponder: nameField,
            initialSize: NSSize(width: 640, height: 410),
            minimumSize: NSSize(width: 540, height: 350),
            frameAutosaveName: "FileMintCreateCustomFilePanel"
        )

        guard session.run() else {
            return nil
        }

        return FileMintCustomFileInput(
            baseName: nameField.stringValue,
            fileExtension: extensionField.stringValue,
            usesTextContent: payloadPicker.indexOfSelectedItem == 1
        )
    }

    private static func makeTextField(value: String, placeholder: String) -> NSTextField {
        let field = NSTextField(string: value)
        field.placeholderString = placeholder
        field.controlSize = .large
        field.font = .systemFont(ofSize: NSFont.systemFontSize)
        return field
    }
}

private struct PromptField {
    let label: String
    let control: NSView
}

@MainActor
private final class FileCreationPromptSession: NSObject, NSWindowDelegate {
    private let panel: NSPanel
    private let initialFirstResponder: NSView
    private let frameAutosaveName: String

    init(
        heading: String,
        message: String,
        fields: [PromptField],
        initialFirstResponder: NSView,
        initialSize: NSSize,
        minimumSize: NSSize,
        frameAutosaveName: String
    ) {
        panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: initialSize),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        self.initialFirstResponder = initialFirstResponder
        self.frameAutosaveName = frameAutosaveName
        super.init()

        panel.title = "FileMint"
        panel.minSize = minimumSize
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior.insert(.moveToActiveSpace)
        panel.delegate = self
        panel.contentView = makeContentView(heading: heading, message: message, fields: fields)
    }

    func run() -> Bool {
        panel.setFrameAutosaveName(frameAutosaveName)
        if !panel.setFrameUsingName(frameAutosaveName) {
            panel.center()
        }

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
        panel.makeFirstResponder(initialFirstResponder)
        (initialFirstResponder as? NSTextField)?.selectText(nil)

        let response = NSApp.runModal(for: panel)
        panel.orderOut(nil)
        return response == .OK
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        cancel(nil)
        return false
    }

    @objc private func confirm(_ sender: Any?) {
        NSApp.stopModal(withCode: .OK)
    }

    @objc private func cancel(_ sender: Any?) {
        NSApp.stopModal(withCode: .cancel)
    }

    private func makeContentView(heading: String, message: String, fields: [PromptField]) -> NSView {
        let contentView = NSView()

        let headingLabel = NSTextField(labelWithString: heading)
        headingLabel.font = .systemFont(ofSize: 21, weight: .semibold)
        headingLabel.alignment = .center

        let messageLabel = NSTextField(wrappingLabelWithString: message)
        messageLabel.font = .systemFont(ofSize: NSFont.systemFontSize)
        messageLabel.textColor = .secondaryLabelColor
        messageLabel.alignment = .center
        messageLabel.maximumNumberOfLines = 2

        let formStack = NSStackView()
        formStack.orientation = .vertical
        formStack.spacing = 16
        formStack.alignment = .leading

        for field in fields {
            let label = NSTextField(labelWithString: field.label)
            label.font = .systemFont(ofSize: NSFont.smallSystemFontSize, weight: .medium)
            label.textColor = .secondaryLabelColor

            field.control.translatesAutoresizingMaskIntoConstraints = false
            field.control.heightAnchor.constraint(greaterThanOrEqualToConstant: 30).isActive = true

            let fieldStack = NSStackView(views: [label, field.control])
            fieldStack.orientation = .vertical
            fieldStack.spacing = 6
            fieldStack.alignment = .leading
            field.control.widthAnchor.constraint(equalTo: fieldStack.widthAnchor).isActive = true
            formStack.addArrangedSubview(fieldStack)
            fieldStack.widthAnchor.constraint(equalTo: formStack.widthAnchor).isActive = true
        }

        let cancelButton = NSButton(title: "Cancel", target: self, action: #selector(cancel(_:)))
        cancelButton.keyEquivalent = "\u{1b}"
        cancelButton.bezelStyle = .rounded

        let createButton = NSButton(title: "Create", target: self, action: #selector(confirm(_:)))
        createButton.keyEquivalent = "\r"
        createButton.bezelStyle = .rounded

        cancelButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 88).isActive = true
        createButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 88).isActive = true

        let buttonStack = NSStackView(views: [cancelButton, createButton])
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 10

        for view in [headingLabel, messageLabel, formStack, buttonStack] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
        }

        NSLayoutConstraint.activate([
            headingLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 30),
            headingLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 44),
            headingLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -44),

            messageLabel.topAnchor.constraint(equalTo: headingLabel.bottomAnchor, constant: 8),
            messageLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 44),
            messageLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -44),

            formStack.topAnchor.constraint(equalTo: messageLabel.bottomAnchor, constant: 24),
            formStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 52),
            formStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -52),
            formStack.bottomAnchor.constraint(lessThanOrEqualTo: buttonStack.topAnchor, constant: -24),

            buttonStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32),
            buttonStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -24)
        ])

        return contentView
    }
}

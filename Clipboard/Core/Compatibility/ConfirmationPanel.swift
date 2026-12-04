import AppKit
import SnapKit

/// A sheet created as nonactivating from the outset, for panels above other apps' full-screen Spaces.
final class ConfirmationPanel: NSPanel {
    init(title: String, message: String) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 220),
            styleMask: [.titled, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        self.title = title

        guard let contentView else { return }
        let heading = NSTextField(wrappingLabelWithString: title)
        heading.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
        let detail = NSTextField(wrappingLabelWithString: message)
        detail.textColor = .secondaryLabelColor
        let confirm = NSButton(title: String(localized: .commonConfirm), target: self, action: #selector(accept))
        confirm.bezelStyle = .rounded
        confirm.keyEquivalent = "\r"
        let cancel = NSButton(title: String(localized: .commonCancel), target: self, action: #selector(cancelOperation(_:)))
        cancel.bezelStyle = .rounded
        cancel.keyEquivalent = "\u{1b}"
        for view in [heading, detail, confirm, cancel] { contentView.addSubview(view) }
        heading.snp.makeConstraints { make in
            make.top.leading.equalToSuperview().inset(24)
            make.trailing.equalToSuperview().inset(24)
        }
        detail.snp.makeConstraints { make in
            make.top.equalTo(heading.snp.bottom).offset(12)
            make.leading.trailing.equalTo(heading)
        }
        confirm.snp.makeConstraints { make in
            make.top.greaterThanOrEqualTo(detail.snp.bottom).offset(24)
            make.trailing.bottom.equalToSuperview().inset(24)
            make.width.greaterThanOrEqualTo(80)
        }
        cancel.snp.makeConstraints { make in
            make.centerY.equalTo(confirm)
            make.trailing.equalTo(confirm.snp.leading).offset(-8)
            make.width.greaterThanOrEqualTo(80)
        }
        let height = max(180, contentView.fittingSize.height)
        setContentSize(NSSize(width: 360, height: height))
        initialFirstResponder = cancel
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    @objc private func accept() { sheetParent?.endSheet(self, returnCode: .alertFirstButtonReturn) }

    override func cancelOperation(_ sender: Any?) {
        sheetParent?.endSheet(self, returnCode: .alertSecondButtonReturn)
    }
}

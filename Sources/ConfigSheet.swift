import AppKit

final class ConfigSheetController: NSObject {
    let window: NSWindow

    private let formatLabel = NSTextField(labelWithString: "时间格式")
    private let formatPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let hour24Checkbox = NSButton(checkboxWithTitle: "24 小时制", target: nil, action: nil)
    private let meridiemCheckbox = NSButton(checkboxWithTitle: "显示 AM / PM", target: nil, action: nil)
    private let animationCheckbox = NSButton(checkboxWithTitle: "翻页动画", target: nil, action: nil)
    private let hintLabel = NSTextField(labelWithString: "更改会立即应用到预览。")
    private let authorLabel = NSTextField(labelWithString: "")
    private let metaLabel = NSTextField(labelWithString: "")
    private let cancelButton = NSButton(title: "取消", target: nil, action: nil)
    private let saveButton = NSButton(title: "存储", target: nil, action: nil)

    override init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 420, height: 264),
                          styleMask: [.titled],
                          backing: .buffered,
                          defer: false)
        super.init()
        window.title = "翻页时钟"
        window.isReleasedWhenClosed = false
        buildInterface()
        loadValues()
    }

    private func buildInterface() {
        guard let content = window.contentView else { return }

        formatLabel.font = .systemFont(ofSize: 13)
        formatLabel.frame = NSRect(x: 24, y: 210, width: 72, height: 20)

        formatPopup.frame = NSRect(x: 104, y: 206, width: 220, height: 26)
        formatPopup.addItems(withTitles: ["HH:MM", "HH:MM:SS"])
        formatPopup.font = .systemFont(ofSize: 13)

        hour24Checkbox.target = self
        hour24Checkbox.action = #selector(hourModeChanged)
        hour24Checkbox.frame = NSRect(x: 104, y: 172, width: 260, height: 20)

        meridiemCheckbox.target = self
        meridiemCheckbox.action = #selector(updateCheckboxes)
        meridiemCheckbox.frame = NSRect(x: 104, y: 140, width: 260, height: 20)

        animationCheckbox.frame = NSRect(x: 104, y: 108, width: 260, height: 20)

        hintLabel.font = .systemFont(ofSize: 11)
        hintLabel.textColor = .secondaryLabelColor
        hintLabel.frame = NSRect(x: 24, y: 76, width: 372, height: 17)

        authorLabel.font = .systemFont(ofSize: 10.5)
        authorLabel.textColor = .secondaryLabelColor
        authorLabel.frame = NSRect(x: 24, y: 44, width: 200, height: 15)

        metaLabel.font = .systemFont(ofSize: 10.5)
        metaLabel.textColor = .tertiaryLabelColor
        metaLabel.frame = NSRect(x: 24, y: 26, width: 200, height: 15)

        cancelButton.target = self
        cancelButton.action = #selector(cancel)
        cancelButton.bezelStyle = .rounded
        cancelButton.keyEquivalent = "\u{1b}"
        cancelButton.frame = NSRect(x: 232, y: 14, width: 80, height: 32)

        saveButton.target = self
        saveButton.action = #selector(save)
        saveButton.bezelStyle = .rounded
        saveButton.keyEquivalent = "\r"
        saveButton.frame = NSRect(x: 318, y: 14, width: 80, height: 32)

        [formatLabel, formatPopup, hour24Checkbox, meridiemCheckbox, animationCheckbox,
         hintLabel, authorLabel, metaLabel, cancelButton, saveButton].forEach(content.addSubview)

        let bundle = Bundle(for: ConfigSheetController.self)
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let author = bundle.object(forInfoDictionaryKey: "FlipClockAuthor") as? String ?? "Zhang Yonglei"
        let buildTime = bundle.object(forInfoDictionaryKey: "FlipClockBuildDate") as? String ?? "—"
        authorLabel.stringValue = "作者 \(author) · Copyright © 2026"
        metaLabel.stringValue = "v\(version) · 编辑于 \(buildTime)"
    }

    private func loadValues() {
        let preferences = ClockPreferences.load()
        formatPopup.selectItem(at: preferences.showSeconds ? 1 : 0)
        hour24Checkbox.state = preferences.use24Hour ? .on : .off
        meridiemCheckbox.state = preferences.showMeridiem ? .on : .off
        animationCheckbox.state = preferences.flipAnimation ? .on : .off
        updateCheckboxes()
    }

    @objc private func hourModeChanged() {
        updateCheckboxes()
    }

    @objc private func updateCheckboxes() {
        meridiemCheckbox.isEnabled = hour24Checkbox.state == .off
    }

    @objc private func save() {
        let preferences = ClockPreferences(
            showSeconds: formatPopup.indexOfSelectedItem == 1,
            use24Hour: hour24Checkbox.state == .on,
            showMeridiem: meridiemCheckbox.state == .on,
            flipAnimation: animationCheckbox.state == .on
        )
        preferences.save()
        dismiss()
    }

    @objc private func cancel() {
        dismiss()
    }

    private func dismiss() {
        if let parent = window.sheetParent {
            parent.endSheet(window)
        } else {
            window.orderOut(nil)
        }
    }
}

import Cocoa

private extension AppearanceDetail {
    var title: String {
        switch self {
        case .hideStatusIcons: NSLocalizedString("Hide status icons", comment: "")
        case .hideSpaceNumberLabels: NSLocalizedString("Hide Space number labels", comment: "")
        case .hideColoredCircles: NSLocalizedString("Hide colored circles on mouse hover", comment: "")
        }
    }

    var explanation: String? {
        guard self == .hideStatusIcons else { return nil }
        return NSLocalizedString("AltTab will show if the window is currently minimized or fullscreen with a status icon.", comment: "")
    }
}

final class CustomizeStyleSheet: SheetWindow {
    private static let labelShowTitles = NSLocalizedString("Show titles", comment: "")
    private static let labelTitleTruncation = NSLocalizedString("Title truncation", comment: "")

    static let searchableStrings: [String] = {
        var strings = [labelShowTitles, labelTitleTruncation, IllustratedImageThemeView.placeholderLabelText]
        for detail in AppearanceDetail.allCases {
            strings.append(detail.title)
            if let explanation = detail.explanation { strings.append(explanation) }
        }
        strings += ShowTitlesPreference.allCases.map { $0.localizedString }
        strings += TitleTruncationPreference.allCases.map { $0.localizedString }
        return strings
    }()

    override func makeContentView() -> NSView {
        let artwork = IllustratedImageThemeView(Preferences.appearanceStyle, Self.width)
        let detailTable = TableGroupView(width: Self.width)
        for option in AppearanceDetail.allCases {
            var controls = [NSView]()
            if let explanation = option.explanation {
                controls.append(LabelAndControl.makeInfoButton(searchableTooltipTexts: [explanation], onMouseEntered: { event, view in
                    Popover.shared.show(event: event, positioningView: view, message: explanation)
                }, onMouseExited: { _, _ in Popover.shared.hide() }))
            }
            let toggle = LabelAndControl.makeSwitch(option.rawValue) { [weak artwork] sender in
                guard let toggle = sender as? Switch else { return }
                artwork?.show(option, hidden: toggle.state == .on)
            }
            controls.append(toggle)
            detailTable.addRow(leftViews: [TableGroupView.makeText(option.title)], rightViews: controls, onClick: { [weak toggle] _, _ in
                guard let toggle else { return }
                toggle.state = toggle.state == .on ? .off : .on
            }, onMouseEntered: { [weak artwork, weak toggle] _, _ in
                artwork?.show(option, hidden: toggle?.state == .on)
            })
        }
        let advancedTable = TableGroupView(width: Self.width)
        let showTitles = LabelAndControl.makeDropdown("showTitles", ShowTitlesPreference.allCases) { [weak artwork] _ in
            artwork?.showTitles(Preferences.showTitles)
        }
        advancedTable.addRow(leftText: Self.labelShowTitles, rightViews: showTitles, onMouseEntered: { [weak artwork] _, _ in
            artwork?.showTitles(Preferences.showTitles)
        })
        advancedTable.addRow(leftText: Self.labelTitleTruncation,
                             rightViews: LabelAndControl.makeRadioButtons("titleTruncation", TitleTruncationPreference.allCases))
        for table in [detailTable, advancedTable] {
            table.onMouseExited = { [weak artwork] event, view in artwork?.resetWhenLeaving(event, view) }
        }
        let details = TableGroupSetView(originalViews: [detailTable], padding: 0)
        let advanced = TableGroupSetView(originalViews: [advancedTable], padding: 0)
        return TableGroupSetView(originalViews: [artwork, details, advanced], padding: 0)
    }
}

// Sliders for what the Size presets and the transparent switcher otherwise fix: the panel's background, the
// cards, how much of the screen the panel may use, and the Thumbnails style's font, icon and row sizes.
final class FineTuneSheet: SheetWindow {
    static let title = NSLocalizedString("Fine-tune", comment: "")
    private static let sizesNote = NSLocalizedString("Choosing a Size resets these to that Size. They apply to the Thumbnails style, except with Auto or a shortcut that overrides the Size.", comment: "")
    private static let labelBackgroundOpacity = NSLocalizedString("Background opacity", comment: "")
    private static let labelCardOpacity = NSLocalizedString("Card opacity", comment: "")
    private static let labelCardCornerRadius = NSLocalizedString("Card corner radius", comment: "")
    private static let labelCardPadding = NSLocalizedString("Card padding", comment: "")
    private static let labelMaxWidth = NSLocalizedString("Max width on screen", comment: "")
    private static let labelMaxHeight = NSLocalizedString("Max height on screen", comment: "")
    private static let labelTitleFontSize = NSLocalizedString("Title font size", comment: "")
    private static let labelTitleFontWeight = NSLocalizedString("Title font weight", comment: "")
    private static let labelIconSize = NSLocalizedString("App icon size", comment: "")
    private static let labelRows = NSLocalizedString("Rows of thumbnails", comment: "")
    private static let labelAuto = NSLocalizedString("Auto", comment: "")
    private static let sliderWidth = CGFloat(170)

    static let searchableStrings: [String] = [
        title, labelBackgroundOpacity, labelCardOpacity, labelCardCornerRadius, labelCardPadding, labelMaxWidth, labelMaxHeight,
        labelTitleFontSize, labelTitleFontWeight, labelIconSize, labelRows,
    ] + TitleFontWeightPreference.allCases.map { $0.localizedString }

    override func makeContentView() -> NSView {
        let percents = AppearanceLayout.Tuning.screenPercentRange
        let switcher = TableGroupView(title: Self.title, width: SheetWindow.width)
        addSlider(switcher, Self.labelBackgroundOpacity, "switcherBackgroundOpacity", 0...100, Self.percent)
        addSlider(switcher, Self.labelCardOpacity, "cardOpacity", 0...100, Self.percent)
        addSlider(switcher, Self.labelCardCornerRadius, "cardCornerRadius", 0...24, Self.points)
        let maxPadding = CardGeometry.maxPadding(edgeInsets: Appearance.layout.edgeInsetsSize)
        addSlider(switcher, Self.labelCardPadding, "cardPaddingTenths", 0...max(1, Int((maxPadding * 10).rounded())), Self.tenthsOfPoints)
        addMaxWidthRow(switcher, percents)
        addSlider(switcher, Self.labelMaxHeight, "switcherMaxHeight", percents, Self.percent)
        let sizes = TableGroupView(subTitle: Self.sizesNote, width: SheetWindow.width)
        addSlider(sizes, Self.labelTitleFontSize, "titleFontSize", 10...24, Self.points)
        sizes.addRow(leftText: Self.labelTitleFontWeight,
                     rightViews: [LabelAndControl.makeDropdown("titleFontWeight", TitleFontWeightPreference.allCases)])
        addSlider(sizes, Self.labelIconSize, "thumbnailIconSize", 12...48, Self.points)
        addSlider(sizes, Self.labelRows, "thumbnailHalfRows", AppearanceLayout.Tuning.halfRowsRange, Self.halves, ticks: true)
        return TableGroupSetView(originalViews: [switcher, sizes], padding: 0)
    }

    // Choosing a Size or a style between two openings changes the values and the padding's range.
    override func cancel(_ sender: Any?) {
        super.cancel(sender)
        // The link holds the last reference to this sheet.
        DispatchQueue.main.async { SettingsWindow.shared?.link(.fineTune).invalidate() }
    }

    private func addSlider(_ table: TableGroupView, _ label: String, _ key: String, _ range: ClosedRange<Int>,
                           _ text: @escaping (Int) -> String, ticks: Bool = false) {
        let (slider, value) = makeSlider(key, range, text, ticks: ticks)
        table.addRow(leftText: label, rightViews: [slider, value])
    }

    // Written on release, not while dragging: each value rebuilds the switcher (`preferencesRequiringUiReset`),
    // and the icon size also fetches every app icon again.
    private func makeSlider(_ key: String, _ range: ClosedRange<Int>, _ text: @escaping (Int) -> String,
                            ticks: Bool = false) -> (NSSlider, NSTextField) {
        let slider = NSSlider()
        slider.minValue = Double(range.lowerBound)
        slider.maxValue = Double(range.upperBound)
        if ticks {
            slider.numberOfTickMarks = range.count
            slider.allowsTickMarkValuesOnly = true
        }
        slider.isContinuous = false
        slider.integerValue = Preferences.store.int(key)
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.addOrUpdateConstraint(slider.widthAnchor, Self.sliderWidth)
        let value = NSTextField(labelWithString: text(slider.integerValue))
        value.textColor = .gray
        value.alignment = .right
        value.fit(56, value.fittingSize.height)
        LabelAndControl.setupControl(slider, key) { [weak value] control in
            value?.stringValue = text(Int(control.doubleValue.rounded(.toNearestOrEven)))
        }
        return (slider, value)
    }

    // While Auto is on, the disabled slider shows the width Auto gives. Turning Auto off starts from that width,
    // so the switcher doesn't jump.
    private func addMaxWidthRow(_ table: TableGroupView, _ range: ClosedRange<Int>) {
        let (slider, value) = makeSlider("switcherMaxWidth", range, Self.percent)
        let comfortableWidth = AppearanceLayout.comfortableWidth(NSScreen.preferred?.measurements()?.physicalSize?.width)
        let autoPercent = Int((comfortableWidth * 100).rounded())
        let show = { [weak slider, weak value] (isAuto: Bool) in
            slider?.isEnabled = !isAuto
            slider?.integerValue = autoPercent
            value?.stringValue = Self.percent(autoPercent)
        }
        if Preferences.switcherMaxWidthAuto { show(true) }
        let autoSwitch = LabelAndControl.makeSwitch("switcherMaxWidthAuto") { control in
            guard let toggle = control as? Switch else { return }
            let isAuto = toggle.state == .on
            show(isAuto)
            if !isAuto { Preferences.set("switcherMaxWidth", String(autoPercent)) }
        }
        table.addRow(leftText: Self.labelMaxWidth, rightViews: [NSTextField(labelWithString: Self.labelAuto), autoSwitch, slider, value])
    }

    private static func percent(_ value: Int) -> String { measurement(Double(value), "%", fractionDigits: 0) }
    private static func points(_ value: Int) -> String { measurement(Double(value), "pt", fractionDigits: 0) }
    private static func tenthsOfPoints(_ value: Int) -> String { measurement(Double(value) / 10, "pt", fractionDigits: 1) }
    private static func halves(_ value: Int) -> String {
        value % 2 == 0 ? String(value / 2) : String(format: "%.1f", Double(value) / 2)
    }

    private static func measurement(_ value: Double, _ unit: String, fractionDigits: Int) -> String {
        let formatter = MeasurementFormatter()
        formatter.numberFormatter = NumberFormatter()
        formatter.numberFormatter.minimumFractionDigits = fractionDigits
        formatter.numberFormatter.maximumFractionDigits = fractionDigits
        return formatter.string(from: Measurement(value: value, unit: Unit(symbol: unit)))
    }
}

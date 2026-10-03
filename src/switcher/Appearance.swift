import Cocoa

enum Appearance {
    static let modern: Bool = {
        if #available(macOS 26, *) { return true }
        return false
    }()
    private(set) static var display: DisplayMeasurements?
    private(set) static var layout = AppearanceLayout(style: .thumbnails, size: .large, display: nil, modern: modern)
    private(set) static var font = NSFont.systemFont(ofSize: layout.fontHeight)
    private(set) static var fontColor = NSColor.black.withAlphaComponent(0.8)
    static let imagesShadowColor = NSColor.gray.withAlphaComponent(0.8)
    // Text and glyphs without a card behind them need this to stay readable over any content.
    private(set) static var textHaloColor = NSColor.white
    private(set) static var cardBorderColor = NSColor.black.withAlphaComponent(0.1)
    private(set) static var material = LegacyMaterial.mediumLight
    static var enablePanelShadow: Bool { requiredEffectViewKind() != .liquidGlassClear }
    static var highlightFocusedBackgroundColor: NSColor { NSColor.systemAccentColor.withAlphaComponent(0.2) }
    static var highlightHoveredBackgroundColor: NSColor { NSColor.systemAccentColor.withAlphaComponent(0.1) }
    static var highlightFocusedBorderColor: NSColor { NSColor.systemAccentColor }
    static var highlightHoveredBorderColor: NSColor { NSColor.systemAccentColor.withAlphaComponent(0.7) }
    static var searchMatchHighlightColor: NSColor { NSColor.systemYellow.withAlphaComponent(0.5) }
    static var searchMatchForegroundColor: NSColor { NSColor(calibratedWhite: 0.12, alpha: 1) }

    private static var currentStyle: AppearanceStylePreference { Preferences.effectiveAppearanceStyle(SwitcherSession.activeShortcutIndex) }
    private static var currentSize: AppearanceSizePreference { Preferences.effectiveAppearanceSize(SwitcherSession.activeShortcutIndex) }
    static var currentTheme: AppearanceThemePreference {
        let theme = Preferences.effectiveAppearanceTheme(SwitcherSession.activeShortcutIndex)
        return theme == .system ? NSAppearance.currentDrawing().getThemeName() : theme
    }

    static func update() {
        display = NSScreen.preferred?.measurements()
        applySize(.init(currentSize), style: currentStyle)
        let dark = currentTheme == .dark
        fontColor = dark ? .white.withAlphaComponent(0.85) : .black.withAlphaComponent(0.8)
        textHaloColor = dark ? .black : .white
        cardBorderColor = fontColor.withAlphaComponent(0.1)
        material = dark ? LegacyMaterial.dark : LegacyMaterial.mediumLight
    }

    static func applySize(_ size: AppearanceLayout.Size, style: AppearanceStylePreference = layout.style) {
        let tuning = tuning(SwitcherSession.activeShortcutIndex)
        layout = AppearanceLayout(style: style, size: size, display: display, modern: modern, tuning: tuning)
        let standard: NSFont.Weight = modern ? (style == .appIcons ? .semibold : .medium) : .regular
        let weight = style == .thumbnails && tuning.sizing != nil ? Preferences.titleFontWeight.weight : standard
        font = NSFont.systemFont(ofSize: layout.fontHeight, weight: weight)
    }

    // The fine-tuned sizes stand in for the global Size. A shortcut that overrides the Size keeps its own,
    // and Auto picks one on each summon (`TilesView.resolveAutoSize`).
    static func tuning(_ index: Int) -> AppearanceLayout.Tuning {
        let sized = Preferences.effectiveAppearanceSize(index) != .auto && !Preferences.hasOverride(.appearanceSize, index)
        return .init(maxWidthPercent: Preferences.switcherMaxWidthAuto ? nil : Preferences.switcherMaxWidth,
            maxHeightPercent: Preferences.switcherMaxHeight,
            sizing: sized ? .init(halfRows: Preferences.thumbnailHalfRows, iconSize: Preferences.thumbnailIconSize,
                                  fontSize: Preferences.titleFontSize) : nil)
    }

    static func resetFineTuneSizing(to size: AppearanceSizePreference) {
        let sizing = AppearanceLayout.Size(size).sizing
        Preferences.set("thumbnailHalfRows", String(sizing.halfRows), false)
        Preferences.set("thumbnailIconSize", String(sizing.iconSize), false)
        Preferences.set("titleFontSize", String(sizing.fontSize), false)
    }

    // The semantic materials follow the system even when the user explicitly chose a different theme.
    private enum LegacyMaterial {
        static let dark = NSVisualEffectView.Material(rawValue: 2) ?? .hudWindow
        static let mediumLight = NSVisualEffectView.Material(rawValue: 8) ?? .menu
    }
}

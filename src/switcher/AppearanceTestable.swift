import Foundation

struct DisplayMeasurements: Equatable {
    let size: CGSize
    let physicalSize: CGSize?

    init?(size: CGSize, millimeters: CGSize?) {
        guard let ratio = Self.aspectRatio(size) else { return nil }
        self.size = size
        // Some VMs, mirrored displays and rotated monitors report zero or unrelated physical dimensions.
        if let millimeters, let physicalRatio = Self.aspectRatio(millimeters), abs(ratio - physicalRatio) < 0.2 {
            physicalSize = millimeters
        } else {
            physicalSize = nil
        }
    }

    private static func aspectRatio(_ size: CGSize) -> CGFloat? {
        guard size.width > 0, size.height > 0 else { return nil }
        let ratio = size.width / size.height
        return ratio.isFinite && ratio > 0 ? ratio : nil
    }
}

struct AppearanceLayout: Equatable {
    enum Size {
        case small, medium, large

        init(_ preference: AppearanceSizePreference) {
            switch preference {
            case .small: self = .small
            case .medium: self = .medium
            case .large, .auto: self = .large
            }
        }

        func choose(_ small: CGFloat, _ medium: CGFloat, _ large: CGFloat) -> CGFloat {
            switch self {
            case .small: small
            case .medium: medium
            case .large: large
            }
        }

        // Choosing a Size moves the Fine-tune sliders to these values.
        var sizing: Tuning.Sizing {
            switch self {
            case .small: .init(halfRows: 10, iconSize: 16, fontSize: 13)
            case .medium: .init(halfRows: 8, iconSize: 26, fontSize: 14)
            case .large: .init(halfRows: 6, iconSize: 28, fontSize: 16)
            }
        }
    }

    static let automaticSizes: [Size] = [.large, .medium, .small]

    // The Fine-tune sheet's values. Without a sizing, the Size preset decides.
    struct Tuning: Hashable {
        static let halfRowsRange = 2...16
        static let screenPercentRange = 40...100

        // Rows are doubled so a slider can step by half a row.
        struct Sizing: Hashable {
            let halfRows: Int
            let iconSize: Int
            let fontSize: Int
        }

        static let standard = Tuning(maxWidthPercent: nil, maxHeightPercent: 80, sizing: nil)
        let maxWidth: CGFloat?
        let maxHeight: CGFloat
        let sizing: Sizing?

        init(maxWidthPercent: Int?, maxHeightPercent: Int, sizing: Sizing?) {
            maxWidth = maxWidthPercent.map(Self.screenFraction)
            maxHeight = Self.screenFraction(maxHeightPercent)
            self.sizing = sizing
        }

        private static func screenFraction(_ percent: Int) -> CGFloat {
            CGFloat(min(max(percent, screenPercentRange.lowerBound), screenPercentRange.upperBound)) / 100
        }
    }

    struct Selection: Hashable {
        let style: AppearanceStylePreference
        let size: AppearanceSizePreference
        let tuning: Tuning

        func iconPixels(on display: DisplayMeasurements, scale: CGFloat, modern: Bool) -> CGFloat {
            let sizes = size == .auto ? automaticSizes : [Size(size)]
            return sizes.reduce(0) { pixels, size in
                let layout = AppearanceLayout(style: style, size: size, display: display, modern: modern, tuning: tuning)
                return max(pixels, TileGeometry(layout, screen: display.size).iconPixels(at: scale))
            }
        }
    }

    let maxHeightOnScreen: CGFloat
    let style: AppearanceStylePreference
    let resolvedSize: Size
    let windowPadding: CGFloat
    let windowCornerRadius: CGFloat
    let cellCornerRadius: CGFloat
    let edgeInsetsSize: CGFloat
    let maxWidthOnScreen: CGFloat
    let rowsCount: CGFloat
    let iconSize: CGFloat
    let fontHeight: CGFloat
    let columnWidth: ClosedRange<CGFloat>
    var hideThumbnails: Bool { style != .thumbnails }
    var highlightBorderWidth: CGFloat { style == .titles ? 2 : 3 }

    init(style: AppearanceStylePreference, size: Size, display: DisplayMeasurements?, modern: Bool, tuning: Tuning = .standard) {
        self.style = style
        resolvedSize = size
        maxWidthOnScreen = tuning.maxWidth ?? Self.comfortableWidth(display?.physicalSize?.width)
        maxHeightOnScreen = tuning.maxHeight
        let sizing = style == .thumbnails ? tuning.sizing ?? size.sizing : size.sizing
        fontHeight = CGFloat(sizing.fontSize)
        switch style {
        case .appIcons:
            windowPadding = size == .large ? 28 : 25
            windowCornerRadius = modern ? size.choose(50, 55, 75) : 23
            cellCornerRadius = modern ? size.choose(24, 35, 45) : 10
            edgeInsetsSize = modern ? 6 : 5
            iconSize = size.choose(70, 110, 150)
            columnWidth = 0.04...0.3
            rowsCount = 1
        case .titles:
            windowPadding = 18
            windowCornerRadius = 23
            cellCornerRadius = 10
            edgeInsetsSize = 7
            iconSize = size.choose(18, 24, 30)
            columnWidth = 0.6...0.9
            rowsCount = 1
        case .thumbnails:
            windowPadding = modern ? 28 : 18
            windowCornerRadius = modern ? 43 : 23
            cellCornerRadius = modern ? 18 : 10
            edgeInsetsSize = 12
            iconSize = CGFloat(sizing.iconSize)
            let landscape = display.map { $0.size.width >= $0.size.height } ?? true
            rowsCount = Self.thumbnailRows(sizing.halfRows, landscape: landscape)
            let fraction = maxWidthOnScreen / maxHeightOnScreen
            let panelAspect = display.map { $0.size.width / $0.size.height * fraction } ?? 1
            let (lo, hi) = Self.thumbnailWidthTargets(panelAspect, rowsCount)
            columnWidth = min(lo, 0.30)...max(hi, 0.09)
        }
    }

    // Portrait screens fit 3 more rows.
    static func thumbnailRows(_ halfRows: Int, landscape: Bool) -> CGFloat {
        let rows = CGFloat(min(max(halfRows, Tuning.halfRowsRange.lowerBound), Tuning.halfRowsRange.upperBound)) / 2
        return landscape ? rows : rows + 3
    }

    static func comfortableWidth(_ millimeters: CGFloat?) -> CGFloat {
        guard let millimeters, millimeters.isFinite, millimeters > 0 else { return 0.9 }
        let readableWidthInMillimeters: CGFloat = 600
        return min(0.9, max(0.45, readableWidthInMillimeters / millimeters))
    }

    // Leave room for a readable title without clipping a full-screen window vertically.
    static func thumbnailWidthTargets(_ aspectRatio: CGFloat, _ rowsCount: CGFloat) -> (CGFloat, CGFloat) {
        if aspectRatio >= 1 {
            let ratio = aspectRatio * rowsCount
            return (max(0.09, 0.7 / ratio), min(0.30, 1.5 / ratio))
        }
        return (max(0.09, 1.3 / rowsCount), min(0.30, 2.1 / rowsCount))
    }
}

struct TileGeometry {
    static let interCellPadding: CGFloat = 1
    static let intraCellPadding: CGFloat = 5
    static let appIconLabelSpacing: CGFloat = 2

    let panelSize: CGSize
    let minTileWidth: CGFloat
    let maxTileSize: CGSize
    let thumbnailLimit: CGSize
    let iconSize: CGSize
    private let iconSide: CGFloat

    init(_ layout: AppearanceLayout, screen: CGSize, readableWidth: CGFloat? = nil) {
        var width = screen.width * layout.maxWidthOnScreen
        if layout.style == .titles, let readableWidth {
            width = min(width, readableWidth + Self.intraCellPadding * 2 + Self.appIconLabelSpacing + layout.iconSize)
        }
        panelSize = CGSize(width: max(0, width - layout.windowPadding * 2).rounded(),
            height: max(0, screen.height * layout.maxHeightOnScreen - layout.windowPadding * 2).rounded())
        let gap = Self.interCellPadding
        minTileWidth = max(0, panelSize.width * layout.columnWidth.lowerBound - gap * 2)
        maxTileSize = CGSize(width: max(0, panelSize.width * layout.columnWidth.upperBound - gap * 2),
            height: max(0, ((panelSize.height - gap) / layout.rowsCount - gap).rounded()))
        let insets = layout.edgeInsetsSize * 2
        thumbnailLimit = CGSize(width: maxTileSize.width - insets,
            height: maxTileSize.height - insets - Self.intraCellPadding - layout.iconSize)
        let side = layout.style == .appIcons && minTileWidth > layout.iconSize + insets
            ? minTileWidth.rounded() - insets : layout.iconSize
        iconSize = CGSize(width: side, height: side)
        let placeholder = layout.hideThumbnails ? 0 : min(thumbnailLimit.width, thumbnailLimit.height).rounded()
        iconSide = max(side, placeholder)
    }

    func iconPixels(at scale: CGFloat) -> CGFloat {
        let pixels = (iconSide * scale).rounded(.up)
        return pixels.isFinite && pixels > 0 ? pixels : 0
    }
}

// The card behind a tile's title row and thumbnail.
enum CardGeometry {
    // The selection ring is drawn this far outside the card, under it.
    static let ringMargin: CGFloat = 3

    // Stop where the selection ring would leave the tile.
    static func maxPadding(edgeInsets: CGFloat) -> CGFloat { max(0, edgeInsets - ringMargin) }

    static func padding(_ requested: CGFloat, edgeInsets: CGFloat) -> CGFloat {
        min(max(requested, 0), maxPadding(edgeInsets: edgeInsets))
    }

    // `padding` on every side of the title row, which starts at edgeInsets, and the thumbnail, which ends at contentBottom.
    static func frame(tileWidth: CGFloat, edgeInsets: CGFloat, contentBottom: CGFloat, padding requested: CGFloat) -> CGRect {
        let inset = edgeInsets - padding(requested, edgeInsets: edgeInsets)
        return CGRect(x: inset, y: inset, width: tileWidth - inset * 2, height: contentBottom + edgeInsets - inset * 2)
    }

    static func innerRadius(cardRadius: CGFloat, padding: CGFloat) -> CGFloat { max(0, cardRadius - padding) }
}

enum ThumbnailPlaceholderLayout {
    static func reservesWindowGeometry(_ windowSize: CGSize?, screenRecordingGranted: Bool) -> Bool {
        guard screenRecordingGranted, let windowSize else { return false }
        return windowSize.width.isFinite && windowSize.width > 0 && windowSize.height.isFinite && windowSize.height > 0
    }
}

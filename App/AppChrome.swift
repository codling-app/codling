// SPDX-License-Identifier: Apache-2.0

import SwiftUI

/// Whether the System screen is open. It opens from a gear at the top of
/// every tab, which keeps the tab bar to five tabs.
@MainActor
final class SystemSheet: ObservableObject {
    @Published var shown = false
    /// The queue opens once the sheet is gone, to review a change queued
    /// from it.
    var queueAfterClosing = false
}

/// The gear that opens the System screen.
struct SystemButton: View {
    @EnvironmentObject private var sheet: SystemSheet

    var body: some View {
        Button {
            sheet.shown = true
        } label: {
            Label("System", systemImage: "gearshape")
        }
    }
}

extension View {
    /// Puts the System gear at the top left of a tab.
    func systemButton() -> some View {
        toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                SystemButton()
            }
        }
    }
}

// MARK: Cards

/// A rounded card on the grouped background, as the System screen and a
/// source's page lay out their parts.
struct Card<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .glassSurface(cornerRadius: 22)
    }
}

/// A heading over a card: an icon and a title.
struct CardHeading: View {
    let title: String
    var symbol: String?

    var body: some View {
        HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .accessibilityHidden(true)
            }
            Text(title)
        }
        .font(.title3.weight(.semibold))
        .foregroundColor(.secondary)
        .padding(.leading, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A short note under a card.
struct CardFooter: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.secondary)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A symbol on a tinted rounded square.
struct IconTile: View {
    let symbol: String
    var color: Color = .accentColor
    var size: CGFloat = 52

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .medium)) // fixed: a symbol sized to its tile
            .foregroundColor(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.14))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// A status in its color: a symbol and a few words.
struct StatusLine: View {
    let symbol: String
    let text: String
    let color: Color
    var font: Font = .subheadline.weight(.semibold)

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: symbol)
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(font)
        .foregroundColor(color)
    }
}

/// A wide button on a tint of the accent color, the action of a card.
struct TintedButtonStyle: ButtonStyle {
    /// The label's color; the text color unless the action needs another,
    /// such as red for removing.
    var color: Color = Palette.text
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(isEnabled ? color : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .glassSurface(cornerRadius: 12, inset: true)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// A package's action, as a full-width glass capsule with a bold label:
/// GET, UPDATE, a price or REMOVE.
struct CapsuleButtonStyle: ButtonStyle {
    var color: Color = Palette.text
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.heavy))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundColor(isEnabled ? color : .secondary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .glassSurface(cornerRadius: 22, inset: true)
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// A row in a card that highlights while it is pressed.
struct CardRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.primary)
            .contentShape(Rectangle())
            .background(configuration.isPressed ? Color(.systemGray4).opacity(0.5) : Color.clear)
    }
}

/// The chevron at the end of a row that opens a page.
struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundColor(Color(.tertiaryLabel))
            .accessibilityHidden(true)
    }
}

// MARK: Tab bar

enum AppTab: Hashable {
    case featured, sources, queue, installed, search
}

/// The tab bar before iOS 26, drawn after iOS 26's: a floating capsule of
/// tabs on a blurred background, and Search apart as a round button.
struct FloatingTabBar: View {
    @Binding var selection: AppTab
    let queueCount: Int
    /// The updates waiting, on the Installed tab.
    var updateCount = 0

    static let regularHeight: CGFloat = 64
    /// On an iPhone on its side, where the window is short.
    static let compactHeight: CGFloat = 50
    /// The widest the bar gets, Search included, on an iPad or an iPhone on
    /// its side: four tabs do not need the whole width.
    static let maxWidth: CGFloat = 520

    static func height(compact: Bool) -> CGFloat {
        compact ? compactHeight : regularHeight
    }

    @Environment(\.verticalSizeClass) private var verticalSize

    private var compact: Bool { verticalSize == .compact }
    private var height: CGFloat { Self.height(compact: compact) }

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 0) {
                item(.featured, "Featured", "star")
                item(.sources, "Sources", "tray.full")
                item(.queue, "Queue", "tray.and.arrow.down", badge: queueCount)
                item(.installed, "Installed", "shippingbox", badge: updateCount)
            }
            .padding(compact ? 4 : 5)
            .frame(height: height)
            .glassSurface(cornerRadius: height / 2)

            Button {
                selection = .search
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: compact ? 19 : 22, weight: selection == .search ? .bold : .medium)) // fixed: tab bar symbol
                    .foregroundColor(Palette.text)
                    .frame(width: height, height: height)
                    .glassSurface(cornerRadius: height / 2, inset: selection == .search)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search")
            .accessibilityAddTraits(selection == .search ? .isSelected : [])
            .accessibilityShowsLargeContentViewer {
                Label("Search", systemImage: "magnifyingglass")
            }
        }
        .frame(maxWidth: Self.maxWidth)
        .padding(.horizontal, 14)
        .padding(.bottom, 2)
    }

    private func item(_ tab: AppTab, _ title: String, _ symbol: String, badge: Int = 0) -> some View {
        let selected = selection == tab
        return Button {
            selection = tab
        } label: {
            VStack(spacing: compact ? 1 : 3) {
                Image(systemName: selected ? symbol + ".fill" : symbol)
                    .font(.system(size: compact ? 16 : 19, weight: .medium)) // fixed: tab bar symbol
                    .frame(height: compact ? 18 : 22)
                    .overlay(alignment: .topTrailing) {
                        if badge > 0 {
                            Text(badge.formatted())
                                .font(.caption2.bold())
                                .foregroundColor(.white)
                                .padding(.horizontal, 5)
                                .frame(minWidth: 17, minHeight: 17)
                                .background(Color.red, in: Capsule())
                                .offset(x: 12, y: -6)
                        }
                    }
                Text(title)
                    .font(.system(size: 11, weight: .semibold)) // fixed: tab bar label, large in the Large Content Viewer
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundColor(Palette.text)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if selected {
                    Capsule()
                        .fill(Color.clear)
                        .glassSurface(cornerRadius: 30, inset: true)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(badge > 0 ? "\(title), \(badge)" : title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        // Its label stays small, as in UIKit's tab bar; holding it shows
        // it large at the accessibility text sizes.
        .accessibilityShowsLargeContentViewer {
            Label(title, systemImage: symbol)
        }
    }
}

extension View {
    /// Room at the bottom of a tab for the floating tab bar, before iOS 26,
    /// so the last rows of every page in the tab scroll above it; extra is
    /// for the queue bar above the tab bar.
    @ViewBuilder
    func floatingTabBarSpace(extra: CGFloat = 0) -> some View {
        if #available(iOS 26, *) {
            self
        } else {
            modifier(FloatingTabBarSpace(extra: extra))
        }
    }
}

/// The room for the floating tab bar at its height in this window.
private struct FloatingTabBarSpace: ViewModifier {
    let extra: CGFloat
    @Environment(\.verticalSizeClass) private var verticalSize

    func body(content: Content) -> some View {
        let spaced = content.background(TabBarRoom(room: FloatingTabBar.height(compact: verticalSize == .compact) + 6 + extra))
        // iPadOS 18 draws the system tab bar at the top of the window, and
        // SwiftUI shows it again whenever it updates the tab view unless
        // each tab asks for it hidden.
        if #available(iOS 16, *) {
            spaced.toolbar(.hidden, for: .tabBar)
        } else {
            spaced
        }
    }
}

/// Gives a tab's controller extra room at the bottom, in UIKit. Room made
/// with SwiftUI around a NavigationView does not reach the pages it pushes;
/// the safe area of the tab's own controller reaches all of them.
private struct TabBarRoom: UIViewControllerRepresentable {
    let room: CGFloat

    func makeUIViewController(context: Context) -> Probe {
        let probe = Probe()
        probe.room = room
        return probe
    }

    func updateUIViewController(_ controller: Probe, context: Context) {
        controller.room = room
        controller.apply()
    }

    final class Probe: UIViewController {
        var room: CGFloat = 0

        override func loadView() {
            view = UIView()
            view.isUserInteractionEnabled = false
            view.backgroundColor = .clear
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            apply()
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            apply()
        }

        /// The controller the tab bar controller holds for this tab.
        func apply() {
            var controller: UIViewController = self
            while let parent = controller.parent, !(parent is UITabBarController) {
                controller = parent
            }
            guard let tabs = controller.parent as? UITabBarController else { return }
            // iPadOS 18 draws the system tab bar as a bar at the top of the
            // window, which hiding UITabBar does not reach: left alone it
            // showed as an empty bar above every page.
            if #available(iOS 18, *), !tabs.isTabBarHidden {
                tabs.setTabBarHidden(true, animated: false)
            }
            let room = self.room
            if controller.additionalSafeAreaInsets.bottom != room {
                UIView.animate(withDuration: 0.3) {
                    controller.additionalSafeAreaInsets.bottom = room
                    controller.view.layoutIfNeeded()
                }
            }
        }
    }
}

/// Rows in one card with a line between them, as a source's sections are
/// shown. The rows are made as they scroll into view, for long lists.
struct CardRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    /// Where the line between rows starts, past the icon.
    var dividerInset: CGFloat = 70
    /// For package lists: rows side by side on an iPad (RowGrid).
    var grid = false
    @ViewBuilder let row: (Item) -> Row
    @Environment(\.columnWidth) private var columnWidth
    @Environment(\.columnFills) private var columnFills

    /// Past this many rows the card is drawn row by row (CardSlice), so
    /// that scrolling draws only the rows on screen; one card around
    /// hundreds of rows is drawn whole, and clipped, whenever a row appears.
    static var slicedFrom: Int { 21 }

    var body: some View {
        let columns = grid ? RowGrid.columns(in: columnWidth, fills: columnFills) : 1
        if columns > 1 {
            let lines = GridLine.lines(of: items, by: columns)
            if lines.count >= Self.slicedFrom {
                LazyVStack(spacing: 0) {
                    ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
                        SlicedRow(first: index == 0, last: index == lines.count - 1, dividerInset: dividerInset) {
                            GridLineRow(items: line.items, columns: columns, row: row)
                        }
                    }
                }
            } else {
                Card(padding: 0) {
                    DividedRows(items: lines, dividerInset: dividerInset) { line in
                        GridLineRow(items: line.items, columns: columns, row: row)
                    }
                }
            }
        } else if items.count >= Self.slicedFrom {
            LazyVStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    SlicedRow(first: index == 0, last: index == items.count - 1, dividerInset: dividerInset) {
                        row(item)
                    }
                }
            }
        } else {
            Card(padding: 0) {
                DividedRows(items: items, dividerInset: dividerInset, row: row)
            }
        }
    }
}

/// Package rows side by side on an iPad, as Sileo lays out its package
/// lists there: as many across the card as fit at least minimumWidth points
/// wide each, three or four on a 12.9-inch iPad. One to a line on an
/// iPhone, and wherever the column is not measured, as in a sheet.
enum RowGrid {
    static let minimumWidth: CGFloat = 300

    /// width: the page's column (EnvironmentValues.columnWidth), its
    /// margins included; fills: whether that column fills the window
    /// (EnvironmentValues.columnFills); besides: room the list leaves at its
    /// side, as for the letter index.
    static func columns(in width: CGFloat?, fills: Bool, besides: CGFloat = 0) -> Int {
        guard fills, let width else { return 1 }
        return max(1, Int((width - 32 - besides) / minimumWidth))
    }
}

/// One line of a grid of rows: up to as many items as there are columns.
struct GridLine<Item: Identifiable>: Identifiable {
    let items: [Item]
    var id: Item.ID { items[0].id }

    static func lines(of items: [Item], by columns: Int) -> [GridLine] {
        stride(from: 0, to: items.count, by: max(1, columns)).map {
            GridLine(items: Array(items[$0..<min($0 + columns, items.count)]))
        }
    }
}

/// A line's rows side by side, each as wide as a column and as tall as the
/// tallest of them; the columns a short last line leaves are empty.
struct GridLineRow<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let columns: Int
    let row: (Item) -> Row

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(items) { item in
                row(item)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            ForEach(0..<max(0, columns - items.count), id: \.self) { _ in
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: 0)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Rows grouped under the first letter of their names, as Contacts groups
/// names: each group a card under its letter. sections: the groups
/// (LetterIndex.sections); nil for one card, as a filtered list is
/// shown. LetterIndexBar, on the side of the scroll view, jumps to a group.
struct LetterCardRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    let sections: [LetterIndex.Section]?
    var dividerInset: CGFloat = 70
    /// For package lists: rows side by side on an iPad (RowGrid).
    var grid = false
    @ViewBuilder let row: (Item) -> Row
    @Environment(\.columnWidth) private var columnWidth
    @Environment(\.columnFills) private var columnFills

    var body: some View {
        if let sections {
            let columns = grid ? RowGrid.columns(in: columnWidth, fills: columnFills, besides: LetterIndexBar.room) : 1
            // One lazy stack for every group, so that a long list draws only
            // the rows on screen.
            LazyVStack(spacing: 0) {
                ForEach(Array(sections.enumerated()), id: \.offset) { number, section in
                    LetterHeading(letter: section.letter)
                        .padding(.top, number == 0 ? 0 : 14)
                        .padding(.bottom, 6)
                        .id(LetterIndexBar.anchor(number))
                    if columns > 1 {
                        ForEach(Array(stride(from: section.range.lowerBound, to: section.range.upperBound, by: columns)),
                                id: \.self) { start in
                            let end = min(start + columns, section.range.upperBound)
                            SlicedRow(first: start == section.range.lowerBound, last: end == section.range.upperBound,
                                      dividerInset: dividerInset) {
                                GridLineRow(items: Array(items[start..<end]), columns: columns, row: row)
                            }
                        }
                    } else {
                        ForEach(section.range, id: \.self) { index in
                            SlicedRow(first: index == section.range.lowerBound, last: index == section.range.upperBound - 1,
                                      dividerInset: dividerInset) {
                                row(items[index])
                            }
                        }
                    }
                }
            }
        } else {
            CardRows(items: items, dividerInset: dividerInset, grid: grid, row: row)
        }
    }
}

/// The letter over a group of rows.
private struct LetterHeading: View {
    let letter: String

    var body: some View {
        Text(letter)
            .font(.subheadline.weight(.bold))
            .foregroundColor(.secondary)
            .padding(.leading, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The letters on the side of a long list, "#" and A to Z, as in Contacts:
/// touching or sliding over a letter scrolls to its group, with a tick of
/// feedback for each letter, and the letter shows large beside the finger.
/// A letter the list does not have goes to the next one it has.
struct LetterIndexBar: View {
    let sections: [LetterIndex.Section]
    /// Scrolls to a group, by its position in sections.
    let jump: (Int) -> Void

    /// How much room the list leaves on its trailing side for the index.
    static let room: CGFloat = 28

    /// The scroll position of a group's letter in LetterCardRows.
    static func anchor(_ section: Int) -> String {
        "letter-section-\(section)"
    }
    @State private var touched: String?
    @State private var feedback = UISelectionFeedbackGenerator()
    /// The group to scroll to once the scroll view is free: a finger
    /// sliding fast passes several letters while one scroll is laid out, and
    /// only the last of them is scrolled to.
    @State private var pending: Int?

    var body: some View {
        GeometryReader { proxy in
            let step = min(15, max(8, (proxy.size.height - 24) / CGFloat(LetterIndex.letters.count)))
            let height = step * CGFloat(LetterIndex.letters.count)
            let present = Set(sections.map(\.letter))
            VStack(spacing: 0) {
                ForEach(LetterIndex.letters, id: \.self) { letter in
                    Text(letter)
                        .font(.system(size: min(11, step - 1), weight: .semibold)) // fixed: index letters fit the step
                        .foregroundColor(present.contains(letter) ? .primary : .secondary.opacity(0.45))
                        .frame(width: 22, height: step)
                }
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 2)
            .overlay(alignment: .topLeading) {
                // Beside its letter, so that the index is drawn again only
                // when the letter changes, not at every move of the finger.
                if let touched, let row = LetterIndex.letters.firstIndex(of: touched) {
                    Text(touched)
                        .font(.title.weight(.bold))
                        .frame(width: 56, height: 56)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .offset(x: -70, y: min(max(4 + (CGFloat(row) + 0.5) * step - 28, 0), height - 48))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        select(LetterIndex.letter(at: Double(value.location.y - 4), height: Double(height)))
                    }
                    .onEnded { _ in touched = nil }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Section index")
            .accessibilityValue(touched ?? sections.first?.letter ?? "")
            .accessibilityAdjustableAction { direction in
                let letters = sections.map(\.letter)
                let current = touched.flatMap { letters.firstIndex(of: $0) } ?? 0
                let next = direction == .increment ? min(current + 1, letters.count - 1) : max(current - 1, 0)
                guard letters.indices.contains(next) else { return }
                touched = letters[next]
                jump(next)
            }
        }
        .frame(width: 80)
        .padding(.trailing, 2)
    }

    private func select(_ letter: String) {
        guard letter != touched else { return }
        touched = letter
        feedback.selectionChanged()
        feedback.prepare()
        guard let section = LetterIndex.section(for: letter, in: sections) else { return }
        let scheduled = pending != nil
        pending = section
        guard !scheduled else { return }
        DispatchQueue.main.async {
            guard let section = pending else { return }
            pending = nil
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                jump(section)
            }
        }
    }
}

extension View {
    /// The letter index on the trailing side of a scroll view whose rows are
    /// grouped by LetterCardRows; none when sections is nil.
    func letterIndex(_ sections: [LetterIndex.Section]?, proxy: ScrollViewProxy) -> some View {
        overlay(alignment: .trailing) {
            if let sections {
                LetterIndexBar(sections: sections) { number in
                    proxy.scrollTo(LetterIndexBar.anchor(number), anchor: .top)
                }
            }
        }
    }
}

/// A row of a long card: its share of the card behind it, the line above
/// it, and rounded outer corners on the first and last rows.
private struct SlicedRow<Content: View>: View {
    let first: Bool
    let last: Bool
    let dividerInset: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        Group {
            if first || last {
                lined.clipShape(CornerRoundedRectangle(radius: 22, corners: CardSlice.corners(first: first, last: last)))
            } else {
                lined
            }
        }
        .background(CardSlice(first: first, last: last))
    }

    private var lined: some View {
        content()
            .overlay(alignment: .top) {
                if !first {
                    Divider()
                        .padding(.leading, dividerInset)
                }
            }
    }
}

/// One row's share of a glass card: the fill and the edge, with the outer
/// corners rounded on the first and last rows. Both run from left to right,
/// so that the rows join into one card.
struct CardSlice: View {
    let first: Bool
    let last: Bool

    var body: some View {
        CornerRoundedRectangle(radius: 22, corners: Self.corners(first: first, last: last))
            .fill(LinearGradient(colors: [Palette.surfaceTop, Palette.surfaceBottom],
                                 startPoint: .leading, endPoint: .trailing))
            .overlay(
                SliceEdge(first: first, last: last, radius: 22)
                    .stroke(LinearGradient(colors: [Palette.highlight.opacity(0.88), Palette.edge.opacity(0.85)],
                                           startPoint: .leading, endPoint: .trailing),
                            lineWidth: 1)
            )
    }

    static func corners(first: Bool, last: Bool) -> UIRectCorner {
        var corners: UIRectCorner = []
        if first { corners.formUnion([.topLeft, .topRight]) }
        if last { corners.formUnion([.bottomLeft, .bottomRight]) }
        return corners
    }
}

/// The edge of a CardSlice: both sides, and the top or the bottom with
/// their rounded corners on the first or last row.
struct SliceEdge: Shape {
    let first: Bool
    let last: Bool
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let frame = rect.insetBy(dx: 0.5, dy: 0)
        let top = first ? frame.minY + 0.5 : frame.minY
        let bottom = last ? frame.maxY - 0.5 : frame.maxY
        let ends = (first ? 1 : 0) + (last ? 1 : 0)
        let radius = max(0, min(self.radius, frame.width / 2, ends > 0 ? (bottom - top) / CGFloat(ends) : self.radius))
        var path = Path()
        path.move(to: CGPoint(x: frame.minX, y: last ? bottom - radius : bottom))
        if first {
            path.addLine(to: CGPoint(x: frame.minX, y: top + radius))
            path.addArc(tangent1End: CGPoint(x: frame.minX, y: top), tangent2End: CGPoint(x: frame.minX + radius, y: top),
                        radius: radius)
            path.addLine(to: CGPoint(x: frame.maxX - radius, y: top))
            path.addArc(tangent1End: CGPoint(x: frame.maxX, y: top), tangent2End: CGPoint(x: frame.maxX, y: top + radius),
                        radius: radius)
        } else {
            path.addLine(to: CGPoint(x: frame.minX, y: top))
            path.move(to: CGPoint(x: frame.maxX, y: top))
        }
        if last {
            path.addLine(to: CGPoint(x: frame.maxX, y: bottom - radius))
            path.addArc(tangent1End: CGPoint(x: frame.maxX, y: bottom), tangent2End: CGPoint(x: frame.maxX - radius, y: bottom),
                        radius: radius)
            path.addLine(to: CGPoint(x: frame.minX + radius, y: bottom))
            path.addArc(tangent1End: CGPoint(x: frame.minX, y: bottom), tangent2End: CGPoint(x: frame.minX, y: bottom - radius),
                        radius: radius)
        } else {
            path.addLine(to: CGPoint(x: frame.maxX, y: bottom))
        }
        return path
    }
}

/// Rows with a line between them, made as they scroll into view.
struct DividedRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    var dividerInset: CGFloat = 70
    /// For package lists: rows side by side on an iPad (RowGrid).
    var grid = false
    @ViewBuilder let row: (Item) -> Row
    @Environment(\.columnWidth) private var columnWidth
    @Environment(\.columnFills) private var columnFills

    var body: some View {
        let columns = grid ? RowGrid.columns(in: columnWidth, fills: columnFills) : 1
        if columns > 1 {
            let lines = GridLine.lines(of: items, by: columns)
            LazyVStack(spacing: 0) {
                ForEach(lines) { line in
                    GridLineRow(items: line.items, columns: columns, row: row)
                        .overlay(alignment: .top) {
                            if line.id != lines.first?.id {
                                Divider()
                                    .padding(.leading, dividerInset)
                            }
                        }
                }
            }
        } else {
            rows
        }
    }

    private var rows: some View {
        LazyVStack(spacing: 0) {
            ForEach(items) { item in
                row(item)
                    .overlay(alignment: .top) {
                        if item.id != items.first?.id {
                            Divider()
                                .padding(.leading, dividerInset)
                        }
                    }
            }
        }
    }
}

/// A package's icon when it loads; until then, or when it has none, its
/// section's symbol on its section's color.
struct PackageIcon: View {
    let urls: [URL]
    let section: String?
    var size: CGFloat = 44

    var body: some View {
        let tile = IconTile(symbol: SectionSymbol.name(for: section), color: SectionSymbol.color(for: section), size: size)
        if urls.isEmpty {
            tile
        } else {
            RemoteImage(urls: urls, maxPixels: Int(size * 3)) { tile }
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
                .accessibilityHidden(true)
        }
    }
}

// MARK: Tool cards

/// The top of a tool card, as on the System screen and the Queue: an icon,
/// a title, and what is under it (a status, a note).
struct ToolHeader<Content: View>: View {
    let symbol: String
    var color: Color = .accentColor
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconTile(symbol: symbol, color: color, size: 40)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// What a tool does, in a card.
struct ToolNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// Tool cards in a column of moderate width, centered on wide screens.
    func toolColumn() -> some View {
        windowColumn(maxWidth: PageLayout.toolWidth)
    }

    /// Centered at most maxWidth wide, or as wide as the window where pages
    /// fill it (PageLayout); unlike pageColumn, nothing is measured.
    func windowColumn(maxWidth: CGFloat) -> some View {
        modifier(WindowColumn(maxWidth: maxWidth))
    }
}

private struct WindowColumn: ViewModifier {
    let maxWidth: CGFloat
    @ObservedObject private var window = WindowShape.shared

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: PageLayout.fills(window.size) ? .infinity : maxWidth)
            .frame(maxWidth: .infinity)
    }
}

// MARK: Wide windows

/// How wide pages get. Where pages fill the window, pages, sheets and their
/// cards are as wide as it, with only their margins at the sides: on an
/// iPad, the larger screens too, and on an iPhone Duo open, upright or on
/// its side. On an iPhone on its side, a page's cards and rows stay in a
/// column in the middle of the window instead of stretching across it; on
/// an iPhone held upright, or an iPhone Duo closed, the column is the
/// window.
enum PageLayout {
    static let isPad = UIDevice.current.userInterfaceIdiom == .pad
    /// Lists and cards, padding included, where pages do not fill the
    /// window.
    static let readableWidth: CGFloat = 760
    /// A package's page, padding included.
    static let packageWidth: CGFloat = 592
    /// The cards of a tool's page or sheet, such as Burrow's or the queue's.
    static let toolWidth: CGFloat = 380
    /// What views size themselves by before the column has been measured.
    static let assumedWidth: CGFloat = 390
    /// The shortest side of a window whose pages fill it on an iPhone. An
    /// iPhone Duo open is at least 669 points both ways; an iPhone on its
    /// side is wide but at most 440 points tall, and its closed screen at
    /// most 466 points wide.
    static let fillingSide: CGFloat = 600
    /// The narrowest window that shows Sources beside the page of the source
    /// chosen. An iPhone Duo open upright, 669 points wide, would leave the
    /// sources a column too narrow for their names.
    static let splitWidth: CGFloat = 700

    /// Whether pages fill a window of this size (WindowShape): on an iPad
    /// always, and on an iPhone in a window at least fillingSide points
    /// wide and tall.
    static func fills(_ window: CGSize) -> Bool {
        isPad || min(window.width, window.height) >= fillingSide
    }
}

/// The size of the app's window, safe areas included, which changes as an
/// iPhone Duo opens and closes and as a device turns; set by
/// measuringWindow() on the root view. Sheets read it too, which do not
/// always get the environment of the view that presents them. Only
/// updated on the main thread, by SwiftUI's layout.
final class WindowShape: ObservableObject {
    static let shared = WindowShape()
    @Published private(set) var size: CGSize = .zero

    func update(_ size: CGSize) {
        if size.width > 0, size.height > 0, size != self.size {
            self.size = size
        }
    }
}

private struct WindowSizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next != .zero {
            value = next
        }
    }
}

extension View {
    /// Keeps WindowShape up to date with the window this view fills.
    func measuringWindow() -> some View {
        background(GeometryReader { proxy in
            Color.clear.preference(key: WindowSizeKey.self, value: proxy.size)
        }
        .ignoresSafeArea())
        .onPreferenceChange(WindowSizeKey.self) { size in
            WindowShape.shared.update(size)
        }
    }
}

private struct ColumnWidthKey: PreferenceKey {
    static var defaultValue: CGFloat?

    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
        value = value ?? nextValue()
    }
}

private struct ColumnWidthEnvironmentKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

private struct ColumnFillsEnvironmentKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The width of the page's column, padding included, once measured:
    /// the window's or a split view pane's where pages fill the window,
    /// never the screen's.
    var columnWidth: CGFloat? {
        get { self[ColumnWidthEnvironmentKey.self] }
        set { self[ColumnWidthEnvironmentKey.self] = newValue }
    }

    /// Whether the page's column fills the window (PageLayout), so that
    /// package lists can lay their rows side by side (RowGrid).
    var columnFills: Bool {
        get { self[ColumnFillsEnvironmentKey.self] }
        set { self[ColumnFillsEnvironmentKey.self] = newValue }
    }
}

/// Centers its content in a column at most maxWidth wide, and tells the
/// views inside how wide the column turned out.
private struct PageColumn: ViewModifier {
    let maxWidth: CGFloat
    @State private var width: CGFloat?
    @ObservedObject private var window = WindowShape.shared

    func body(content: Content) -> some View {
        let fills = PageLayout.fills(window.size)
        content
            .environment(\.columnWidth, width)
            .environment(\.columnFills, fills)
            .frame(maxWidth: fills ? .infinity : maxWidth)
            .background(GeometryReader { proxy in
                Color.clear.preference(key: ColumnWidthKey.self, value: proxy.size.width)
            })
            .onPreferenceChange(ColumnWidthKey.self) { measured in
                if let measured, measured > 0, measured != width {
                    width = measured
                }
            }
            .frame(maxWidth: .infinity)
    }
}

/// Keeps both columns of the split view it is inside on screen, upright
/// too, as Sileo's Sources do on an iPad: SwiftUI's column navigation hides
/// the first column of an iPad held upright behind a button. Each column
/// carries one, since a hidden column's never appears.
struct SplitColumnsShown: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Probe {
        Probe()
    }

    func updateUIViewController(_ controller: Probe, context: Context) {
        controller.apply()
    }

    final class Probe: UIViewController {
        override func loadView() {
            view = UIView()
            view.isUserInteractionEnabled = false
            view.backgroundColor = .clear
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            apply()
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            apply()
        }

        // After a rotation or a window resize, which can bring the hidden
        // column back.
        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            apply()
        }

        func apply() {
            var controller: UIViewController? = self
            while let current = controller, !(current is UISplitViewController) {
                controller = current.parent
            }
            guard let split = controller as? UISplitViewController else { return }
            if split.preferredDisplayMode != .oneBesideSecondary {
                split.preferredDisplayMode = .oneBesideSecondary
            }
            split.preferredSplitBehavior = .tile
            split.presentsWithGesture = false
        }
    }
}

/// A large title on an iPhone held upright; over a centered column, in a
/// regular-width window, the title sits in the middle of the bar above it.
/// Not on an iPad with iOS 26, whose tab bar takes the middle of the bar
/// and leaves a page there without a title.
private struct TitleOverColumn: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSize

    private var inline: Bool {
        if #available(iOS 26, *), UIDevice.current.userInterfaceIdiom == .pad {
            return false
        }
        return horizontalSize == .regular
    }

    func body(content: Content) -> some View {
        if inline {
            content.navigationBarTitleDisplayMode(.inline)
        } else {
            content
        }
    }
}

extension View {
    /// The page's content in a centered column; see PageLayout.
    func pageColumn(maxWidth: CGFloat = PageLayout.readableWidth) -> some View {
        modifier(PageColumn(maxWidth: maxWidth))
    }

    /// For a page with a large title whose content is in a column.
    func titleOverColumn() -> some View {
        modifier(TitleOverColumn())
    }
}

/// A card whose first row opens and folds the rest, as a source's sections
/// look: an icon, the title, how many it holds, and a chevron that turns
/// down when it opens.
struct CollapsibleCard<Content: View>: View {
    let title: String
    let symbol: String
    var color: Color = .accentColor
    let count: Int
    @Binding var expanded: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        Card(padding: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    expanded.toggle()
                }
            } label: {
                HStack(spacing: 14) {
                    IconTile(symbol: symbol, color: color, size: 36)
                    Text(title)
                        .font(.body.weight(.semibold))
                        .lineLimit(growing: 1)
                    Spacer(minLength: 8)
                    Text(count.formatted())
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(Color(.tertiaryLabel))
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .buttonStyle(CardRowButtonStyle())
            .accessibilityLabel("\(title), \(count)")
            .accessibilityValue(expanded ? "Shown" : "Hidden")
            .accessibilityHint(expanded ? "Hides the list." : "Shows the list.")
            if expanded {
                Divider()
                    .padding(.leading, 66)
                content()
            }
        }
    }
}

/// The background of a row in a List drawn as a card: the first and last
/// rows round their outer corners as cards do. A List keeps its swipe
/// actions and selection, which a card of rows cannot.
struct CardCellBackground: View {
    let first: Bool
    let last: Bool

    var body: some View {
        CornerRoundedRectangle(radius: 22, corners: corners)
            .fill(LinearGradient(colors: [Palette.surfaceTop, Palette.surfaceBottom.opacity(0.85)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private var corners: UIRectCorner {
        var corners: UIRectCorner = []
        if first { corners.formUnion([.topLeft, .topRight]) }
        if last { corners.formUnion([.bottomLeft, .bottomRight]) }
        return corners
    }
}

/// A rectangle with some corners rounded.
struct CornerRoundedRectangle: Shape {
    let radius: CGFloat
    let corners: UIRectCorner

    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(roundedRect: rect, byRoundingCorners: corners,
                          cornerRadii: CGSize(width: radius, height: radius)).cgPath)
    }
}

// MARK: Launch

/// The first screen at launch: Codling's icon while the sources refresh,
/// so that Featured opens with what the sources have now. It can be
/// skipped; the refresh goes on.
struct LaunchView: View {
    @ObservedObject var sources: SourcesModel
    let skip: () -> Void
    @State private var canSkip = false

    var body: some View {
        let total = sources.rows.count
        let done = sources.rows.filter { $0.activity == .idle }.count
        VStack(spacing: 18) {
            Spacer()
            Image("CodlingIcon")
                .resizable()
                .scaledToFill()
                .frame(width: 104, height: 104)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
                .accessibilityHidden(true)
            Text("Codling")
                .font(.largeTitle.bold())
            VStack(spacing: 8) {
                if total > 0 && sources.isRefreshing {
                    ProgressView(value: Double(done), total: Double(total))
                        .frame(maxWidth: 220)
                    Text("Refreshing sources · \(done) of \(total)")
                        .font(.footnote.monospacedDigit())
                        .foregroundColor(.secondary)
                } else {
                    ProgressView()
                    Text("Reading your sources")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .frame(height: 50)
            Spacer()
            Button("Skip", action: skip)
                .font(.body.weight(.semibold))
                .opacity(canSkip ? 1 : 0)
                .disabled(!canSkip)
                .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WallBackground())
        .task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            withAnimation { canSkip = true }
        }
        .accessibilityElement(children: .contain)
    }
}

extension View {
    /// Lets the warm wall show behind a List. Before iOS 16 a List draws a
    /// table view, whose background the app clears at launch.
    @ViewBuilder
    func hiddenListBackground() -> some View {
        if #available(iOS 16, *) {
            scrollContentBackground(.hidden)
        } else {
            self
        }
    }
}

// MARK: Large text

/// A name with its value beside it, or under it at the accessibility text
/// sizes, where side by side squeezes both into narrow columns.
struct NameValue<Name: View, Value: View>: View {
    @ViewBuilder let name: () -> Name
    @ViewBuilder let value: () -> Value
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        if size.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 3) {
                name()
                value()
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                name()
                Spacer(minLength: 8)
                value()
                    .multilineTextAlignment(.trailing)
            }
        }
    }
}

/// A line limit that grows at the accessibility text sizes, so that names
/// wrap there instead of ending in an ellipsis after a word or two.
private struct GrowingLineLimit: ViewModifier {
    let lines: Int
    @Environment(\.dynamicTypeSize) private var size

    func body(content: Content) -> some View {
        content.lineLimit(size.isAccessibilitySize ? lines + 2 : lines)
    }
}

extension View {
    func lineLimit(growing lines: Int) -> some View {
        modifier(GrowingLineLimit(lines: lines))
    }
}

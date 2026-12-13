import AppKit
import FrogArt

/// The menu under the menu bar icon. Its state is rebuilt each time it opens.
@MainActor public final class FrogMenu: NSObject, NSMenuDelegate {
    public let menu = NSMenu()
    private let login: LoginService
    private let isHidden: () -> Bool
    private let toggleHidden: () -> Void
    private let quit: () -> Void
    private let hideItem = NSMenuItem()
    private let loginItem = NSMenuItem()
    /// Set when macOS refused a change: the real setting just before the attempt. The note shows only while the
    /// system still says the same; once it differs (the owner changed it in System Settings) it is dropped.
    /// This is all that is kept: what the setting is comes from the system each time.
    private var refusedAt: LoginStatus?
    private let quitItem = NSMenuItem(title: "Quit Frog", action: nil, keyEquivalent: "")

    public init(login: LoginService, isHidden: @escaping () -> Bool,
                toggleHidden: @escaping () -> Void, quit: @escaping () -> Void) {
        self.login = login; self.isHidden = isHidden
        self.toggleHidden = toggleHidden; self.quit = quit
        super.init()
        for (item, action) in [(hideItem, #selector(hideChosen)),
                               (loginItem, #selector(loginChosen)),
                               (quitItem, #selector(quitChosen))] {
            item.target = self
            item.action = action
        }
        menu.autoenablesItems = false
        menu.addItem(hideItem)
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)
        menu.delegate = self
        refresh()
    }

    public func menuWillOpen(_ menu: NSMenu) { refresh() }

    private func refresh() {
        hideItem.title = isHidden() ? "Show Frog" : "Hide Frog"
        loginItem.isEnabled = true
        let status = login.status   // always asked of the system, never remembered
        if let refused = refusedAt, refused != status { refusedAt = nil }
        let note = refusedAt != nil ? " (Couldn't Change, Try Again)" : ""
        switch status {
        case .on:
            loginItem.title = "Open When Mac Starts" + note; loginItem.state = .on
        case .off:
            loginItem.title = "Open When Mac Starts" + note; loginItem.state = .off
        case .needsApproval:
            loginItem.title = "Open When Mac Starts (Allow in System Settings…)"; loginItem.state = .off
        case .unavailable:
            loginItem.title = "Open When Mac Starts (Not in Frog Dev)"; loginItem.state = .off
            loginItem.isEnabled = false
        }
    }

    @objc private func hideChosen() { toggleHidden() }
    @objc private func quitChosen() { quit() }
    @objc private func loginChosen() {
        switch login.status {
        case .on: attempt(from: .on, login.turnOff)
        case .off: attempt(from: .off, login.turnOn)
        case .needsApproval: login.openSettings()
        case .unavailable: break
        }
        refresh()
    }

    /// A change macOS refuses leaves the checkmark as it was, which alone tells the owner nothing: so the
    /// item says so at the next open, until a change works or the real setting is different.
    /// `before` is the setting when the owner chose: if the system changed it after all, it differs from
    /// that and nothing is said (a refusal that worked is no failure).
    private func attempt(from before: LoginStatus, _ change: () throws -> Void) {
        do { try change(); refusedAt = nil } catch { refusedAt = before }
    }

    /// The idle frog's silhouette (eyes cut out) as an 18-point template image, drawn with
    /// sharp edges for standard (1x) and Retina (2x) screens.
    public static func makeIcon() -> NSImage {
        let rows = Sprites.idle
        let image = NSImage(size: NSSize(width: 18, height: 18))
        for scale in [1, 2] {
            let side = 18 * scale
            guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
                                             bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                             isPlanar: false, colorSpaceName: .deviceRGB,
                                             bytesPerRow: 0, bitsPerPixel: 0) else { continue }
            rep.size = NSSize(width: 18, height: 18)
            // Every device pixel takes the art pixel under its centre: no blurring.
            let cols = rows.map(\.count).max() ?? 1
            let unit = Double(side) / Double(max(cols, rows.count))      // device pixels per art pixel
            let width = Double(cols) * unit, height = Double(rows.count) * unit
            let left = (Double(side) - width) / 2, top = (Double(side) - height) / 2
            if let data = rep.bitmapData {
                for p in 0..<(rep.bytesPerRow * side) { data[p] = 0 }
                for y in 0..<side {
                    for x in 0..<side {
                        let c = Int(((Double(x) + 0.5 - left) / unit.nextUp).rounded(.down))
                        let r = Int(((Double(y) + 0.5 - top) / unit.nextUp).rounded(.down))
                        guard c >= 0, c < cols, r >= 0, r < rows.count else { continue }
                        let row = Array(rows[r])
                        if c < row.count, row[c] != ".", row[c] != "b" { data[y * rep.bytesPerRow + x * 4 + 3] = 255 }
                    }
                }
            }
            image.addRepresentation(rep)
        }
        image.isTemplate = true
        return image
    }
}

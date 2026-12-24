import AppKit
import SwiftUI
import SkyfallSession

struct GuidanceSettings: View {
    @AppStorage(PointerMode.key) private var mode = PointerMode.follow.rawValue
    @AppStorage("Skyfall.guidance") private var enabled = false
    @AppStorage("Skyfall.guidanceMCP") private var agents = false
    @AppStorage("Skyfall.guidanceSeconds") private var seconds = 10
    @AppStorage("Skyfall.guidanceShape") private var style = "arrow"

    var body: some View {
        Section("System pointer") {
            Picker("Behavior", selection: $mode) {
                Text("Follow Skyfall").tag("follow")
                Text("Independent").tag("independent")
                Text("Never move my pointer").tag("never")
            }
            Text(mode == "independent"
                 ? "Use Accessibility first. Borrow and restore the pointer for mouse steps unless you intervene."
                 : mode == "never" ? "Stop before mouse clicks, scrolling or drawing. Apps can still change focus."
                 : "Glide to targets when handling your requests.")
                .font(.caption).foregroundStyle(.secondary)
        }
        Section("Spatial annotations") {
            Toggle("Annotate point and highlight requests", isOn: $enabled)
            if enabled {
                Picker("Point style", selection: $style) {
                    ForEach(ScreenMark.Shape.allCases, id: \.rawValue) { shape in
                        Text(shape.rawValue.capitalized).tag(shape.rawValue)
                    }
                }
                Toggle("Allow guidance from permitted coding agents", isOn: $agents)
                Stepper("Preview and agent marks: \(seconds)s", value: $seconds, in: 3...30)
                Text("Use the menu bar to preview or clear marks. Personal requests follow the answer card.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct GuidanceLayer: View {
    let marks: [ScreenMark]
    var origin: CGPoint = .zero
    var tint: Color = .accentColor

    static func anchor(_ rect: CGRect, size: CGSize) -> CGPoint {
        let x = min(max(rect.midX, 118), max(118, size.width - 118))
        let y = rect.minY > 166 ? rect.minY - 128 : rect.maxY + 128
        return CGPoint(x: x, y: min(max(y, 54), max(54, size.height - 54)))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Color.clear
                ForEach(marks.indices, id: \.self) { index in
                    mark(marks[index], size: geo.size, number: index + 1)
                }
            }
            .clipped()
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder private func mark(_ item: ScreenMark, size: CGSize, number: Int) -> some View {
        let r = item.rect.offsetBy(dx: -origin.x, dy: -origin.y).insetBy(dx: -4, dy: -4)
        let c = CGPoint(x: r.midX, y: r.midY)
        let label = Self.anchor(r, size: size)
        let start = item.end == nil ? label : c
        let end = item.end.map { CGPoint(x: $0.x - origin.x, y: $0.y - origin.y) } ?? c
        switch item.shape {
        case .spotlight:
            Path { path in
                path.addRect(CGRect(origin: .zero, size: size))
                path.addRoundedRect(in: r, cornerSize: CGSize(width: 8, height: 8))
            }.fill(.black.opacity(0.34), style: FillStyle(eoFill: true))
        case .rectangle, .highlight, .ellipse:
            Path { path in
                if item.shape == .ellipse { path.addEllipse(in: r) }
                else { path.addRoundedRect(in: r, cornerSize: CGSize(width: 6, height: 6)) }
            }
            .stroke(tint, lineWidth: 3)
            .background {
                if item.shape == .highlight {
                    RoundedRectangle(cornerRadius: 6).fill(tint.opacity(0.22))
                        .frame(width: r.width, height: r.height).position(c)
                }
            }
        case .arrow, .line, .bubble:
            Path { path in
                path.move(to: start)
                path.addLine(to: end)
                if item.shape == .arrow {
                    let angle = atan2(end.y - start.y, end.x - start.x)
                    for delta in [CGFloat(-0.5), CGFloat(0.5)] {
                        path.move(to: end)
                        path.addLine(to: CGPoint(x: end.x - 16 * cos(angle + delta),
                                                 y: end.y - 16 * sin(angle + delta)))
                    }
                }
            }
            .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            .shadow(color: .black.opacity(0.5), radius: 2)
        case .badge:
            Text(String(number)).font(.headline).foregroundStyle(.white)
                .frame(width: 28, height: 28).background(tint, in: Circle()).position(c)
        case .label:
            EmptyView()
        }
        if !item.text.isEmpty {
            Text(verbatim: item.text)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(4).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 190)
                .padding(10).foregroundStyle(.white)
                .background(.black.opacity(0.88), in: RoundedRectangle(cornerRadius: item.shape == .bubble ? 18 : 8))
                .overlay(RoundedRectangle(cornerRadius: item.shape == .bubble ? 18 : 8).stroke(tint))
                .position(label)
        }
    }
}

@MainActor
final class GuidanceController {
    private var panel: OverlayPanel?
    private var owner: String?
    private var expiry: Task<Void, Never>?

    func clear() {
        expiry?.cancel()
        expiry = nil
        panel?.orderOut(nil)
        panel = nil
        owner = nil
    }

    func show(pid: Int32, session: String, marks: [ScreenMark]) -> Bool {
        if marks.isEmpty {
            if session == owner { clear() }
            return true
        }
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: "Skyfall.guidance"), defaults.bool(forKey: "Skyfall.guidanceMCP"),
              NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
              let display = NSScreen.screens.first(where: { screen in
                  let frame = CGRect(origin: Self.origin(screen), size: screen.frame.size)
                  return marks.allSatisfy { frame.contains($0.rect) && ($0.end.map { frame.contains($0) } ?? true) }
              }) else { return false }
        let origin = Self.origin(display)
        present(GuidanceLayer(marks: marks, origin: origin), on: display, pid: pid, session: session)
        return true
    }

    static func origin(_ screen: NSScreen) -> CGPoint { origin(of: screen.frame) }

    /// The top-left corner of a screen's frame, counted from the top of the main screen.
    static func origin(of frame: NSRect) -> CGPoint {
        CGPoint(x: frame.minX, y: (NSScreen.screens.first?.frame.maxY ?? 0) - frame.maxY)
    }

    func preview(image: NSImage? = nil) {
        guard let screen = NSScreen.main else { return }
        let rect = CGRect(x: screen.frame.width / 2 - 64, y: screen.frame.height / 2 - 20, width: 128, height: 40)
        let style = ScreenMark.Shape(rawValue: UserDefaults.standard.string(forKey: "Skyfall.guidanceShape") ?? "") ?? .arrow
        if let image {
            present(Image(nsImage: image).resizable().scaledToFit()
                .frame(maxWidth: 420, maxHeight: 320).padding(6).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                .frame(maxWidth: .infinity, maxHeight: .infinity), on: screen)
        } else {
            present(GuidanceLayer(marks: [ScreenMark(style, rect, text: "Skyfall · Look here"),
                ScreenMark(.rectangle, rect)]), on: screen)
        }
    }

    private func present<V: View>(_ view: V, on screen: NSScreen, pid: Int32? = nil, session: String? = nil) {
        clear()
        let content = ZStack(alignment: .topLeading) {
            view
            Text(pid == nil ? "Skyfall · Preview" : "Skyfall · Agent guidance")
                .font(.caption.bold()).padding(7).foregroundStyle(.white).background(.black, in: Capsule()).padding(40)
        }
        let overlay = OverlayPanel(content: NSHostingView(rootView: content), frame: screen.frame)
        overlay.ignoresMouseEvents = true
        overlay.orderFrontRegardless()
        panel = overlay
        owner = session
        let defaults = UserDefaults.standard
        let seconds = min(30, max(3, defaults.object(forKey: "Skyfall.guidanceSeconds") as? Int ?? 10))
        expiry = Task { [weak self] in
            for _ in 0..<(seconds * 5) {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                if let pid, NSWorkspace.shared.frontmostApplication?.processIdentifier != pid
                    || !defaults.bool(forKey: "Skyfall.guidance") || !defaults.bool(forKey: "Skyfall.guidanceMCP") { break }
            }
            guard !Task.isCancelled else { return }
            self?.clear()
        }
    }
}

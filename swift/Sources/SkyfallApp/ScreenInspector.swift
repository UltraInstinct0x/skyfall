import AppKit
import SwiftUI
import SkyfallCore
import SkyfallSession

private struct Inspection: Sendable {
    var images: ImageInventory
    var controls: [CGRect]
    var walked: Bool
    var pointer: CGPoint?
    var hit: CGRect?
    var ms: Int
}

private struct InspectionView: View {
    let result: Inspection
    let origin: CGPoint
    let report: String?
    let controls: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            if controls {
                ForEach(Array(result.controls.indices.prefix(150)), id: \.self) { i in
                    outline(result.controls[i], "C\(i + 1)", .cyan)
                }
            }
            ForEach(Array(result.images.images.indices.prefix(64)), id: \.self) { i in
                let image = result.images.images[i]
                let suffix = ["png", "gif", "jpg", "jpeg", "webp"].contains(image.fileExtension ?? "")
                    ? image.fileExtension ?? "" : ""
                outline(image.bounds, "I\(i + 1) \(suffix)", .orange)
            }
            if let hit = result.hit { outline(hit, "Pointer", .green) }
            if let p = result.pointer {
                Circle().stroke(.green, lineWidth: 2).frame(width: 16, height: 16)
                    .position(x: p.x - origin.x, y: p.y - origin.y)
            }
            if let report {
                Text(verbatim: report)
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white).lineSpacing(4).padding(14)
                    .background(.black.opacity(0.89), in: RoundedRectangle(cornerRadius: 12))
                    .padding(.top, 44).padding(.leading, 18)
            }
        }
        .clipped().allowsHitTesting(false)
    }

    private func outline(_ bounds: CGRect, _ name: String, _ color: Color) -> some View {
        let r = bounds.offsetBy(dx: -origin.x, dy: -origin.y)
        return Rectangle().strokeBorder(color, lineWidth: 2)
            .frame(width: max(1, r.width), height: max(1, r.height))
            .overlay(alignment: .topLeading) {
                Text(verbatim: name).font(.caption.monospaced()).fixedSize()
                    .padding(2).background(color).foregroundStyle(.black)
            }
            .position(x: r.midX, y: r.midY)
    }
}

@MainActor
final class ScreenInspector {
    private var panels: [OverlayPanel] = []
    private var job: Task<Void, Never>?

    func clear() {
        job?.cancel()
        job = nil
        for panel in panels { panel.orderOut(nil) }
        panels.removeAll()
    }

    func inspect(snapshot: SessionSnapshot, controls: Bool) {
        clear()
        guard let app = NSWorkspace.shared.frontmostApplication else { return }
        let pid = app.processIdentifier
        let name = app.localizedName ?? "App"
        let previous = snapshot.target?.pid == pid ? snapshot.proposedAction?.visualTrace : nil
        job = Task { [weak self] in
            // Time to move from the menu back to a target without clicking.
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
            let result = await Task.detached(priority: .userInitiated) {
                let start = DispatchTime.now().uptimeNanoseconds
                let point = CGEvent(source: nil)?.location
                let hit = point.flatMap { ImageInventory.hit($0, pid: pid) }
                let scene = ImageInventory.scan(pid: pid)
                let tree = try? liveTree(frontPid: pid)
                let rects = tree?.elements.map { CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height) } ?? []
                let ms = Int((DispatchTime.now().uptimeNanoseconds - start) / 1_000_000)
                return Inspection(images: scene, controls: rects, walked: tree != nil,
                                  pointer: point, hit: hit?.bounds, ms: ms)
            }.value
            guard !Task.isCancelled, let self,
                  NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
            let pointer = result.hit.map { "\(Int($0.width)) × \(Int($0.height)) pt" } ?? "No AXImage hit"
            let count = result.walked ? String(result.controls.count) : "unavailable"
            let report = [
                "Skyfall  /  \(name)  /  \(result.ms) ms",
                "Orange images: \(result.images.images.count)" + (result.images.truncated ? " (partial)" : ""),
                "AX controls: \(count)" + (controls ? " (cyan)" : ""),
                "Pointer: \(pointer)",
                "Last request: \(previous ?? "No image trace")",
                "Snapshot · clears in 12s",
            ].joined(separator: "\n")
            let preferred = result.pointer.flatMap { p in
                NSScreen.screens.first { CGRect(origin: GuidanceController.origin($0), size: $0.frame.size).contains(p) }
            } ?? NSScreen.main
            for screen in NSScreen.screens {
                let view = InspectionView(result: result, origin: GuidanceController.origin(screen),
                                          report: screen == preferred ? report : nil, controls: controls)
                let panel = OverlayPanel(content: NSHostingView(rootView: view), frame: screen.frame)
                panel.ignoresMouseEvents = true
                panel.orderFrontRegardless()
                self.panels.append(panel)
            }
            for _ in 0..<60 {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
                if NSWorkspace.shared.frontmostApplication?.processIdentifier != pid { break }
            }
            self.clear()
        }
    }
}

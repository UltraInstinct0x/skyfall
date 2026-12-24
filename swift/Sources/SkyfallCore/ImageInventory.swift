import AppKit
import ApplicationServices

/// Image discovery is on demand. It never changes the model's actionable IDs.
public struct VisualImage: Sendable {
    public let bounds: CGRect
    public let ref: AXRef?
    public let fileExtension: String?
    public let web: Bool

    public init(bounds: CGRect, ref: AXRef? = nil, fileExtension: String? = nil, web: Bool = true) {
        self.bounds = bounds
        self.ref = ref
        self.fileExtension = fileExtension
        self.web = web
    }

    public func stillAtCenter(pid: Int32) -> Bool {
        guard let ref, let now = ImageInventory.hit(CGPoint(x: bounds.midX, y: bounds.midY), pid: pid),
              let other = now.ref else { return false }
        return ref.isSame(as: other) && now.fileExtension == fileExtension && now.bounds.contains(CGPoint(x: bounds.midX, y: bounds.midY))
    }
}

public struct ImageRequest: Sendable {
    public enum Kind: Sendable { case highlight, point, click, count, describe }
    public let kind: Kind
    public let underPointer: Bool
    public let index: Int?
    public let all: Bool
    public let format: String?

    public init?(_ text: String) {
        var words = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        if words.first == "please" { words.removeFirst() }
        if words.last == "please" { words.removeLast() }
        let nouns = ["image","picture","photo","gif","png","diagram","screenshot","graphic"]
        guard let found = words.first(where: { nouns.contains($0) || nouns.contains(String($0.dropLast())) && $0.last == "s" }) else { return nil }
        let noun = found.hasSuffix("s") ? String(found.dropLast()) : found
        format = ["gif","png"].contains(noun) ? noun : nil
        // "On this page" scopes the search, while "this image" points.
        let phrase = words.joined(separator: " ")
        let demonstrative = ["this ", "this a ", "this an "].contains { phrase.contains($0 + found) }
        underPointer = demonstrative || words.contains("cursor") || words.contains("mouse") || words.contains("pointer")
        all = words.contains("all")
        let ranks = ["first","second","third","fourth","fifth","sixth","seventh","eighth","ninth","tenth"]
        index = words.compactMap { ranks.firstIndex(of: $0) }.first
        let prefix = words.prefix(2).joined(separator: " ")
        if prefix == "how many" || words.first == "count" {
            kind = .count
        } else if ["highlight","point","click","select","outline"].contains(words.first ?? "") {
            let rest = words.dropFirst().filter { !["on","at","the","page","in","readme","screen","visible","all","this","under","my","mouse","cursor","pointer","here"].contains($0) && !ranks.contains($0) }
            guard Array(rest) == [found], words.filter({ ranks.contains($0) }).count <= 1 else { return nil }
            switch words.first {
            case "click", "select":
                guard !all, found == noun, !(underPointer && index != nil) else { return nil }
                kind = .click
            case "point": kind = .point
            default: kind = .highlight
            }
        } else if ["what","describe","explain","which","is","are","do","does","tell","why","where"].contains(words.first ?? "") || ["can you", "could you"].contains(prefix) && words.contains(where: { ["see","describe","explain","identify"].contains($0) }) {
            kind = .describe
        } else { return nil }
    }

    public func asksAboutFormat(_ task: String) -> Bool {
        guard format != nil else { return false }
        let words = task.lowercased().split { !$0.isLetter }.map(String.init)
        return words.contains("animated") || ["is", "are", "does", "do"].contains(words.first ?? "")
    }

    public func targets(in scene: ImageInventory, pointer: CGPoint?) -> [VisualImage] {
        let candidates = scene.images.filter { format == nil || $0.fileExtension == format }
        if underPointer {
            guard let pointer else { return [] }
            return Array(candidates.filter { $0.bounds.contains(pointer) }.sorted {
                $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height
            }.prefix(1))
        }
        if let index { return candidates.indices.contains(index) && !scene.truncated ? [candidates[index]] : [] }
        if all || kind == .count { return candidates }
        return candidates.count == 1 && !scene.truncated ? candidates : []
    }
}

public struct ImageInventory: Sendable {
    public let images: [VisualImage]
    public let truncated: Bool

    public init(_ items: [VisualImage], truncated: Bool = false) {
        let page = items.filter(\.web)
        images = (page.isEmpty ? items : page).sorted {
            $0.bounds.minY == $1.bounds.minY ? $0.bounds.minX < $1.bounds.minX : $0.bounds.minY < $1.bounds.minY
        }
        self.truncated = truncated
    }

    private static func rect(_ node: AXUIElement) -> CGRect? {
        let a = axCopyAttributes(node, ["AXPosition","AXSize"])
        guard let p = axPoint(a["AXPosition"]), let s = axSize(a["AXSize"]),
              s.0 > 0, s.1 > 0 else { return nil }
        let r = CGRect(x: p.0, y: p.1, width: s.0, height: s.1)
        return r.isInfinite || r.isNull ? nil : r
    }

    private static func image(_ node: AXUIElement, clip: CGRect, web: Bool) -> VisualImage? {
        guard let raw = rect(node) else { return nil }
        let box = raw.intersection(clip)
        guard !box.isEmpty, box.width >= 4, box.height >= 4 else { return nil }
        let value = axCopyAttribute(node, "AXURL").0
        let url = (value as? URL) ?? cfToString(value).flatMap { URL(string: $0) }
        return VisualImage(bounds: box, ref: AXRef(node), fileExtension: url?.pathExtension.lowercased(), web: web)
    }

    public static func hit(_ point: CGPoint, pid: Int32) -> VisualImage? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, axMessagingTimeout)
        var hit: AXUIElement?
        var owner: pid_t = 0
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit) == .success,
              let node = hit, AXUIElementGetPid(node, &owner) == .success, owner == pid,
              let window = frontWindowFrame(pid: pid), window.contains(point) else { return nil }
        var next: AXUIElement? = node
        for _ in 0..<6 {
            guard let current = next else { break }
            if cfToString(axCopyAttribute(current, "AXRole").0) == "AXImage" {
                return image(current, clip: window, web: true)
            }
            next = axCopyAttribute(current, "AXParent").0.flatMap(axElement(of:))
        }
        return nil
    }

    public static func scan(pid: Int32) -> Self {
        guard pid > 0, AXIsProcessTrusted(), let window = frontWindowFrame(pid: pid) else { return Self([], truncated: true) }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, axMessagingTimeout)
        guard let root = axCopyAttribute(app, "AXFocusedWindow").0.flatMap(axElement(of:)) else { return Self([], truncated: true) }
        var items: [VisualImage] = []
        var visited = 0
        var truncated = false
        let deadline = DispatchTime.now().uptimeNanoseconds + 850_000_000
        func walk(_ node: AXUIElement, _ clip: CGRect, _ web: Bool, _ depth: Int) {
            if visited >= 2400 || depth > 70 || DispatchTime.now().uptimeNanoseconds > deadline {
                truncated = true
                return
            }
            visited += 1
            let a = axCopyAttributes(node, ["AXRole","AXChildren"])
            let role = cfToString(a["AXRole"])
            if role == "AXImage" {
                if let item = image(node, clip: clip, web: web), !items.contains(where: { $0.bounds == item.bounds }) {
                    items.append(item)
                }
                return
            }
            guard let children = a["AXChildren"] else { return }
            var visible = clip
            if role == "AXScrollArea" || role == "AXWebArea", let r = rect(node) {
                visible = clip.intersection(r)
                if visible.isEmpty { return }
            }
            for child in cfArrayElements(children) {
                if truncated { break }
                if let element = axElement(of: child) { walk(element, visible, web || role == "AXWebArea", depth + 1) }
            }
        }
        walk(root, window, false, 0)
        return Self(items, truncated: truncated)
    }
}

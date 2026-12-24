import AppKit
import ApplicationServices
import Foundation

// ---------------------------------------------------------------------------
// Web accessibility: Electron apps and Chromium browsers build the tree of
// their pages only when asked
//
// Until then a window has its toolbar at most, and every request about the
// page falls through to vision. Electron listens to AXManualAccessibility.
// Chrome refuses that one and needs AXEnhancedUserInterface, which can make
// window managers move its windows less smoothly. Either way the page comes
// two seconds later and goes when the flag does, so the flag stays on: only
// for an app a request is about, and until Skyfall quits.
// ---------------------------------------------------------------------------

public final class WebAccessibility: @unchecked Sendable {
    public static let shared = WebAccessibility()

    /// How long after the flag is set a page may take to appear.
    static let buildLimitMs: Double = 3000

    static let chromiumBrowsers = [
        "com.google.chrome", "org.chromium.chromium", "com.microsoft.edgemac", "com.brave.browser",
        "company.thebrowser.browser", "com.vivaldi.vivaldi", "com.operasoftware.opera",
    ]

    /// One run of an app: a pid alone can come back as another app.
    private struct Launch: Hashable {
        var pid: pid_t
        var date: Date?
    }

    private struct Woken {
        var flag: String
        var deadlineMs: Double
    }

    private let lock = NSLock()
    private var woken: [Launch: Woken] = [:]
    private var others: Set<Launch> = []

    /// The flag that makes an app show its page: by bundle id for a Chromium
    /// browser in any channel ("com.google.Chrome.beta"), or by the Electron
    /// inside. nil for all other apps.
    static func flag(bundleId: String?, bundleURL: URL?) -> String? {
        if let id = bundleId?.lowercased(),
            chromiumBrowsers.contains(where: { id == $0 || id.hasPrefix($0 + ".") }) {
            return "AXEnhancedUserInterface"
        }
        let electron = bundleURL?.appendingPathComponent("Contents/Frameworks/Electron Framework.framework")
        if electron.map({ FileManager.default.fileExists(atPath: $0.path) }) == true { return "AXManualAccessibility" }
        return bundleURL.map { !embeddedBrowsers(in: $0).isEmpty } == true ? "AXEnhancedUserInterface" : nil
    }

    /// The frameworks of a browser that an app carries to show its pages
    /// with: Microsoft Teams has Edge in a helper app, others have CEF.
    static let browserFrameworks = ["Microsoft Edge Framework.framework", "Chromium Embedded Framework.framework"]

    /// Chromium under another name, as the browsers built on it carry it: its
    /// framework is known by the data file every Chromium needs to start.
    static func isChromium(framework: URL) -> Bool {
        let files = FileManager.default
        let versions = (try? files.contentsOfDirectory(
            at: framework.appendingPathComponent("Versions"), includingPropertiesForKeys: nil
        )) ?? []
        return ([framework] + versions).contains {
            files.fileExists(atPath: $0.appendingPathComponent("Resources/icudtl.dat").path)
        }
    }

    /// The bundles inside an app that hold such a browser: the app itself
    /// or the helper apps in Contents/Helpers.
    static func embeddedBrowsers(in app: URL) -> [URL] {
        let files = FileManager.default
        let helpers = (try? files.contentsOfDirectory(
            at: app.appendingPathComponent("Contents/Helpers"), includingPropertiesForKeys: nil
        )) ?? []
        return ([app] + helpers.filter { $0.pathExtension == "app" }).filter { bundle in
            let frameworks = bundle.appendingPathComponent("Contents/Frameworks")
            if browserFrameworks.contains(where: { files.fileExists(atPath: frameworks.appendingPathComponent($0).path) }) {
                return true
            }
            let inside = (try? files.contentsOfDirectory(at: frameworks, includingPropertiesForKeys: nil)) ?? []
            return inside.contains { $0.pathExtension == "framework" && isChromium(framework: $0) }
        }
    }

    /// Ask an app whose window shows no page for it. Returns until when
    /// (uptime ms) the page may still come; nil when there is none to wait for.
    func wake(pid: pid_t) -> Double? {
        guard pid > 0, let app = NSRunningApplication(processIdentifier: pid) else { return nil }
        let launch = Launch(pid: pid, date: app.launchDate)
        lock.lock()
        defer { lock.unlock() }
        if let known = woken[launch] {
            return known.deadlineMs > Self.nowMs() ? known.deadlineMs : nil
        }
        guard !others.contains(launch) else { return nil }
        guard let flag = Self.flag(bundleId: app.bundleIdentifier, bundleURL: app.bundleURL) else {
            others.insert(launch)
            return nil
        }
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, axMessagingTimeout)
        // On already, for VoiceOver: not Skyfall's to turn off.
        guard !Self.isOn(flag, element) else { return nil }
        let result = AXUIElementSetAttributeValue(element, flag as CFString, kCFBooleanTrue)
        // Chrome reports an error and turns it on; Electron never reads as on.
        guard result == .success || Self.isOn(flag, element) else { return nil }
        if woken.isEmpty { atexit { WebAccessibility.shared.restore() } }
        let deadline = Self.nowMs() + Self.buildLimitMs
        woken[launch] = Woken(flag: flag, deadlineMs: deadline)
        // The page of an embedded browser is built by the helper it runs in.
        for helper in Self.helpers(of: app) {
            let element = AXUIElementCreateApplication(helper.processIdentifier)
            AXUIElementSetMessagingTimeout(element, axMessagingTimeout)
            guard !Self.isOn(flag, element) else { continue }
            AXUIElementSetAttributeValue(element, flag as CFString, kCFBooleanTrue)
            woken[Launch(pid: helper.processIdentifier, date: helper.launchDate)] = Woken(flag: flag, deadlineMs: deadline)
        }
        return deadline
    }

    /// The running helper apps of `app` that hold its embedded browser.
    private static func helpers(of app: NSRunningApplication) -> [NSRunningApplication] {
        guard let bundle = app.bundleURL else { return [] }
        let browsers = Set(embeddedBrowsers(in: bundle).filter { $0 != bundle }.map(\.standardizedFileURL.path))
        guard !browsers.isEmpty else { return [] }
        return NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != app.processIdentifier
                && $0.bundleURL.map { browsers.contains($0.standardizedFileURL.path) } == true
        }
    }

    /// Set every app Skyfall woke back to how it was.
    func restore() {
        lock.lock()
        let apps = woken
        woken = [:]
        lock.unlock()
        for (launch, app) in apps
        where NSRunningApplication(processIdentifier: launch.pid)?.launchDate == launch.date {
            let element = AXUIElementCreateApplication(launch.pid)
            AXUIElementSetMessagingTimeout(element, axMessagingTimeout)
            AXUIElementSetAttributeValue(element, app.flag as CFString, kCFBooleanFalse)
        }
    }

    private static func isOn(_ flag: String, _ element: AXUIElement) -> Bool {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, flag as CFString, &value) == .success
            && value as? Bool == true
    }

    static func nowMs() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000 }

    /// Repeat `walk` until the page is there and has stopped growing.
    static func waitForPage<Tree>(
        until deadlineMs: Double, pauseMs: Double = 100,
        walk: () -> Tree, size: (Tree) -> (count: Int, hasPage: Bool)
    ) -> Tree {
        var tree = walk()
        var before = size(tree)
        while nowMs() < deadlineMs {
            Thread.sleep(forTimeInterval: pauseMs / 1000)
            tree = walk()
            let now = size(tree)
            if now.hasPage, now.count == before.count { break }
            before = now
        }
        return tree
    }
}

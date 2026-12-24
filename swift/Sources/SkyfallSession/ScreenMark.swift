import Foundation

public enum PointerMode: String, CaseIterable, Sendable {
    case follow, independent, never
    public static let key = "Skyfall.pointerMode"
    public static var current: Self {
        resolved(UserDefaults.standard.string(forKey: key))
    }

    static func resolved(_ value: String?) -> Self {
        Self(rawValue: value ?? "") ?? .follow
    }
}

public struct ScreenMark: Sendable {
    public enum Shape: String, CaseIterable, Sendable {
        case arrow, line, rectangle, ellipse, highlight, bubble, badge, label, spotlight
    }
    public let shape: Shape
    public let rect: CGRect
    public let end: CGPoint?
    public let text: String

    public init(_ shape: Shape, _ rect: CGRect, text: String = "", end: CGPoint? = nil) {
        self.shape = shape
        self.rect = rect
        self.text = String(text.prefix(140))
        self.end = end
    }
}

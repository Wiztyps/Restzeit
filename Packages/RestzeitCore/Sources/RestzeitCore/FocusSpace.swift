import Foundation

/// Bereich, solange ein iOS-Fokus ihn vorgibt. Geht der Fokus aus, gilt wieder der vorige.
public struct FocusSpace: Equatable, Sendable {
    /// Gewählter Bereich.
    public var space: Workspace
    /// Vom Fokus vorgegeben, `nil` ohne Fokus.
    public var forced: Workspace?
    /// Stand vor dem Fokus.
    public var before: Workspace?

    public init(space: Workspace, forced: Workspace? = nil, before: Workspace? = nil) {
        self.space = space
        self.forced = forced
        self.before = before
    }

    /// - Parameter wanted: Bereich aus dem Fokusfilter, `nil` wenn keiner aktiv ist.
    public func applying(_ wanted: Workspace?) -> FocusSpace {
        // Schon angewandt: Wer seither von Hand umgeschaltet hat, behält seine Wahl.
        guard wanted != forced else { return self }
        guard let wanted else { return FocusSpace(space: before ?? space) }
        return FocusSpace(space: wanted, forced: wanted, before: forced == nil ? space : before)
    }
}

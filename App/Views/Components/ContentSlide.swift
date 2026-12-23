import SwiftUI
import UIKit

/// Takt des Umschalters. Was unter ihm wechselt, benutzt denselben, damit beides wie eine einzige Bewegung aussieht.
enum SlideMotion {
    static let duration = 0.38
    /// Wie eine ruhige Feder ohne Nachschwingen: nach gut der halben Zeit fast da, dann weich ausgerollt.
    static var animation: Animation { .timingCurve(0.3, 0.4, 0.15, 1, duration: duration) }
    static var timing: CAMediaTimingFunction { CAMediaTimingFunction(controlPoints: 0.3, 0.4, 0.15, 1) }
}

/// Wechselt den Inhalt unter einem Umschalter so, als lägen beide Ansichten nebeneinander: Die alte gleitet hinaus, die neue
/// direkt daneben herein.
///
/// `List` kann das nicht selbst. Mit Animation schieben sich die Zeilen durcheinander, ohne wechseln sie hart, und beim
/// Überblenden stehen unterwegs zwei Texte übereinander. Deshalb tauscht die Liste ihren Inhalt in einem Schritt aus. Ein
/// Abbild des alten deckt sie dabei zu und gleitet dann zusammen mit den neuen Zeilen zur Seite.
@MainActor
final class ContentSlide {
    fileprivate weak var anchor: UIView?
    private weak var cover: UIView?

    /// `forward` heißt: Die neue Ansicht liegt rechts von der alten.
    /// Ohne Liste, oder wenn am iPhone „Bewegung reduzieren“ an ist, wechselt der Inhalt ohne Übergang.
    func run(forward: Bool, page: Color, change: () -> Void) {
        let old = UIAccessibility.isReduceMotionEnabled ? nil : coverContent(page: page)
        var plain = Transaction()
        plain.disablesAnimations = true
        withTransaction(plain, change)

        guard let old, let list = old.superview else { return }
        Task {
            // Bis die Liste die neuen Zeilen hat, steht das Abbild still. Mehr als ein oder zwei Bilder dauert das nicht.
            try? await Task.sleep(for: .milliseconds(20))
            move(old, in: list, by: forward ? -list.bounds.width : list.bounds.width)
            try? await Task.sleep(for: .seconds(SlideMotion.duration))
            old.removeFromSuperview()
        }
    }

    /// Legt ein Abbild von allem unter dem Umschalter deckend über die Liste.
    private func coverContent(page: Color) -> UIView? {
        guard let anchor, let list = scrollView(around: anchor) else { return nil }
        let visible = list.bounds
        let top = max(visible.minY, anchor.convert(anchor.bounds, to: list).maxY)
        let area = CGRect(x: visible.minX, y: top, width: visible.width, height: visible.maxY - top)
        guard area.width > 0, area.height > 0,
              let image = list.resizableSnapshotView(from: area, afterScreenUpdates: false, withCapInsets: .zero) else { return nil }

        let new = UIView(frame: area)
        new.backgroundColor = UIColor(page)
        new.isUserInteractionEnabled = false
        new.accessibilityElementsHidden = true
        // Über allen Zeilen, auch über denen, die gleich dazukommen.
        new.layer.zPosition = 1000
        image.frame = CGRect(origin: .zero, size: area.size)
        new.addSubview(image)
        list.addSubview(new)
        // Wer mitten in der Bewegung zurücktippt, sieht sie im neuen Abbild stehen. Das vorige wird nicht mehr gebraucht.
        cover?.removeFromSuperview()
        cover = new
        return new
    }

    /// Eine einzige Bewegung für Alt und Neu. So bleibt dazwischen nie eine Lücke, und nichts liegt übereinander.
    private func move(_ old: UIView, in list: UIView, by distance: CGFloat) {
        guard old === cover else { return }
        list.window?.layoutIfNeeded()

        let slide = CABasicAnimation(keyPath: "position.x")
        slide.fromValue = -distance
        slide.toValue = 0
        slide.isAdditive = true
        slide.duration = SlideMotion.duration
        slide.timingFunction = SlideMotion.timing

        old.frame.origin.x += distance
        old.layer.add(slide, forKey: "wechsel")
        for part in list.subviews where part is UICollectionReusableView {
            // Der Umschalter selbst bleibt stehen.
            if let anchor, anchor.isDescendant(of: part) { continue }
            part.layer.add(slide, forKey: "wechsel")
        }
    }

    private func scrollView(around view: UIView) -> UIScrollView? {
        var next = view.superview
        while let current = next {
            if let found = current as? UIScrollView { return found }
            next = current.superview
        }
        return nil
    }
}

/// Steht unsichtbar hinter dem Umschalter. Was darunter liegt, gleitet, der Umschalter selbst nicht.
struct SlideAnchor: UIViewRepresentable {
    let slide: ContentSlide

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        slide.anchor = view
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        slide.anchor = view
    }
}

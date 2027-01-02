// The album a card of Home shows, from the model Spotify drew it from: the card's own Element view keeps its props in
// `runtime.props`, a Home_CarouselKit.SimpleCard.Props with `uri` and `title` (read on 9.1.90 and 9.2.10). The two are
// the first stored properties on their way, and Mirror loads none after the one asked for. The words under the cover are
// in the app's language ("Album", "Single"), so they do not say what a card is. Main thread only.
import UIKit

@objc(SGRHomeCardAlbum)
final class SGRHomeCardAlbum: NSObject {
    // The stored property `label` of `value`, out of its optional.
    static func child(_ value: Any, _ label: String) -> Any? {
        let found = Mirror(reflecting: value).children.first { $0.label == label }?.value
        guard let found else { return nil }
        let mirror = Mirror(reflecting: found)
        return mirror.displayStyle == .optional ? mirror.children.first?.value : found
    }

    // [link, title] of the album on the card in `element`; nil for a card of anything else.
    @objc(albumIn:) static func album(in element: UIView) -> [String]? {
        guard let link = link(in: element), link.hasPrefix("spotify:album:"),
              let runtime = child(element, "runtime"), let props = child(runtime, "props"),
              let title = child(props, "title").flatMap({ child($0, "text") }) as? String else { return nil }
        return [link, title]
    }

    // [link, name] of whatever the card shows, "" for the one it does not say; nil without a model. The name is the first line
    // on some cards and the second on others. Both in one go: each step on the way to them copies a part of the model.
    @objc(readIn:) static func read(in element: UIView) -> [String]? {
        guard let runtime = child(element, "runtime"), let props = child(runtime, "props") else { return nil }
        let name = child(props, "title").flatMap { child($0, "text") } as? String
        return [(child(props, "uri") as? URL)?.absoluteString ?? "", name ?? ""]
    }

    private static func link(in element: UIView) -> String? { read(in: element)?.first.flatMap { $0.isEmpty ? nil : $0 } }
}

// The view Spotify's cards stand in, with the model HomeCardAlbum.swift reads off it: runtime.props.uri and .title.text.
import UIKit

struct HarnessText { let text: String }
struct HarnessProps { let uri: URL?; let title: HarnessText }
struct HarnessRuntime { let props: HarnessProps }

@objc(SGHarnessSimpleCard) final class SimpleCard: UIView {
    private var runtime: HarnessRuntime?
    @objc func show(_ link: String, title: String) {
        runtime = HarnessRuntime(props: HarnessProps(uri: URL(string: link), title: HarnessText(text: title)))
    }
}

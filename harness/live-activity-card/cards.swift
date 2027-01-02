// Put after LiveActivityWidget.swift in one file by build.sh, as the card's views are private to that file. Shows the
// card's pages under each other, at the lock screen's width, in the language of the launch line (`pt-BR`; `en` sends none,
// as the tweak does). `timer` shows the sleep timer's pages in place of the others.
@main
struct CardsApp: App {
    var body: some Scene {
        WindowGroup { Cards().preferredColorScheme(.dark) }
    }
}

// Outside the view, where `tint` would be SwiftUI's modifier.
private func cardColor(of state: State) -> Color { tint(state) ?? .black }

private struct Cards: View {
    private let arguments = ProcessInfo.processInfo.arguments

    private func state(_ view: SGLyricsAttributes.View, _ tab: Tab = .controls, _ change: (inout State) -> Void = { _ in }) -> State {
        let tracks = [("Salt and Static", "Mira Vale"), ("Northbound Lights", "The Quiet Harbor"), ("Glasshouse", "Juniper & Cole")]
        var state = State(view: view, paused: false, line: "", nextLine: "",
                          tracks: tracks.map { SGLyricsAttributes.Track(title: $0.0, artist: $0.1, uri: "") },
                          tab: tab, title: "Paper Lanterns", artist: "The Quiet Harbor", shuffle: true, repeatMode: 1,
                          timerEnd: nil, timerEndOfTrack: false)
        let code = arguments.dropFirst().first ?? "en"
        state.language = code == "en" ? nil : code
        state.tint = "3A1F2E"
        state.trackStart = Date(timeIntervalSinceNow: -60)
        state.trackEnd = Date(timeIntervalSinceNow: 120)
        change(&state)
        return state
    }

    private var states: [State] {
        if arguments.contains("timer") {
            return [state(.panel, .timer) { $0.timerEndOfChapter = false },
                    state(.panel, .timer) { $0.timerEnd = Date(timeIntervalSinceNow: 1500) },
                    state(.panel, .timer) { $0.timerEndOfTrack = true },
                    state(.panel, .timer) { $0.timerEndOfAlbum = true }]
        }
        return [state(.panel), state(.panel, .timer), state(.lyrics) { $0.noLyrics = true }, state(.queue),
                state(.queue) { $0.tracks = [] }]
    }

    // The Dynamic Island's line, which `Summary` draws.
    private var summaries: [State] {
        arguments.contains("timer") ? states : [state(.panel, .queue), state(.panel, .queue) { $0.tracks = [] }, state(.panel, .timer)]
    }

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(states.enumerated()), id: \.offset) { _, state in
                FamilyView(state: state)
                    .accented(state)
                    .foregroundStyle(.white)
                    .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(cardColor(of: state)))
            }
            ForEach(Array(summaries.enumerated()), id: \.offset) { _, state in
                Summary(state: state).accented(state)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
    }
}

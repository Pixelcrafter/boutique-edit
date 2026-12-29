import SwiftUI

/// Content of the selected page in the right part of the window (scrollable, with a minimum width for the Tones page).
struct SectionDetailView: View {
    let page: JD08Page
    @ObservedObject var part: PartState

    /// Minimum content width; in narrower windows it scrolls horizontally instead of sliding under the sidebar.
    private var minContentWidth: CGFloat { page == .tones ? 960 : 0 }

    var body: some View {
        GeometryReader { geo in
            ScrollView([.vertical, .horizontal]) {
                VStack(alignment: .leading, spacing: EditorLayout.sectionSpacing) {
                    switch page {
                    case .tones:
                        TonesPageView(part: part)
                    case .effects:
                        SideTitledBox("FX B") {
                            FXView(part: part)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    case .controller:
                        ControllerPageView(part: part)
                    }
                }
                .padding(EditorLayout.pagePadding)
                .frame(width: max(geo.size.width, minContentWidth), alignment: .leading)
            }
        }
    }
}

/// "Tones" page: wavegenerator, filter, amplifier and the two LFOs stacked.
struct TonesPageView: View {
    @ObservedObject var part: PartState

    var body: some View {
        SideTitledBox("Wavegenerator (WG)") {
            WavegeneratorView(part: part)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        SideTitledBox("Filter (TVF)") {
            FilterView(part: part)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        SideTitledBox("Amplifier (TVA)") {
            AmpView(part: part)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        HStack(alignment: .top, spacing: EditorLayout.sectionSpacing) {
            SideTitledBox("LFO 1") {
                LFOView(part: part, lfo: .lfo1)
            }
            SideTitledBox("LFO 2") {
                LFOView(part: part, lfo: .lfo2)
            }
        }
    }
}

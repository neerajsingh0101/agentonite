import SwiftUI

struct ContentView: View {
    @StateObject private var store: agentoniteStore
    @State private var tab: Tab = .prompts
    @State private var selectedSessionId: String?

    enum Tab: String, CaseIterable, Identifiable {
        case prompts = "Prompts"
        case sessions = "Sessions"
        var id: String { rawValue }
    }

    init(config: AppConfig) {
        _store = StateObject(wrappedValue: agentoniteStore(config: config))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("View", selection: $tab) {
                    ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 360)

                Spacer()

                Button(action: store.reload) {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Refresh from disk")
            }
            .padding(12)

            Divider()

            switch tab {
            case .prompts:
                PromptListView(store: store) { sessionId in
                    selectedSessionId = sessionId
                    tab = .sessions
                }
            case .sessions:
                SessionListView(store: store, selection: $selectedSessionId)
            }
        }
        .frame(minWidth: 760, minHeight: 480)
    }
}

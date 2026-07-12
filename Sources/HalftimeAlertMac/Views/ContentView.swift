import SwiftUI

struct ContentView: View {
    @ObservedObject var store: MatchMonitorStore
    @State private var isAddingMatch = false
    @State private var isSearchingFixtures = false
    @State private var isShowingSettings = false

    var body: some View {
        NavigationSplitView {
            MatchListView(store: store)
                .navigationSplitViewColumnWidth(min: 280, ideal: 320, max: 380)
        } detail: {
            if let match = store.selectedMatch {
                MatchDetailView(store: store, match: match)
            } else {
                ContentUnavailableView("选择一场比赛", systemImage: "sportscourt")
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button {
                    isAddingMatch = true
                } label: {
                    Label("新增比赛", systemImage: "plus")
                }

                Button {
                    isSearchingFixtures = true
                } label: {
                    Label("搜索真实比赛", systemImage: "magnifyingglass")
                }

                Button {
                    Task {
                        await store.checkAllMatches()
                    }
                } label: {
                    Label("检查", systemImage: "bell.badge")
                }
                .disabled(store.matches.isEmpty)

                Button(role: .destructive) {
                    store.clearAllMatches()
                } label: {
                    Label("清空追踪", systemImage: "trash")
                }
                .disabled(store.matches.isEmpty)

                Button {
                    isShowingSettings = true
                } label: {
                    Label("设置", systemImage: "gearshape")
                }
            }
        }
        .sheet(isPresented: $isAddingMatch) {
            AddMatchView(store: store)
        }
        .sheet(isPresented: $isSearchingFixtures) {
            FixtureSearchView(store: store)
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView()
                .frame(width: 430)
                .padding(20)
        }
    }
}

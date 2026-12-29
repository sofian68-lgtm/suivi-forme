import SwiftUI

@main
struct SuiviFormeApp: App {
    @Environment(\.scenePhase) private var phase
    @StateObject private var page = Page()

    var body: some Scene {
        WindowGroup {
            VuePage(page: page)
                .ignoresSafeArea()
                .background(Color("Fond").ignoresSafeArea())
                .preferredColorScheme(.dark)
        }
        .onChange(of: phase) { p in
            if p == .active { page.auPremierPlan() }
        }
    }
}

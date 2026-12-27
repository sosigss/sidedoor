import SwiftUI

@main
struct SidedoorApp: App {
    @StateObject private var settings = FilterSettings()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .tint(.orange)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var settings: FilterSettings
    @StateObject private var messages = Browser(site: .messages)
    @StateObject private var instagram = Browser(site: .instagram)
    @StateObject private var youtube = Browser(site: .youtube)
    @State private var tab = "messages"

    var body: some View {
        TabView(selection: $tab) {
            BrowserScreen(browser: messages)
                .tabItem { Label("Messages", systemImage: "bubble.left.and.bubble.right") }
                .tag("messages")

            if !settings.options.messagesOnly {
                BrowserScreen(browser: instagram)
                    .tabItem { Label("Instagram", systemImage: "person.2") }
                    .tag("instagram")
            }

            BrowserScreen(browser: youtube)
                .tabItem { Label("YouTube", systemImage: "play.rectangle") }
                .tag("youtube")

            SettingsView()
                .tabItem { Label("Settings", systemImage: "slider.horizontal.3") }
                .tag("settings")
        }
        .onChange(of: settings.options) { _, options in
            for browser in [messages, instagram, youtube] { browser.apply(options) }
        }
    }
}

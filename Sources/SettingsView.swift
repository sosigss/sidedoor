import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: FilterSettings
    @Environment(\.openURL) private var openURL
    @State private var instagramMissing = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Hide Reels and Shorts", isOn: $settings.options.hideShortVideos)
                    Toggle("Hide the Explore grid", isOn: $settings.options.hideExplore)
                    Toggle("Hide sponsored and suggested posts", isOn: $settings.options.hideSponsored)
                } header: {
                    Text("Hide")
                } footer: {
                    Text("Search still works, and a reel someone sends you still opens on its own.")
                }

                Section {
                    Toggle("Instagram messages only", isOn: $settings.options.messagesOnly)
                } footer: {
                    Text("Removes the Instagram tab and sends its home feed to your inbox.")
                }

                Section {
                    Text("1. Keep the Instagram app installed and signed in.")
                    Text("2. In Instagram's notification settings, leave messages on and turn everything else off.")
                    Text("3. When an alert arrives, open Sidedoor to read it. Tapping the alert opens Instagram.")
                    Button("Open Instagram") {
                        openURL(URL(string: "instagram://app")!) { opened in instagramMissing = !opened }
                    }
                } header: {
                    Text("Message alerts")
                } footer: {
                    Text("Sidedoor can't send Instagram alerts itself.")
                }
            }
            .navigationTitle("Sidedoor")
            .alert("Instagram isn't installed", isPresented: $instagramMissing) {
                Button("OK", role: .cancel) {}
            }
        }
    }
}

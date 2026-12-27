import Foundation

/// Property names must match the options read by filter.js.
struct FilterOptions: Codable, Equatable {
    var hideShortVideos = true
    var hideExplore = true
    var hideSponsored = true
    var messagesOnly = false
}

@MainActor
final class FilterSettings: ObservableObject {
    private static let key = "filterOptions"

    @Published var options: FilterOptions {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(options), forKey: Self.key) }
    }

    init() {
        let saved = UserDefaults.standard.data(forKey: Self.key)
        options = saved.flatMap { try? JSONDecoder().decode(FilterOptions.self, from: $0) } ?? FilterOptions()
    }
}

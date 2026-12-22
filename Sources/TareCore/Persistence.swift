import Foundation

public final class TareStore: Sendable {
    public let supportDirectory: URL

    public init(supportDirectory: URL? = nil) {
        if let provided = supportDirectory {
            self.supportDirectory = provided
        } else {
            let home = FileManager.default.homeDirectoryForCurrentUser
            self.supportDirectory = home
                .appendingPathComponent("Library")
                .appendingPathComponent("Application Support")
                .appendingPathComponent("Tare")
        }
    }

    private var settingsURL: URL { supportDirectory.appendingPathComponent("settings.json") }
    private var historyURL: URL { supportDirectory.appendingPathComponent("history.json") }

    private func ensureDirectory() throws {
        try FileManager.default.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
    }

    public func loadSettings() -> TareSettings {
        guard let data = try? Data(contentsOf: settingsURL),
              let decoded = try? JSONDecoder().decode(TareSettings.self, from: data) else {
            return TareSettings()
        }
        return decoded
    }

    public func saveSettings(_ settings: TareSettings) throws {
        try ensureDirectory()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(settings)
        try data.write(to: settingsURL, options: .atomic)
    }

    public func loadHistory() -> [CleanupHistoryEntry] {
        guard let data = try? Data(contentsOf: historyURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([CleanupHistoryEntry].self, from: data)) ?? []
    }

    public func appendHistory(_ entry: CleanupHistoryEntry, maxEntries: Int = 200) throws {
        try ensureDirectory()
        var entries = loadHistory()
        entries.insert(entry, at: 0)
        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(entries)
        try data.write(to: historyURL, options: .atomic)
    }

    public func totalHistoricalBytesFreed() -> Int64 {
        loadHistory().filter { !$0.wasDryRun }.reduce(0) { $0 + $1.freedBytes }
    }
}

import Foundation

enum ScheduleOverridesStoreError: Error, Equatable {
    /// このバージョンのアプリが読めない形式
    case unsupportedSchemaVersion(Int)
    /// ファイルは存在するが内容を解釈できない
    case corruptedContent
    /// ファイルは存在するが開けない（権限・データ保護・I/O 障害など）
    case unreadableFile
}

/// 予定タブの「強制照射日」と「強制休止日」。
///
/// 端末の時間帯に依らないよう、時刻ではなく年月日（`DateKey`）で持つ。
struct ScheduleOverridesData: Codable, Equatable {
    var schemaVersion: Int
    var overrideOn: [DateKey]
    var overrideOff: [DateKey]

    static let empty = ScheduleOverridesData(
        schemaVersion: ScheduleOverridesStore.currentSchemaVersion,
        overrideOn: [], overrideOff: [])
}

/// 強制照射日・強制休止日を JSON ファイルに保存する。
///
/// 読み込みの失敗の扱いは `InstitutionalPresetStore` と同じ。ファイルがない
/// 場合だけ空を返し、読めない場合はエラーを投げる。空を返して呼び出し側に
/// 上書きさせると、利用者の登録が消える。
struct ScheduleOverridesStore {
    static let currentSchemaVersion = 1

    let fileURL: URL

    /// アプリが実際に使う保存先の store を作る。
    static func `default`() throws -> ScheduleOverridesStore {
        let dir = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true)
        return ScheduleOverridesStore(
            fileURL: dir.appendingPathComponent("schedule-overrides.json"))
    }

    func load() throws -> ScheduleOverridesData {
        guard FileManager.default.fileExists(atPath: fileURL.path(percentEncoded: false)) else {
            return .empty
        }
        guard let raw = try? Data(contentsOf: fileURL) else {
            throw ScheduleOverridesStoreError.unreadableFile
        }
        // Read schemaVersion first so a newer format is not mistaken for corruption.
        struct VersionProbe: Decodable { let schemaVersion: Int }
        guard let probe = try? JSONDecoder().decode(VersionProbe.self, from: raw) else {
            throw ScheduleOverridesStoreError.corruptedContent
        }
        guard probe.schemaVersion == Self.currentSchemaVersion else {
            throw ScheduleOverridesStoreError.unsupportedSchemaVersion(probe.schemaVersion)
        }
        guard let decoded = try? JSONDecoder().decode(ScheduleOverridesData.self, from: raw) else {
            throw ScheduleOverridesStoreError.corruptedContent
        }
        return decoded
    }

    func save(_ data: ScheduleOverridesData) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(data).write(to: fileURL, options: .atomic)
    }
}

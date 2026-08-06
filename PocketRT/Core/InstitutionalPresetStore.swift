import Foundation

enum InstitutionalPresetStoreError: Error, Equatable {
    /// このバージョンのアプリが読めない形式
    case unsupportedSchemaVersion(Int)
}

/// 自施設プリセットを JSON ファイルに保存する。
///
/// 保存先の URL を注入できるようにしてある。テストで実際のアプリの
/// 保存先を触らずに検証するため。
struct InstitutionalPresetStore {
    static let currentSchemaVersion = 1

    let fileURL: URL

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// アプリが実際に使う保存先
    static func defaultURL() throws -> URL {
        let dir = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true)
        return dir.appendingPathComponent("institutional-presets.json")
    }

    /// 読み込む。
    ///
    /// ファイルがない場合と、内容が壊れている場合は空を返す。既存の登録を
    /// 失うより、読めなかったことを空として扱うほうが害が小さい。
    /// ただし schemaVersion が未知の場合はエラーを投げる。将来の形式を
    /// 空と誤認して上書き保存すると、その端末の登録が消えるため。
    func load() throws -> InstitutionalPresetData {
        guard let raw = try? Data(contentsOf: fileURL) else { return .empty }

        // schemaVersion だけ先に読む。全体のデコードに失敗しても、
        // 未知の形式であることは判別できるようにする。
        struct VersionProbe: Decodable { let schemaVersion: Int }
        if let probe = try? JSONDecoder().decode(VersionProbe.self, from: raw),
           probe.schemaVersion != Self.currentSchemaVersion {
            throw InstitutionalPresetStoreError.unsupportedSchemaVersion(probe.schemaVersion)
        }

        guard let decoded = try? JSONDecoder().decode(InstitutionalPresetData.self, from: raw) else {
            return .empty
        }
        return decoded
    }

    func save(_ data: InstitutionalPresetData) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(data).write(to: fileURL, options: .atomic)
    }
}

import Foundation

enum InstitutionalPresetStoreError: Error, Equatable {
    /// このバージョンのアプリが読めない形式
    case unsupportedSchemaVersion(Int)
    /// ファイルは存在するが内容を解釈できない（構文エラー・型不一致・
    /// schemaVersion 欠落など）。ここで空を返して呼び出し側に上書きさせると、
    /// 利用者の登録が消える。ファイルがない場合（正常な初回起動）とは
    /// 区別しなければならない。
    case corruptedContent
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
    /// ファイルがない場合だけ空を返す（初回起動として正常）。
    /// ファイルが存在するのに読めない場合（構文エラー・型不一致・
    /// schemaVersion 欠落）は `.corruptedContent` を投げる。ここで空を
    /// 返してしまうと、呼び出し側がそれを「未登録」と誤認して上書き保存し、
    /// 利用者の登録を消しかねない。「読めなかった」ことと「何もなかった」
    /// ことは呼び出し側が区別できなければならない。
    /// schemaVersion が既知だが未対応の場合は `.unsupportedSchemaVersion` を
    /// 投げる。将来の形式を空と誤認して上書き保存すると、その端末の登録が
    /// 消えるため。
    func load() throws -> InstitutionalPresetData {
        guard let raw = try? Data(contentsOf: fileURL) else { return .empty }

        // schemaVersion だけ先に読む。全体のデコードに失敗しても、
        // 未知の形式であることは判別できるようにする。
        // ここで失敗する（JSON として構文解析できない、または
        // schemaVersion キーがない）のは、常に「読めなかった」ことを
        // 意味する。この store が書いたファイルには必ず schemaVersion が
        // 入っているため。
        struct VersionProbe: Decodable { let schemaVersion: Int }
        guard let probe = try? JSONDecoder().decode(VersionProbe.self, from: raw) else {
            throw InstitutionalPresetStoreError.corruptedContent
        }
        guard probe.schemaVersion == Self.currentSchemaVersion else {
            throw InstitutionalPresetStoreError.unsupportedSchemaVersion(probe.schemaVersion)
        }

        guard let decoded = try? JSONDecoder().decode(InstitutionalPresetData.self, from: raw) else {
            throw InstitutionalPresetStoreError.corruptedContent
        }
        return decoded
    }

    func save(_ data: InstitutionalPresetData) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(data).write(to: fileURL, options: .atomic)
    }
}

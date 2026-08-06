import Testing
import Foundation
@testable import PocketRT

@Suite("自施設プリセットの永続化")
struct InstitutionalPresetStoreTests {

    /// テストごとに使い捨ての URL を返す
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-test-\(UUID().uuidString).json")
    }

    private func sample(name: String = "前立腺癌根治") -> InstitutionalPreset {
        InstitutionalPreset(id: UUID().uuidString, name: name, totalDose: 60.0,
                            fractions: 20, alphaBeta: 1.5, note: "IGRT 併用",
                            createdAt: Date(timeIntervalSince1970: 1_700_000_000))
    }

    @Test("保存と読み込みの往復で内容が一致する")
    func roundTrip() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        let store = InstitutionalPresetStore(fileURL: url)
        let data = InstitutionalPresetData(
            schemaVersion: InstitutionalPresetStore.currentSchemaVersion,
            presets: [sample()], hiddenBuiltInKeys: ["srt_acoustic_neuroma"])
        try store.save(data)
        let loaded = try store.load()
        #expect(loaded.presets == data.presets)
        #expect(loaded.hiddenBuiltInKeys == ["srt_acoustic_neuroma"])
    }

    @Test("ファイルがなければ空の内容を返す")
    func loadMissingFile() throws {
        let store = InstitutionalPresetStore(fileURL: tempURL())
        let loaded = try store.load()
        #expect(loaded.presets.isEmpty)
        #expect(loaded.hiddenBuiltInKeys.isEmpty)
    }

    @Test("ファイルがあるが解釈できない場合はエラーを返す（空を返して上書きさせない）")
    func throwsOnCorruptedContent() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("{ これは JSON ではない".utf8).write(to: url)
        #expect(throws: InstitutionalPresetStoreError.corruptedContent) {
            try InstitutionalPresetStore(fileURL: url).load()
        }
    }

    @Test("schemaVersion は正しいが本文が壊れている場合もエラーを返す")
    func throwsOnValidEnvelopeWithBrokenBody() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(#"{"schemaVersion":1,"presets":"not-an-array","hiddenBuiltInKeys":[]}"#.utf8).write(to: url)
        #expect(throws: InstitutionalPresetStoreError.corruptedContent) {
            try InstitutionalPresetStore(fileURL: url).load()
        }
    }

    @Test("schemaVersion キーがない場合もエラーを返す")
    func throwsOnMissingSchemaVersion() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(#"{"presets":[],"hiddenBuiltInKeys":[]}"#.utf8).write(to: url)
        #expect(throws: InstitutionalPresetStoreError.corruptedContent) {
            try InstitutionalPresetStore(fileURL: url).load()
        }
    }

    @Test("未知の schemaVersion は読み込まずエラーを返す")
    func rejectsUnknownSchemaVersion() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(#"{"schemaVersion":99,"presets":[],"hiddenBuiltInKeys":[]}"#.utf8).write(to: url)
        let store = InstitutionalPresetStore(fileURL: url)
        #expect(throws: InstitutionalPresetStoreError.self) { try store.load() }
    }

    @Test("非表示キーが store を作り直しても保持される")
    func hiddenKeysSurviveNewStoreInstance() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url) }
        try InstitutionalPresetStore(fileURL: url).save(
            InstitutionalPresetData(schemaVersion: 1, presets: [],
                                    hiddenBuiltInKeys: ["palliative_bone_single"]))
        // 別インスタンスで読み直す（アプリ再起動に相当）
        let loaded = try InstitutionalPresetStore(fileURL: url).load()
        #expect(loaded.hiddenBuiltInKeys == ["palliative_bone_single"])
    }

    @Test("regimenLabel は内蔵プリセットと同じ書式")
    func regimenLabelFormat() {
        #expect(sample().regimenLabel == "60 Gy / 20 Fr")
        let fractional = InstitutionalPreset(id: "x", name: "n", totalDose: 40.05,
                                            fractions: 15, alphaBeta: nil, note: nil,
                                            createdAt: Date(timeIntervalSince1970: 0))
        #expect(fractional.regimenLabel == "40.05 Gy / 15 Fr")
    }
}

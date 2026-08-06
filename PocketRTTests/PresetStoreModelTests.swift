import Testing
import Foundation
@testable import PocketRT

@Suite("自施設プリセットの保持")
struct PresetStoreModelTests {

    private func tempStore() -> InstitutionalPresetStore {
        InstitutionalPresetStore(fileURL: FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-model-\(UUID().uuidString).json"))
    }

    private func sample(_ name: String) -> InstitutionalPreset {
        InstitutionalPreset(id: UUID().uuidString, name: name, totalDose: 60,
                            fractions: 20, alphaBeta: nil, note: nil,
                            createdAt: Date(timeIntervalSince1970: 0))
    }

    @Test("追加した内容が保存され、読み直せる")
    func addPersists() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.add(sample("自施設 A"))
        // 別インスタンスで読み直す
        let reloaded = PresetStoreModel(store: store)
        #expect(reloaded.presets.map(\.name) == ["自施設 A"])
    }

    @Test("削除した内容が保存される")
    func deletePersists() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        let p = sample("自施設 A")
        model.add(p)
        model.delete(id: p.id)
        #expect(PresetStoreModel(store: store).presets.isEmpty)
    }

    @Test("非表示にした内蔵プリセットが一覧から消え、設定が保存される")
    func hidingBuiltInPersists() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.setHidden(true, key: "srt_acoustic_neuroma")
        #expect(!model.visibleBuiltIns(category: .srt).contains { $0.id == "srt_acoustic_neuroma" })
        let reloaded = PresetStoreModel(store: store)
        #expect(reloaded.hiddenBuiltInKeys.contains("srt_acoustic_neuroma"))
        #expect(!reloaded.visibleBuiltIns(category: .srt).contains { $0.id == "srt_acoustic_neuroma" })
    }

    @Test("非表示を戻すと一覧に復帰する")
    func unhidingRestores() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        model.setHidden(true, key: "srt_acoustic_neuroma")
        model.setHidden(false, key: "srt_acoustic_neuroma")
        #expect(model.visibleBuiltIns(category: .srt).contains { $0.id == "srt_acoustic_neuroma" })
    }

    @Test("読み込みに失敗した場合は保存せず、既存のファイルを壊さない")
    func doesNotOverwriteWhenLoadFailed() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-broken-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        // 外側は正しいが本文が壊れているファイル。部分書き込みや手動編集で起こる。
        let broken = #"{"schemaVersion":1,"presets":"not-an-array","hiddenBuiltInKeys":[]}"#
        try Data(broken.utf8).write(to: url)

        let model = PresetStoreModel(store: InstitutionalPresetStore(fileURL: url))
        #expect(model.loadFailure != nil, "読めなかったことを利用者に伝えられなければならない")

        // この状態で編集しても、元のファイルを上書きしない
        model.add(InstitutionalPreset(id: "x", name: "追加", totalDose: 60, fractions: 20,
                                      alphaBeta: nil, note: nil, createdAt: Date(timeIntervalSince1970: 0)))
        let after = try String(contentsOf: url, encoding: .utf8)
        #expect(after == broken, "読めなかっただけの登録を上書きで消してはいけない")
    }

    @Test("非表示にしていない内蔵プリセットは全件見える")
    func nothingHiddenByDefault() throws {
        let store = tempStore()
        defer { try? FileManager.default.removeItem(at: store.fileURL) }
        let model = PresetStoreModel(store: store)
        let total = PresetCategory.allCases.reduce(0) { $0 + model.visibleBuiltIns(category: $1).count }
        #expect(total == 18)
    }
}

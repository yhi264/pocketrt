import Foundation
import Observation

/// 自施設プリセットと内蔵プリセットの非表示設定を保持する。
///
/// 変更のたびに保存する。件数が少なく（想定は数十件）、
/// 保存の失敗を利用者が気づかないまま作業を続ける方が害が大きいため。
@Observable
final class PresetStoreModel {
    private(set) var presets: [InstitutionalPreset] = []
    private(set) var hiddenBuiltInKeys: Set<String> = []
    /// 保存に失敗したときの理由。nil なら直近の保存は成功している。
    private(set) var lastSaveError: String?

    @ObservationIgnored private let store: InstitutionalPresetStore

    /// 読み込みに失敗したか。失敗している間は保存しない。
    /// 空のまま上書きすると、読めなかっただけの登録が本当に消えるため。
    private(set) var loadFailure: String?

    init(store: InstitutionalPresetStore) {
        self.store = store
        do {
            let data = try store.load()
            presets = data.presets
            hiddenBuiltInKeys = Set(data.hiddenBuiltInKeys)
        } catch InstitutionalPresetStoreError.unsupportedSchemaVersion(let v) {
            loadFailure = String(localized: "保存データが新しい形式です（version \(v)）。アプリを更新してください。誤って上書きしないよう、変更は保存されません。")
        } catch {
            loadFailure = String(localized: "保存データを読めませんでした。誤って上書きしないよう、変更は保存されません。")
        }
    }

    /// 非表示にしていない内蔵プリセット
    func visibleBuiltIns(category: PresetCategory) -> [FractionationPreset] {
        FractionationPresets.byCategory(category).filter { !hiddenBuiltInKeys.contains($0.id) }
    }

    func add(_ preset: InstitutionalPreset) {
        presets.append(preset)
        persist()
    }

    func update(_ preset: InstitutionalPreset) {
        guard let i = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        presets[i] = preset
        persist()
    }

    func delete(id: String) {
        presets.removeAll { $0.id == id }
        persist()
    }

    func setHidden(_ hidden: Bool, key: String) {
        if hidden { hiddenBuiltInKeys.insert(key) } else { hiddenBuiltInKeys.remove(key) }
        persist()
    }

    private func persist() {
        // 読み込みに失敗している間は保存しない。空の状態で上書きすると、
        // 読めなかっただけで残っていた登録が本当に消える。
        guard loadFailure == nil else { return }
        let data = InstitutionalPresetData(
            schemaVersion: InstitutionalPresetStore.currentSchemaVersion,
            presets: presets,
            hiddenBuiltInKeys: hiddenBuiltInKeys.sorted())
        do {
            try store.save(data)
            lastSaveError = nil
        } catch {
            lastSaveError = String(localized: "保存に失敗しました")
        }
    }
}

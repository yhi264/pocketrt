import SwiftUI

/// 自施設プリセットの管理と、内蔵プリセットの表示切り替え。
struct PresetEditorView: View {
    let model: PresetStoreModel
    @Environment(\.dismiss) private var dismiss
    @State private var editing: InstitutionalPreset?
    @State private var showAdd = false
    @State private var pendingDeletion: InstitutionalPreset?

    var body: some View {
        NavigationStack {
            List {
                // 読み込みに失敗している間は保存を止めている。利用者に伝えないと、
                // 登録も編集も無言で効かなくなり、理由が分からない状態になる。
                // 一覧の先頭に置いて、操作を始める前に目に入るようにする。
                if let err = model.loadFailure {
                    Section {
                        Label {
                            Text(err)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                        .font(.caption)
                    }
                }

                Section {
                    ForEach(model.presets) { p in
                        Button {
                            editing = p
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name).foregroundStyle(.primary)
                                    if let note = p.note, !note.isEmpty {
                                        Text(note).font(.caption2).foregroundStyle(.tertiary)
                                    }
                                }
                                Spacer()
                                Text(p.regimenLabel)
                                    .font(.callout.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .disabled(model.loadFailure != nil)
                    }
                    .onDelete { offsets in
                        // 確認を挟む。誤スワイプで消えると、手で入力した内容を
                        // 思い出して入れ直すことになる。取り消す手段はない。
                        guard let i = offsets.first else { return }
                        pendingDeletion = model.presets[i]
                    }
                    Button {
                        showAdd = true
                    } label: {
                        Label("プリセットを追加", systemImage: "plus")
                    }
                    .disabled(model.loadFailure != nil)
                } header: {
                    Text("自施設のプロトコル")
                }

                ForEach(PresetCategory.allCases) { cat in
                    Section {
                        ForEach(FractionationPresets.byCategory(cat)) { p in
                            Toggle(isOn: Binding(
                                get: { !model.hiddenBuiltInKeys.contains(p.id) },
                                set: { model.setHidden(!$0, key: p.id) }
                            )) {
                                HStack {
                                    Text(p.site)
                                    Spacer()
                                    Text(p.regimenLabel)
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .disabled(model.loadFailure != nil)
                        }
                    } header: {
                        Text(cat.displayName)
                    }
                }

                Section {
                    Text("内蔵プリセットは一覧での表示を切り替えられますが、線量分割と出典は変更できません。値を書き換えると、出典を表示したまま中身が別のものになるためです。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let err = model.lastSaveError {
                    Section {
                        Text(err).foregroundStyle(.red).font(.caption)
                    }
                }
            }
            .navigationTitle("プリセットの管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
            .sheet(isPresented: $showAdd) {
                PresetFormView(existing: nil) { draft in
                    model.add(InstitutionalPreset(
                        id: UUID().uuidString, name: draft.name, totalDose: draft.totalDose,
                        fractions: draft.fractions, alphaBeta: draft.alphaBeta,
                        note: draft.note, createdAt: Date()))
                }
            }
            .sheet(item: $editing) { p in
                PresetFormView(existing: p) { draft in
                    model.update(InstitutionalPreset(
                        id: p.id, name: draft.name, totalDose: draft.totalDose,
                        fractions: draft.fractions, alphaBeta: draft.alphaBeta,
                        note: draft.note, createdAt: p.createdAt))
                }
            }
            .confirmationDialog(
                "このプリセットを削除しますか",
                isPresented: Binding(
                    get: { pendingDeletion != nil },
                    set: { if !$0 { pendingDeletion = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingDeletion
            ) { p in
                Button("削除", role: .destructive) {
                    model.delete(id: p.id)
                    pendingDeletion = nil
                }
                Button("キャンセル", role: .cancel) { pendingDeletion = nil }
            } message: { p in
                Text("\(p.name)（\(p.regimenLabel)）を削除します。取り消せません。")
            }
        }
    }
}

import SwiftUI

/// 自施設プリセットの編集画面。
///
/// 中身は Task 6 で実装する。本タスクでは `PresetSheet` からの導線と
/// ビルドを通すための空実装を置く。
struct PresetEditorView: View {
    let model: PresetStoreModel

    var body: some View {
        NavigationStack {
            Text("編集")
        }
    }
}

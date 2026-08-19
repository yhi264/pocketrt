import SwiftUI

/// 数値入力 + 単位ラベル + バリデーション赤字
struct NumberField: View {
    let label: LocalizedStringKey
    let unit: LocalizedStringKey
    @Binding var value: String
    let error: String?

    /// ラベル欄の下限幅。**文字サイズに追随させる。**
    ///
    /// 固定値にすると、既定の文字サイズでは揃うが、大きくするとラベルが
    /// 下限を超えて伸びて揃いが崩れる（実測）。`@ScaledMetric` は文字と
    /// 同じ倍率でこの値も伸ばすので、どの文字サイズでも「ラベルより広い
    /// 下限」という関係が保たれる。
    ///
    /// 92 は、既定の文字サイズで最も長いラベル（「PTV 体積」「PTV∩PIV」
    /// 「処方線量」）が収まる幅。ラベルを増やすときはここを確かめる。
    @ScaledMetric(relativeTo: .body) private var labelMinWidth: CGFloat = 92

    init(label: LocalizedStringKey, unit: LocalizedStringKey, value: Binding<String>, error: String? = nil) {
        self.label = label
        self.unit = unit
        self._value = value
        self.error = error
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    // **`width` ではなく `minWidth`。** これが要点である。
                    //
                    // 元は `.frame(width: 80)` の固定幅だった。ラベルの開始位置も
                    // 入力欄の開始位置も揃って読みやすい代わりに、文字サイズを
                    // 大きくするとラベルが枠に収まらず切れた（2026-08-04 の
                    // デザイン監査で指摘、`7e67240` で固定幅を撤去）。
                    //
                    // ところが撤去すると、入力欄の左端がラベルの長さ分だけ
                    // ばらつく。「PTV 体積」と「PIV」と「D2%」が縦に並ぶ品質タブでは
                    // 11 個の欄がすべて別の位置から始まり、目が拾う手がかりを失う。
                    //
                    // 下限だけを決めれば両方立つ。ラベルがこの幅に収まる限り
                    // 入力欄の左端が揃い、収まらなくてもラベルが伸びるだけで
                    // 切れない。下限そのものを文字サイズに追随させているので
                    // （`labelMinWidth`）、大きい文字でも揃いが保たれる。
                    .frame(minWidth: labelMinWidth, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                TextField("", text: $value)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .accessibilityLabel(Text(label))
                    .accessibilityHint(error ?? "")
                Text(unit)
                    .foregroundStyle(.secondary)
            }
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}

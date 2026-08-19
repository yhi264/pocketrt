import SwiftUI

/// 数値入力 + 単位ラベル + バリデーション赤字
///
/// 行の構成は文字サイズで切り替える。
///
/// - **通常の文字サイズ**: ラベル・入力欄・単位を横に並べる。ラベル欄に下限幅、
///   入力欄に固定幅を与えて、欄の左端と右端を全行で揃える
/// - **アクセシビリティ用の文字サイズ**: ラベルを上、入力欄を下に積む。
///   横に並べたままだと行が画面幅を超え、ラベルが切れる（実測）
///
/// この切り替えを省くと、どちらかが必ず壊れる。2026-08-04 のデザイン監査は
/// 固定幅ラベルが拡大時に切れることを指摘し（`7e67240` で撤去）、その撤去に
/// よって今度は欄の左端がばらついた。幅を決めるか決めないかの二択で考えている
/// 限り、片方を直すともう片方が壊れる。
struct NumberField: View {
    let label: LocalizedStringKey
    let unit: LocalizedStringKey
    @Binding var value: String
    let error: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// ラベル欄の下限幅。**文字サイズに追随させる。**
    ///
    /// 固定値にすると、既定の文字サイズでは揃うが、少し大きくしただけで
    /// ラベルが下限を超えて伸び、揃いが崩れる（実測）。`@ScaledMetric` は
    /// 文字と同じ倍率でこの値も伸ばすので、「ラベルより広い下限」という
    /// 関係が保たれる。
    ///
    /// 92 は、既定の文字サイズで最も長いラベル（「PTV 体積」「PTV∩PIV」
    /// 「処方線量」）が収まる幅。**ラベルを増やすときはここを確かめる。**
    @ScaledMetric(relativeTo: .body) private var labelMinWidth: CGFloat = 92

    /// 入力欄の幅。**可変にしない。**
    ///
    /// 幅を決めずに置くと、入力欄が行の余白をすべて吸って画面幅いっぱいに
    /// 広がる。ここに入るのは 2〜4 桁の数値（線量 0.1〜200、体積 1.8〜163.0）で、
    /// その桁数に対して広すぎる欄は、入力できる量を過大に見せる。
    ///
    /// 幅を決めると右端も揃う。可変幅では、単位（cc / Gy / Fr）の文字幅の
    /// 違いがそのまま入力欄の右端のずれになっていた。
    ///
    /// 88 は「163.0」「1.200」が余裕をもって収まる幅。
    @ScaledMetric(relativeTo: .body) private var fieldWidth: CGFloat = 88

    /// 単位欄の下限幅。単位は 2 文字（cc / Gy / Fr）だが、下限を与えておくと、
    /// 将来 3 文字の単位を足したときに行の構成が崩れない。
    @ScaledMetric(relativeTo: .body) private var unitMinWidth: CGFloat = 26

    init(label: LocalizedStringKey, unit: LocalizedStringKey, value: Binding<String>, error: String? = nil) {
        self.label = label
        self.unit = unit
        self._value = value
        self.error = error
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if dynamicTypeSize.isAccessibilitySize {
                stackedLayout
            } else {
                inlineLayout
            }
            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    /// 通常の文字サイズ。横一列に並べ、左端と右端を揃える。
    private var inlineLayout: some View {
        HStack(spacing: 8) {
            Text(label)
                .frame(minWidth: labelMinWidth, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
            field
                .frame(width: fieldWidth)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(minWidth: unitMinWidth, alignment: .leading)
            // 行の残りを埋める。入力欄の幅を決めた以上、余白の行き先をここで
            // 明示しないと、入力欄が引き伸ばされて元に戻る。
            Spacer(minLength: 0)
        }
    }

    /// アクセシビリティ用の文字サイズ。ラベルを上に置き、入力欄を広く取る。
    ///
    /// ここでは入力欄の幅を決めない。1 行を丸ごと使えるので、桁数に対して
    /// 広すぎるという問題が起きず、逆に幅を固定すると拡大した文字が収まらない。
    private var stackedLayout: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                field
                Text(unit)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var field: some View {
        TextField("", text: $value)
            .keyboardType(.decimalPad)
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .accessibilityLabel(Text(label))
            .accessibilityHint(error ?? "")
    }
}

import Foundation

/// 線量の表示用整形。
///
/// 「60 Gy / 20 Fr」のように、整数に見える値は整数表記、それ以外は
/// 小数第 2 位までの表記にする。内蔵プリセットの `regimenLabel`、
/// 自施設プリセットの `regimenLabel`、各 ViewModel の `apply()` の
/// 計 5 箇所が同じ書式を独立に実装していたことが、範囲外の値
/// （例: `1e100`）での `Int()` 変換クラッシュを見落とす一因になった。
/// ここに寄せることで、書式を直す箇所を 1 つにする。
enum DoseFormat {
    /// `totalDose` を表示用文字列にする。
    ///
    /// `Int(exactly:)` を使い、変換できない場合（範囲外の巨大な値など）は
    /// 小数表記にフォールバックする。素の `Int(totalDose)` は変換できない
    /// 値で実行時にトラップするため使わない。
    static func doseString(_ totalDose: Double) -> String {
        if totalDose == totalDose.rounded(), let i = Int(exactly: totalDose) {
            return "\(i)"
        }
        return String(format: "%.2f", totalDose)
    }

    /// 表示用: "60 Gy / 20 Fr"
    static func regimenLabel(totalDose: Double, fractions: Int) -> String {
        "\(doseString(totalDose)) Gy / \(fractions) Fr"
    }
}

import Foundation

enum AlphaBetaPresets {
    static let all: [AlphaBetaPreset] = [
        AlphaBetaPreset(label: "腫瘍（一般）",         value: 10,  note: "デフォルト"),
        AlphaBetaPreset(label: "前立腺癌",             value: 2.7, note: "低 α/β 腫瘍"),
        AlphaBetaPreset(label: "乳癌",                value: 4,   note: "寡分割計算"),
        AlphaBetaPreset(label: "晩期反応組織（一般）", value: 3,   note: "OAR 既定"),
        AlphaBetaPreset(label: "脊髄",                value: 2),
        AlphaBetaPreset(label: "脳幹",                value: 2),
        AlphaBetaPreset(label: "皮膚（急性）",        value: 10),
        AlphaBetaPreset(label: "皮膚（晩期）",        value: 3)
    ]
}

enum FractionationPresets {
    /// 前立腺癌の 2 件に共通の α/β の出典。以前の 1.5 は 95% CL の外だった
    /// （data-sources.md「前立腺癌の α/β」）。
    private static let prostateAlphaBetaSource: LocalizedStringResource =
        "前立腺癌 2.7 Gy（95% CL 1.6〜3.8）。Vogelius 2018、Basic Clinical Radiobiology 第 5 版（2018）Table 10.1 による"

    /// 早期肺癌 SBRT の 2 件に共通。教科書の推定に合わせず、慣用の 10 を残した
    /// （data-sources.md「早期肺癌の α/β」）。
    private static let lungAlphaBetaSource: LocalizedStringResource =
        "慣用値の 10 Gy。教科書の推定は 8.2 Gy（95% CL 7.0〜9.4）。Stuschke 2010、Basic Clinical Radiobiology 第 5 版（2018）Table 10.1 による"

    /// 部位別の推定値が教科書に無い腫瘍に共通。
    private static let genericTumourAlphaBetaSource: LocalizedStringResource =
        "腫瘍の一般的な値 10 Gy。Basic Clinical Radiobiology 第 5 版（2018）に部位別の推定値はない"

    private static let acousticAlphaBetaSource: LocalizedStringResource =
        "慣用値 2 Gy。Basic Clinical Radiobiology 第 5 版（2018）に推定値はない"

    static let all: [FractionationPreset] = [
        // 通常分割
        FractionationPreset(id: "conventional_head_neck", category: .conventional, site: "頭頸部根治",   totalDose: 70.0, fractions: 35, recommendedAlphaBeta: 10,  citations: [Citations.jastroHeadNeck]),
        FractionationPreset(id: "conventional_prostate", category: .conventional, site: "前立腺癌根治", totalDose: 78.0, fractions: 39, recommendedAlphaBeta: 2.7, citations: [Citations.jastroProstate],
                            alphaBetaSource: prostateAlphaBetaSource),
        // JCOG0909 は 50.4 Gy/28 回の試験なので出典にしない（data-sources.md §B3「訂正した誤り」5）。
        FractionationPreset(id: "conventional_esophagus", category: .conventional, site: "食道癌根治",   totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 4.9, citations: [Citations.jcog0303],
                            alphaBetaSource: "食道癌 4.9 Gy（95% CL 1.5〜17）。Geh 2006、Basic Clinical Radiobiology 第 5 版（2018）Table 10.1 による",
                            note: "JCOG0303 の対象は切除不能の局所進行例（T4 など）。化学療法を同時併用"),
        FractionationPreset(id: "conventional_breast", category: .conventional, site: "乳癌温存術後", totalDose: 50.0, fractions: 25, recommendedAlphaBeta: 4,   citations: [Citations.jastroBreast]),
        FractionationPreset(id: "conventional_glioblastoma", category: .conventional, site: "Glioblastoma", totalDose: 60.0, fractions: 30, recommendedAlphaBeta: 10, citations: [Citations.stupp],
                            alphaBetaSource: genericTumourAlphaBetaSource),

        // 中等度寡分割
        FractionationPreset(id: "hypo_prostate_moderate", category: .hypofractionation, site: "前立腺癌中等度寡分割",   totalDose: 60.0,  fractions: 20, recommendedAlphaBeta: 2.7, citations: [Citations.chhip],
                            alphaBetaSource: prostateAlphaBetaSource),
        FractionationPreset(id: "hypo_breast_start_b", category: .hypofractionation, site: "乳癌寡分割 (START-B)",  totalDose: 40.05, fractions: 15, recommendedAlphaBeta: 4,   citations: [Citations.startB]),
        FractionationPreset(id: "hypo_breast_whelan", category: .hypofractionation, site: "乳癌寡分割 (Whelan)",   totalDose: 42.56, fractions: 16, recommendedAlphaBeta: 4,   citations: [Citations.whelan]),
        FractionationPreset(id: "hypo_breast_fast_forward", category: .hypofractionation, site: "乳癌超寡分割 (FAST-F)", totalDose: 26.0,  fractions: 5,  recommendedAlphaBeta: 4,   citations: [Citations.fastForward]),

        // SRT（頭蓋内）
        // 20 Gy と 24 Gy は出典が別である。RTOG 90-05 の線量段階に 20 Gy は無い
        // （Citations.jlgk0901 のコメント / data-sources.md §B3「訂正した誤り」4）。
        // どちらも腫瘍の大きさで条件が付くため、note に条件を明示する。
        FractionationPreset(id: "srt_brain_mets_srs_standard", category: .srt, site: "脳転移 SRS（4〜10 mL）",   totalDose: 20.0, fractions: 1, recommendedAlphaBeta: 10, citations: [Citations.jlgk0901],
                            alphaBetaSource: genericTumourAlphaBetaSource,
                            note: "JLGK0901 は腫瘍体積 4〜10 mL に辺縁線量 20 Gy を処方した（4 mL 未満は 22 Gy）"),
        FractionationPreset(id: "srt_brain_mets_srs_high", category: .srt, site: "脳転移 SRS（径 20 mm 以下・既照射の再発）", totalDose: 24.0, fractions: 1, recommendedAlphaBeta: 10, citations: [Citations.rtog9005],
                            alphaBetaSource: genericTumourAlphaBetaSource,
                            note: "RTOG 90-05 が最大径 20 mm 以下に定めた最大耐容線量。対象は再発・既照射例"),
        FractionationPreset(id: "srt_acoustic_neuroma", category: .srt, site: "聴神経腫瘍",             totalDose: 12.0, fractions: 1, recommendedAlphaBeta: 2,  citations: [Citations.jastroAcoustic],
                            alphaBetaSource: acousticAlphaBetaSource,
                            note: "SRS の辺縁線量。腫瘍径 3 cm 未満が対象"),

        // SBRT（体幹部）
        FractionationPreset(id: "sbrt_lung_peripheral", category: .sbrt, site: "早期肺癌 末梢", totalDose: 48.0,  fractions: 4, recommendedAlphaBeta: 10,  citations: [Citations.jcog0403],
                            alphaBetaSource: lungAlphaBetaSource,
                            note: "アイソセンタ処方。JCOG0403 の対象は T1N0M0。末梢であることは適格条件に無く、リスク臓器の線量制約を満たすことが条件"),
        FractionationPreset(id: "sbrt_lung_central", category: .sbrt, site: "早期肺癌 中心", totalDose: 60.0,  fractions: 8, recommendedAlphaBeta: 10,  citations: [Citations.jrosg10_1],
                            alphaBetaSource: lungAlphaBetaSource,
                            note: "アイソセンタ処方。JROSG10-1 の推奨線量。対象は中枢型 IA 期で、手術不能または手術拒否の例"),

        // 緩和
        FractionationPreset(id: "palliative_bone_single", category: .palliative, site: "骨転移", totalDose:  8.0, fractions:  1, recommendedAlphaBeta: 10, citations: [Citations.bonePainTrial],
                            alphaBetaSource: genericTumourAlphaBetaSource),
        FractionationPreset(id: "palliative_bone_5fx", category: .palliative, site: "骨転移", totalDose: 20.0, fractions:  5, recommendedAlphaBeta: 10, citations: [Citations.boneMetsMeta],
                            alphaBetaSource: genericTumourAlphaBetaSource,
                            note: "合併症のない有痛性骨転移が対象。単回照射と比べた試験の多分割群の線量"),
        FractionationPreset(id: "palliative_bone_10fx", category: .palliative, site: "骨転移",   totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, citations: [Citations.boneMetsMeta],
                            alphaBetaSource: genericTumourAlphaBetaSource,
                            note: "合併症のない有痛性骨転移が対象。単回照射と比べた試験の多分割群の線量"),
        FractionationPreset(id: "palliative_whole_brain", category: .palliative, site: "全脳照射",       totalDose: 30.0, fractions: 10, recommendedAlphaBeta: 10, citations: [Citations.jastroWholeBrain],
                            alphaBetaSource: genericTumourAlphaBetaSource)
    ]

    static func byCategory(_ cat: PresetCategory) -> [FractionationPreset] {
        all.filter { $0.category == cat }
    }
}

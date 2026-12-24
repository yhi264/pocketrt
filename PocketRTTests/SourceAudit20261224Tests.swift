import Testing
import Foundation
@testable import PocketRT

/// 2026-12-24 の原典との突き合わせで直した点の退行防止。
@Suite("原典との突き合わせ（2026-12-24）")
struct SourceAudit20261224Tests {

    @Test("TROG の文書に題がある")
    func trogTitle() {
        #expect(Citations.trog2026SRSWorkingGroup.title.hasPrefix("Clinical Trial Credentialing"))
    }

    @Test("判定表の頁をプロトコルごとに示し、論文の付録にもあることを述べている")
    func provenanceNote() {
        let note = String(localized: ConformityCriteria.provenanceNote)
        #expect(!note.contains("いずれも p.16"))
        #expect(note.contains("p.16"))
        #expect(note.contains("p.17"))
        #expect(note.contains("Table A1"))
        #expect(note.contains("Table S1"))
        #expect(!note.contains("含みません"))
    }

    @Test("頭部の出所の説明が、肺の判定表は論文に無いと述べていない")
    func cranialProvenanceNote() {
        let note = String(localized: ConformityCriteria.cranialProvenanceNote)
        #expect(!note.contains("論文には載っていない"))
    }

    /// 原典 Table 1 の全 11 行（PTV cc、R50% None/Minor、D2cm None/Minor）
    @Test("判定表の全 11 行が原典 Table 1 と一致する", arguments: [
        [1.8, 5.9, 7.5, 50.0, 57.0], [3.8, 5.5, 6.5, 50.0, 57.0],
        [7.4, 5.1, 6.0, 50.0, 58.0], [13.2, 4.7, 5.8, 50.0, 58.0],
        [22.0, 4.5, 5.5, 54.0, 63.0], [34.0, 4.3, 5.3, 58.0, 68.0],
        [50.0, 4.0, 5.0, 62.0, 77.0], [70.0, 3.5, 4.8, 66.0, 86.0],
        [95.0, 3.3, 4.4, 70.0, 89.0], [126.0, 3.1, 4.0, 73.0, 91.0],
        [163.0, 2.9, 3.7, 77.0, 94.0]
    ])
    func tableRow(_ r: [Double]) {
        #expect(ConformityCriteria.table.count == 11)
        #expect(ConformityCriteria.limits(ptvVolume: r[0]) == ConformityLimits(
            r50None: r[1], r50Minor: r[2], d2cmNone: r[3], d2cmMinor: r[4]))
    }
}

@Suite("食道癌根治の α/β（2026-12-24 に 10 から 4.9 へ）")
struct EsophagusAlphaBetaTests {
    private var preset: FractionationPreset {
        FractionationPresets.all.first { $0.id == "conventional_esophagus" }!
    }

    @Test("4.9 で、α/β の出典を線量分割の出典とは別に持つ")
    func valueAndSource() {
        #expect(preset.recommendedAlphaBeta == 4.9)
        let source = preset.alphaBetaSource.map { String(localized: $0) } ?? ""
        #expect(source.contains("4.9"))
        #expect(source.contains("Table 10.1"))
        #expect(preset.citations.map(\.id) == ["jcog0303"])
    }

    @Test("計算タブ: BED 84.5、EQD2 60.0")
    func simpleCalc() {
        let vm = SimpleCalcViewModel()
        vm.apply(.builtIn(preset))
        #expect(abs((vm.bed ?? 0) - 84.49) < 0.01)
        #expect(abs((vm.eqd2 ?? 0) - 60.0) < 0.0001)
    }

    @Test("α/β の出典は、α/β を書き換えると消え、線量を書き換えても残る")
    func sourceFollowsAlphaBeta() {
        let vm = SimpleCalcViewModel()
        #expect(vm.activeAlphaBetaSource == nil)
        vm.apply(.builtIn(preset))
        #expect(vm.activeAlphaBetaSource != nil)
        vm.totalDoseText = "50.4"
        #expect(vm.activeAlphaBetaSource != nil)
        vm.alphaBetaText = "10"
        #expect(vm.activeAlphaBetaSource == nil)
    }
}

@Suite("前立腺癌の α/β（2026-12-24 に 1.5 から 2.7 へ）")
struct ProstateAlphaBetaTests {
    private var presets: [FractionationPreset] {
        FractionationPresets.all.filter { $0.id.contains("prostate") }
    }

    @Test("プリセット 2 件が 2.7 で、出典を持つ")
    func presetsUse27() {
        #expect(presets.count == 2)
        for p in presets {
            #expect(p.recommendedAlphaBeta == 2.7)
            let source = p.alphaBetaSource.map { String(localized: $0) } ?? ""
            #expect(source.contains("2.7") && source.contains("Vogelius"))
        }
    }

    @Test("α/β の一覧と解説画面も同じ値")
    func listAndReferenceAgree() {
        let item = AlphaBetaPresets.all.first { String(localized: $0.label) == "前立腺癌" }
        #expect(item?.value == 2.7)
        let body = ReferenceContent.sections.first { $0.id == "alphabeta" }.map { String(localized: $0.body) } ?? ""
        #expect(body.contains("前立腺癌 2.7 Gy"))
        #expect(!body.contains("前立腺癌 1.5 Gy"))
    }

    @Test("60 Gy/20 回: BED 126.7、EQD2 72.8")
    func hypofractionated() {
        let vm = SimpleCalcViewModel()
        vm.apply(.builtIn(presets.first { $0.fractions == 20 }!))
        #expect(abs((vm.bed ?? 0) - 126.67) < 0.01)
        #expect(abs((vm.eqd2 ?? 0) - 72.77) < 0.01)
    }
}

@Suite("早期肺癌の α/β（慣用の 10 を残す。2026-12-24）")
struct LungAlphaBetaTests {
    @Test("10 のままで、慣用値であることと教科書の推定を示す",
          arguments: ["sbrt_lung_peripheral", "sbrt_lung_central"])
    func keepsConventionalValueWithNote(_ id: String) {
        let p = FractionationPresets.all.first { $0.id == id }
        #expect(p?.recommendedAlphaBeta == 10)
        let source = p?.alphaBetaSource.map { String(localized: $0) } ?? ""
        #expect(source.contains("慣用値"))
        #expect(source.contains("8.2"))
    }
}

@Suite("対象と条件の表示（2026-12-24）")
struct ConditionNoteTests {
    @Test("プリセットの注記が原典の対象を述べている", arguments: [
        ("srt_acoustic_neuroma", "3 cm 未満"), ("sbrt_lung_peripheral", "T1N0M0"),
        ("sbrt_lung_central", "手術拒否"), ("palliative_bone_5fx", "合併症のない"),
        ("palliative_bone_10fx", "合併症のない")
    ])
    func presetNotes(_ id: String, _ phrase: String) {
        let note = FractionationPresets.all.first { $0.id == id }?.note.map { String(localized: $0) } ?? ""
        #expect(note.contains(phrase))
    }

    @Test("RTOG 0915 の対象: T2 は 5 cm 以下、手術拒否を含む")
    func rtog0915Population() {
        let s = String(localized: BuiltInProtocol.rtog0915.summary)
        #expect(s.contains("5 cm 以下") && s.contains("拒否") && s.contains("2 cm を超えて"))
    }

    @Test("頭部の判定基準の対象は 1 回照射")
    func cranialPopulation() {
        let s = String(localized: BuiltInProtocol.cranialSRS.summary)
        #expect(s.contains("50 mm") && s.contains("1 回照射") && !s.contains("SRT"))
    }

    @Test("V20 を処方線量比と呼ばず、判定しないと述べている")
    func v20Description() {
        let s = String(localized: ConformityCriteria.scopeNote)
        #expect(s.contains("20 Gy 以上を受ける肺") && s.contains("判定しません"))
    }

    @Test("ごく小さい腫瘍の除外を述べている")
    func smallTumor() {
        let s = String(localized: ConformityCriteria.smallTumorNote)
        #expect(s.contains("2.5 cm") && s.contains("1.5 cm") && s.contains("R100%"))
    }
}

@Suite("残りの文言と HI（2026-12-24）")
struct RemainingAuditTests {
    private func preset(_ id: String) -> FractionationPreset? {
        FractionationPresets.all.first { $0.id == id }
    }

    @Test("部位別の推定値がない α/β は、一般的な値か慣用値と示す", arguments: [
        ("conventional_glioblastoma", "一般的な値"), ("srt_brain_mets_srs_standard", "一般的な値"),
        ("srt_brain_mets_srs_high", "一般的な値"), ("palliative_bone_single", "一般的な値"),
        ("palliative_bone_5fx", "一般的な値"), ("palliative_bone_10fx", "一般的な値"),
        ("palliative_whole_brain", "一般的な値"), ("srt_acoustic_neuroma", "慣用値 2 Gy")
    ])
    func genericAlphaBeta(_ id: String, _ phrase: String) {
        #expect(preset(id)?.alphaBetaSource.map { String(localized: $0) }?.contains(phrase) == true)
    }

    @Test("脳転移 SRS の名前は大きさの層で、「標準」「高線量」と呼ばない")
    func brainMetsNames() {
        let a = preset("srt_brain_mets_srs_standard").map { String(localized: $0.site) } ?? ""
        let b = preset("srt_brain_mets_srs_high").map { String(localized: $0.site) } ?? ""
        #expect(a.contains("4〜10 mL") && !a.contains("標準"))
        #expect(b.contains("20 mm 以下") && b.contains("既照射") && !b.contains("高線量"))
    }

    @Test("前立腺 78 Gy の引用は 1 回 2 Gy を含み、「確認できない」と書かない")
    func prostateQuote() {
        let n = Citations.jastroProstate.guidelineNote.map { String(localized: $0) } ?? ""
        #expect(n.contains("1 回線量 2 Gy") && !n.contains("確認できない"))
    }

    @Test("誤植の説明は、余分な点と逆向きの不等号を書き分ける")
    func correctionNote() {
        let n = String(localized: ConformityCriteria.correctionNote)
        #expect(n.contains("余分な点") && n.contains("126.0 / 163.0"))
    }

    @Test("頭部の注は PITV 2.0 も決まらない境界に含め、原典の段階名を示す")
    func cranialNotes() {
        #expect(String(localized: ConformityCriteria.cranialBoundarySafetyNote).contains("2.0"))
        #expect(String(localized: ConformityCriteria.cranialLevelNamesNote).contains("major acceptable deviation"))
    }

    @Test("D2% < D98% のとき HI (ICRU-83) を出さず、入力待ちとも区別する")
    func contradictoryHI() {
        let vm = PlanQualityViewModel()
        vm.d2Text = "45"; vm.d98Text = "52"; vm.d50Text = "48"
        #expect(vm.hiICRU83 == nil)
        #expect(vm.isHIICRU83Contradictory)
        #expect(vm.issues.contains(.d98ExceedsD2))
        vm.d2Text = "52"
        #expect(vm.hiICRU83 == 0)
        #expect(!vm.isHIICRU83Contradictory)
    }

    @Test("頭部の基準は分割照射のときだけ注意を出し、判定は止めない")
    func cranialFractionated() {
        let vm = PlanQualityViewModel()
        vm.tvText = "0.5"; vm.pivText = "0.75"; vm.rxText = "20"; vm.dmaxText = "30"
        vm.selectedProtocol = .builtIn(.cranialSRS)
        #expect(!vm.showsCranialFractionatedNote)
        vm.fractionsText = "1"
        #expect(!vm.showsCranialFractionatedNote)
        vm.fractionsText = "5"
        #expect(vm.showsCranialFractionatedNote)
        #expect(vm.mdpdDeviation == .perProtocol)
        vm.selectedProtocol = .builtIn(.rtog0813)
        #expect(!vm.showsCranialFractionatedNote)
    }
}

@Suite("予定タブの日付の表示")
struct ScheduleDateFormatTests {

    // The dev machine runs in JST, so comparing strings alone would pass even
    // without an explicit time zone. Pin the zone itself as well.
    @Test("端末の時間帯によらず日本時間の日付を表示する", arguments: ["Md E", "yMMMd E"])
    func usesJapanTime(_ template: String) {
        let f = DateFormatter.schedule(template: template)
        #expect(f.timeZone.identifier == "Asia/Tokyo")
        let midnight = DateKey(year: 2026, month: 12, day: 25).date()
        #expect(f.string(from: midnight).contains("25"))
    }
}

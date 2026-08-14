import Testing
@testable import PocketRT

/// 品質指標の逸脱判定の帰属。
///
/// 判定は「Per protocol / Minor / Major」という、プリセット表示より強い
/// 臨床的な言明をする。その根拠が利用者に確認できることを固定する。
/// 2026-08-14 の手動確認で、判定表の出典がアプリ内から確認できない
/// ことが判明したため追加した。
@Suite("逸脱判定の帰属")
struct ConformityCitationTests {

    @Test("判定に使う両プロトコルが出典として登録されている")
    func bothProtocolsAreCited() {
        let ids = Set(Citations.conformity.map(\.id))
        #expect(ids == ["rtog0813", "rtog0915"])
    }

    @Test("両プロトコルの出典が一次文献として同定されている")
    func conformityCitationsArePrimary() {
        for c in Citations.conformity {
            #expect(c.kind == .primary, "\(c.id) が一次文献として同定されていない")
            #expect(c.pmid != nil, "\(c.id) に PMID がない")
            #expect(c.url != nil, "\(c.id) に参照先がない")
        }
    }

    @Test("判定するプロトコルは必ず出典と説明を持つ")
    func judgingProtocolsCarryAttribution() {
        for p in ProtocolSelection.allCases where p != .none {
            #expect(!p.citations.isEmpty, "\(p.rawValue) に出典がない")
            #expect(p.summary != nil, "\(p.rawValue) に説明がない")
        }
    }

    @Test("判定しないときは出典も説明も出さない")
    func noneCarriesNothing() {
        #expect(ProtocolSelection.none.citations.isEmpty)
        #expect(ProtocolSelection.none.summary == nil)
    }

    @Test("プロトコルの選択と出典の対応が入れ替わっていない")
    func protocolMapsToItsOwnCitation() {
        #expect(ProtocolSelection.rtog0915.citations.map(\.id) == ["rtog0915"])
        #expect(ProtocolSelection.rtog0813.citations.map(\.id) == ["rtog0813"])
    }

    @Test("判定用の文献がプリセットの出典一覧に混ざっていない")
    func conformityCitationsAreNotPresetCitations() {
        let presetIDs = Set(Citations.all.map(\.id))
        for c in Citations.conformity {
            #expect(!presetIDs.contains(c.id),
                    "\(c.id) がプリセットの出典に混入している")
        }
    }

    @Test("byID は判定用の文献も引ける")
    func byIDFindsConformityCitations() {
        // all だけを探していると、呼び出し元が増えたときに黙って nil を返す
        #expect(Citations.byID("rtog0813")?.pmid == "30943123")
        #expect(Citations.byID("rtog0915")?.pmid == "26530743")
    }

    @Test("表の由来の説明が、論文そのものではないことを述べている")
    func provenanceDistinguishesTableFromPapers() {
        // 判定表はプロトコル文書にあり、公表論文には載っていない。
        // 「PMID を開けば表を確認できる」と読めてはならない。
        let note = String(localized: ConformityCriteria.provenanceNote)
        #expect(note.contains("プロトコル文書"))
        #expect(note.contains("この表そのものは含みません"))
    }

    @Test("原典の誤植を補正したことが利用者に示されている")
    func correctionIsDisclosed() {
        // 黙って直すと、原典と突き合わせた人が食い違いに戸惑う
        let note = String(localized: ConformityCriteria.correctionNote)
        #expect(note.contains("誤植"))
    }
}

import Testing
import Foundation
@testable import PocketRT

@Suite("Citation データ整合性")
struct CitationDataTests {

    @Test("全プリセットが citation を持つ")
    func allPresetsHaveCitation() {
        for p in FractionationPresets.all {
            #expect(!p.citation.shortLabel.isEmpty, "citation 未設定: \(p.regimenLabel)")
        }
    }

    @Test("citation は pmid / doi / unsourcedNote のいずれかを必ず持つ")
    func citationHasProvenance() {
        for c in Citations.all {
            let hasPrimary = (c.pmid != nil) || (c.doi != nil)
            let hasNote = c.unsourcedNote != nil
            #expect(hasPrimary || hasNote, "根拠なし: \(c.shortLabel)")
        }
    }

    @Test("Citation の id は一意")
    func citationIDsAreUnique() {
        let ids = Citations.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("中心型肺 60Gy/8Fr の出典は JROSG10-1（JCOG0702 ではない）")
    func centralLungCitationIsJROSG() {
        let p = FractionationPresets.all.first {
            $0.category == .sbrt && $0.fractions == 8 && $0.totalDose == 60.0
        }
        #expect(p != nil)
        #expect(p?.citation.id == "jrosg10_1")
        #expect(p?.citation.pmid == "28466183")
    }

    @Test("JCOG0702 はプリセットの出典として使われていない")
    func jcog0702NotUsed() {
        #expect(!FractionationPresets.all.contains { $0.citation.id == "jcog0702" })
    }

    @Test("unsourcedNote を持つ citation は pmid / doi を持たない")
    func unsourcedHasNoPrimary() {
        for c in Citations.all where c.unsourcedNote != nil {
            #expect(c.pmid == nil && c.doi == nil, "慣用扱いなのに一次文献がある: \(c.shortLabel)")
        }
    }
}

import Testing
import Foundation
@testable import PocketRT

@Suite("プリセットの適用")
struct PresetSelectionTests {

    private func institutional(alphaBeta: Double?) -> InstitutionalPreset {
        InstitutionalPreset(id: "i1", name: "自施設 前立腺", totalDose: 60.0,
                            fractions: 20, alphaBeta: alphaBeta, note: nil,
                            createdAt: Date(timeIntervalSince1970: 0))
    }

    @Test("内蔵プリセットを適用すると線量・分割数・α/β が入る")
    func applyBuiltIn() {
        let vm = SimpleCalcViewModel()
        let p = FractionationPresets.all.first { $0.id == "hypo_prostate_moderate" }!
        vm.apply(.builtIn(p))
        #expect(vm.totalDoseText == "60")
        #expect(vm.fractionsText == "20")
        #expect(vm.alphaBetaText == "1.5")
    }

    @Test("α/β を持つ自施設プリセットは α/β も入る")
    func applyInstitutionalWithAlphaBeta() {
        let vm = SimpleCalcViewModel()
        vm.alphaBetaText = "10"
        vm.apply(.institutional(institutional(alphaBeta: 1.5)))
        #expect(vm.totalDoseText == "60")
        #expect(vm.fractionsText == "20")
        #expect(vm.alphaBetaText == "1.5")
    }

    @Test("α/β を持たない自施設プリセットは α/β を変えない")
    func applyInstitutionalWithoutAlphaBeta() {
        let vm = SimpleCalcViewModel()
        vm.alphaBetaText = "10"
        vm.apply(.institutional(institutional(alphaBeta: nil)))
        #expect(vm.totalDoseText == "60")
        #expect(vm.fractionsText == "20")
        #expect(vm.alphaBetaText == "10", "α/β を変えてはいけない")
    }

    @Test("自施設プリセットは出典を持たず、名前を返す")
    func institutionalHasNoCitations() {
        let vm = SimpleCalcViewModel()
        vm.apply(.institutional(institutional(alphaBeta: 1.5)))
        #expect(vm.activeCitations.isEmpty, "自施設プリセットに出典を帰属させてはいけない")
        #expect(vm.activeInstitutionalName == "自施設 前立腺")
    }

    @Test("値を手で変えると自施設プリセットの帰属も消える")
    func institutionalNameClearsOnEdit() {
        let vm = SimpleCalcViewModel()
        vm.apply(.institutional(institutional(alphaBeta: 1.5)))
        vm.totalDoseText = "61"
        #expect(vm.activeInstitutionalName == nil)
    }
}

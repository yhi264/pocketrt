import Testing
import Foundation
@testable import PocketRT

@Suite("強制照射日・強制休止日の保存")
struct ScheduleOverridesStoreTests {

    private let on = DateKey(year: 2026, month: 12, day: 26)
    private let off = DateKey(year: 2026, month: 12, day: 30)

    private func tempStore() -> ScheduleOverridesStore {
        ScheduleOverridesStore(fileURL: FileManager.default.temporaryDirectory
            .appendingPathComponent("pocketrt-test-\(UUID().uuidString).json"))
    }

    private func cleanUp(_ store: ScheduleOverridesStore) {
        try? FileManager.default.removeItem(at: store.fileURL)
    }

    @Test("ファイルがなければ空で始まり、警告を出さない")
    func missingFile() {
        let vm = ScheduleViewModel(store: tempStore())
        #expect(vm.overrideOn.isEmpty)
        #expect(vm.overrideOff.isEmpty)
        #expect(vm.overridesLoadFailure == nil)
    }

    @Test("登録した日付が、作り直した ViewModel に引き継がれる")
    func persistsAcrossLaunches() {
        let store = tempStore()
        defer { cleanUp(store) }
        let first = ScheduleViewModel(store: store)
        first.addOverrideOn(on.date())
        first.addOverrideOff(off.date())

        let second = ScheduleViewModel(store: store)
        #expect(second.overrideOn == [on])
        #expect(second.overrideOff == [off])
        #expect(second.overridesSaveError == nil)
    }

    @Test("削除も保存される")
    func removalPersists() {
        let store = tempStore()
        defer { cleanUp(store) }
        let first = ScheduleViewModel(store: store)
        first.addOverrideOn(on.date())
        first.addOverrideOff(off.date())
        first.removeOverrideOn(on)
        first.removeOverrideOff(off)

        let second = ScheduleViewModel(store: store)
        #expect(second.overrideOn.isEmpty)
        #expect(second.overrideOff.isEmpty)
    }

    @Test("保存した休止日が、次の起動の終了予定日に反映される")
    func savedDaysAffectSchedule() {
        let store = tempStore()
        defer { cleanUp(store) }
        ScheduleViewModel(store: store).addOverrideOff(off.date())

        let vm = ScheduleViewModel(store: store)
        vm.fractionsText = "3"
        vm.startDate = DateKey(year: 2026, month: 12, day: 28).date()
        // 12/28 (Mon), 12/29, [12/30 off], 12/31
        #expect(vm.schedule.map { DateKey(from: $0.endDate) } == DateKey(year: 2026, month: 12, day: 31))
    }

    @Test("壊れたファイルは上書きせず、破棄すると再び保存できる")
    func corruptedFile() throws {
        let store = tempStore()
        defer { cleanUp(store) }
        let broken = Data("{ broken".utf8)
        try broken.write(to: store.fileURL)

        let vm = ScheduleViewModel(store: store)
        #expect(vm.overridesLoadFailure != nil)
        #expect(vm.canDiscardOverrides)
        vm.addOverrideOff(off.date())
        #expect(try Data(contentsOf: store.fileURL) == broken)

        vm.discardCorruptedOverrides()
        #expect(vm.overridesLoadFailure == nil)
        #expect(try store.load().overrideOff == [off])
    }

    @Test("新しい形式のファイルは上書きも破棄もさせない")
    func newerSchema() throws {
        let store = tempStore()
        defer { cleanUp(store) }
        let newer = Data(#"{"schemaVersion": 99}"#.utf8)
        try newer.write(to: store.fileURL)

        let vm = ScheduleViewModel(store: store)
        #expect(vm.overridesLoadFailure != nil)
        #expect(!vm.canDiscardOverrides)
        vm.addOverrideOff(off.date())
        vm.discardCorruptedOverrides()
        #expect(try Data(contentsOf: store.fileURL) == newer)
    }
}

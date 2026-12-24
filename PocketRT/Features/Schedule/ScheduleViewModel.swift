import Foundation

@Observable
final class ScheduleViewModel {
    /// 「今日」を返すクロージャ。テストで固定日を注入するために外から差し替えられる。
    @ObservationIgnored private let clock: () -> Date

    @ObservationIgnored private let store: ScheduleOverridesStore?

    /// 保存した強制照射日・強制休止日を読めなかったときの説明。
    /// 立っている間は保存しない（読めなかっただけの登録を上書きしないため）。
    private(set) var overridesLoadFailure: String?
    /// 直近の保存に失敗したときの説明
    private(set) var overridesSaveError: String?
    /// 破棄を許すのは、内容が壊れていて二度と読めないときだけ。
    /// 新しい形式や、開けなかっただけの場合は、データが無事でありうる。
    private(set) var canDiscardOverrides = false

    /// `store` が `nil` のときは、日付を保存しない。
    init(store: ScheduleOverridesStore? = nil, clock: @escaping () -> Date = { Date() }) {
        self.store = store
        self.clock = clock
        self.startDate = Calendar.jstGregorian.startOfDay(for: clock())
        loadOverrides()
    }

    var totalDoseText: String = "60"
    var fractionsText: String = "30"
    var startDate: Date
    var includeWeekends: Bool = false
    var includeHolidays: Bool = false
    var overrideOn: Set<DateKey> = []
    var overrideOff: Set<DateKey> = []

    let holidays: HolidayProvider = JapaneseHolidaysProvider.shared

    var totalDose: Double? { Double(totalDoseText) }
    var fractions: Int? { Int(fractionsText) }
    var dosePerFraction: Double? {
        guard let D = totalDose, let n = fractions, n > 0 else { return nil }
        return D / Double(n)
    }

    var totalDoseError: String? {
        guard let v = totalDose else { return totalDoseText.isEmpty ? nil : String(localized: "数値を入力") }
        return (0.1...200).contains(v) ? nil : String(localized: "0.1〜200 Gy")
    }
    var fractionsError: String? {
        guard let v = fractions else { return fractionsText.isEmpty ? nil : String(localized: "整数を入力") }
        return (1...99).contains(v) ? nil : String(localized: "1〜99 Fr")
    }

    var isValid: Bool {
        totalDoseError == nil && fractionsError == nil && totalDose != nil && fractions != nil
    }

    private var rules: ScheduleRules {
        ScheduleRules(
            includeWeekends: includeWeekends,
            includeHolidays: includeHolidays,
            overrideOn: overrideOn,
            overrideOff: overrideOff
        )
    }

    var schedule: ScheduleResult? {
        guard let n = fractions, isValid else { return nil }
        return ScheduleCalculator.generate(
            fractions: n, startDate: startDate, rules: rules, holidays: holidays
        )
    }

    /// 生成されたスケジュールが祝日データの収録範囲を超える場合の警告。
    ///
    /// 収録範囲外の日付は「祝日でない」として扱われる（HolidayProvider 参照）ため、
    /// 範囲を超えた予定は実際には祝日に照射日を置いている可能性がある。
    /// 静かに間違えるより、範囲を超えたことを画面上で明示する。
    var holidayDataWarning: String? {
        guard let schedule else { return nil }
        let endYear = Calendar.jstGregorian.component(.year, from: schedule.endDate)
        guard endYear > holidays.coveredYears.upperBound else { return nil }
        return String(localized: "祝日データは\(holidays.coveredYears.upperBound)年までです。それ以降の祝日は反映されません")
    }

    var todayCompletedFractions: Int {
        schedule?.fractionsCompleted(by: clock()) ?? 0
    }
    var todayCompletedDose: Double? {
        guard let d = dosePerFraction else { return nil }
        return Double(todayCompletedFractions) * d
    }
    var progressFraction: Double? {
        guard let n = fractions, n > 0 else { return nil }
        return Double(todayCompletedFractions) / Double(n)
    }

    /// 今日（開始日が先なら開始日）から先の、最長 14 日のスケジュールエントリ
    func upcomingEntries(maxCount: Int = 14) -> [ScheduleEntry] {
        guard maxCount > 0 else { return [] }
        guard let schedule else { return [] }
        let cal = Calendar.jstGregorian
        let today = cal.startOfDay(for: clock())
        var start = today
        // 開始日が今日より先なら、開始日から
        if cal.startOfDay(for: schedule.startDate) > today {
            start = cal.startOfDay(for: schedule.startDate)
        }
        var entries: [ScheduleEntry] = []
        var cursor = start
        let treatmentSet = Set(schedule.treatmentDays.map { DateKey(from: $0, calendar: cal) })

        for _ in 0..<maxCount {
            let key = DateKey(from: cursor, calendar: cal)
            let isTreat = treatmentSet.contains(key)
            let fr = schedule.fractionsCompleted(by: cursor, calendar: cal)
            let reason = restReason(date: cursor)
            entries.append(ScheduleEntry(
                date: cursor,
                isTreatment: isTreat,
                fractionNumber: isTreat ? fr : nil,
                restReason: isTreat ? nil : reason
            ))
            // 期間終了したら break
            if cal.startOfDay(for: cursor) >= cal.startOfDay(for: schedule.endDate) && entries.count >= 7 {
                break
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return entries
    }

    private func restReason(date: Date) -> String {
        let cal = Calendar.jstGregorian
        let key = DateKey(from: date, calendar: cal)
        if overrideOff.contains(key) { return String(localized: "個別休止") }
        if let name = holidays.holidayName(date), !includeHolidays { return String(localized: name) }
        let wd = cal.component(.weekday, from: date)
        if (wd == 1 || wd == 7) && !includeWeekends { return wd == 1 ? String(localized: "日曜") : String(localized: "土曜") }
        return "—"
    }

    @ObservationIgnored private var appliedPreset: PresetSelection?

    /// 現在の入力がプリセットと一致しているか。
    ///
    /// 表示文字列は `%.2f` で丸めて作るため、丸める前の値と完全一致で
    /// 比較すると、小数第 3 位以降を持つプリセットが適用直後から
    /// 自己不一致になる。丸め誤差（最大 0.005）を吸収できる許容差で比較する。
    private var matchesAppliedPreset: Bool {
        guard let p = appliedPreset,
              let d = Double(totalDoseText),
              abs(d - p.totalDose) < 0.01,
              Int(fractionsText) == p.fractions else { return false }
        return true
    }

    /// 現在の入力がプリセットと一致する場合のみ出典を返す。
    ///
    /// プリセット適用後にユーザーが数値を編集した場合、その結果はもはや
    /// プリセットの出典に帰属しない。誤った帰属を表示しないための判定。
    var activeCitations: [Citation] {
        guard matchesAppliedPreset else { return [] }
        return appliedPreset?.citations ?? []
    }

    var activeInstitutionalName: String? {
        guard matchesAppliedPreset else { return nil }
        return appliedPreset?.institutionalName
    }

    func apply(_ selection: PresetSelection) {
        // 自施設プリセットは読み込み経路を持つため、範囲外の巨大な値
        // （例: 1e100）が totalDose に入りうる。DoseFormat は Int() 変換の
        // トラップを避け、その場合でも文字列を返す。
        totalDoseText = DoseFormat.doseString(selection.totalDose)
        fractionsText = "\(selection.fractions)"
        appliedPreset = selection
    }

    func addOverrideOn(_ date: Date) {
        overrideOn.insert(DateKey(from: date))
        persistOverrides()
    }
    func addOverrideOff(_ date: Date) {
        overrideOff.insert(DateKey(from: date))
        persistOverrides()
    }
    func removeOverrideOn(_ key: DateKey) {
        overrideOn.remove(key)
        persistOverrides()
    }
    func removeOverrideOff(_ key: DateKey) {
        overrideOff.remove(key)
        persistOverrides()
    }

    /// 壊れた保存データを、いま画面にある日付で置き換える。
    func discardCorruptedOverrides() {
        guard canDiscardOverrides else { return }
        canDiscardOverrides = false
        overridesLoadFailure = nil
        persistOverrides()
    }

    private func loadOverrides() {
        guard let store else { return }
        do {
            let data = try store.load()
            overrideOn = Set(data.overrideOn)
            overrideOff = Set(data.overrideOff)
        } catch ScheduleOverridesStoreError.unsupportedSchemaVersion(let v) {
            overridesLoadFailure = String(localized: "保存データが新しい形式です（version \(v)）。アプリを更新してください。誤って上書きしないよう、変更は保存されません。")
        } catch ScheduleOverridesStoreError.unreadableFile {
            overridesLoadFailure = String(localized: "保存データを開けませんでした。端末のロックを解除してからアプリを再起動すると読めることがあります。誤って上書きしないよう、変更は保存されません。")
        } catch {
            overridesLoadFailure = String(localized: "保存データを読めませんでした。誤って上書きしないよう、変更は保存されません。")
            canDiscardOverrides = true
        }
    }

    private func persistOverrides() {
        guard overridesLoadFailure == nil, let store else { return }
        do {
            try store.save(ScheduleOverridesData(
                schemaVersion: ScheduleOverridesStore.currentSchemaVersion,
                overrideOn: overrideOn.sorted(), overrideOff: overrideOff.sorted()))
            overridesSaveError = nil
        } catch {
            overridesSaveError = String(localized: "保存に失敗しました")
        }
    }
}

struct ScheduleEntry: Identifiable {
    var id: Date { date }
    let date: Date
    let isTreatment: Bool
    let fractionNumber: Int?
    let restReason: String?
}

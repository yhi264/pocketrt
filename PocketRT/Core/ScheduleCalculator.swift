import Foundation

/// 照射スケジュール生成のルール
struct ScheduleRules: Hashable {
    var includeWeekends: Bool       // 土日も照射するか
    var includeHolidays: Bool        // 祝日も照射するか
    var overrideOn: Set<DateKey>     // 強制照射日（休止条件を上書き）
    var overrideOff: Set<DateKey>    // 強制休止日（照射条件を上書き）

    init(
        includeWeekends: Bool = false,
        includeHolidays: Bool = false,
        overrideOn: Set<DateKey> = [],
        overrideOff: Set<DateKey> = []
    ) {
        self.includeWeekends = includeWeekends
        self.includeHolidays = includeHolidays
        self.overrideOn = overrideOn
        self.overrideOff = overrideOff
    }
}

/// 日付の同値比較を年月日のみで行うためのキー
struct DateKey: Hashable, Codable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(from date: Date, calendar: Calendar = .jstGregorian) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        self.year = c.year ?? 0
        self.month = c.month ?? 0
        self.day = c.day ?? 0
    }

    func date(in calendar: Calendar = .jstGregorian) -> Date {
        var c = DateComponents()
        c.year = year
        c.month = month
        c.day = day
        return calendar.date(from: c) ?? Date()
    }
}

extension Calendar {
    static var jstGregorian: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .current
        c.locale = Locale(identifier: "ja_JP")
        return c
    }
}

extension DateFormatter {
    /// 予定タブの日付の表示に使う。
    ///
    /// 予定の日付は日本時間の 0 時で計算している。端末の時間帯のまま表示すると、
    /// 日本より西の端末で前日の日付になる。
    static func schedule(template: String) -> DateFormatter {
        let f = DateFormatter()
        f.timeZone = Calendar.jstGregorian.timeZone
        f.setLocalizedDateFormatFromTemplate(template)
        return f
    }
}

/// スケジュール生成結果
struct ScheduleResult: Hashable {
    let treatmentDays: [Date]        // 照射日（n 件、昇順）
    let startDate: Date
    let endDate: Date                // 最終照射日
    let totalCalendarDays: Int       // start から end までの暦日数（両端含む）
    let restDays: Int                // 期間内の休止日数

    /// 指定日時点で照射済みの分割数
    func fractionsCompleted(by date: Date, calendar: Calendar = .jstGregorian) -> Int {
        let targetKey = DateKey(from: date, calendar: calendar)
        return treatmentDays.filter { DateKey(from: $0, calendar: calendar) <= targetKey }.count
    }
}

extension DateKey: Comparable {
    static func < (lhs: DateKey, rhs: DateKey) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }
}

enum ScheduleCalculator {

    /// 開始日 + ルールから照射日リストを生成する。
    /// 5 年（1825 日）を上限とし、達しない場合は途中で打ち切る。
    static func generate(
        fractions n: Int,
        startDate: Date,
        rules: ScheduleRules,
        holidays: HolidayProvider,
        calendar: Calendar = .jstGregorian
    ) -> ScheduleResult {
        guard n > 0 else {
            return ScheduleResult(treatmentDays: [], startDate: startDate, endDate: startDate,
                                  totalCalendarDays: 0, restDays: 0)
        }

        let startOfStart = calendar.startOfDay(for: startDate)
        var days: [Date] = []
        var cursor = startOfStart
        var iter = 0
        let limit = 365 * 5

        while days.count < n && iter < limit {
            if shouldTreat(on: cursor, rules: rules, holidays: holidays, calendar: calendar) {
                days.append(cursor)
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
            iter += 1
        }

        let end = days.last ?? startOfStart
        let span = calendar.dateComponents([.day], from: startOfStart, to: end).day ?? 0
        let totalCalendarDays = span + 1
        let rest = totalCalendarDays - days.count

        return ScheduleResult(
            treatmentDays: days,
            startDate: startOfStart,
            endDate: end,
            totalCalendarDays: totalCalendarDays,
            restDays: max(0, rest)
        )
    }

    /// 指定日が照射日かどうか判定する。
    /// 優先順位: overrideOff > overrideOn > 週末/祝日ルール
    static func shouldTreat(
        on date: Date,
        rules: ScheduleRules,
        holidays: HolidayProvider,
        calendar: Calendar = .jstGregorian
    ) -> Bool {
        let key = DateKey(from: date, calendar: calendar)
        if rules.overrideOff.contains(key) { return false }
        if rules.overrideOn.contains(key) { return true }

        let weekday = calendar.component(.weekday, from: date)  // 1=日, 7=土
        let isWeekend = (weekday == 1 || weekday == 7)
        if isWeekend && !rules.includeWeekends { return false }

        if holidays.isHoliday(date) && !rules.includeHolidays { return false }

        return true
    }

    /// 開始日の属する月から `monthCount` ヶ月ぶんのグリッド情報を返す。
    static func monthGrids(
        from startDate: Date,
        monthCount: Int,
        calendar: Calendar = .jstGregorian
    ) -> [MonthGrid] {
        guard monthCount > 0 else { return [] }

        let comps = calendar.dateComponents([.year, .month], from: startDate)
        guard let firstMonth = calendar.date(from: comps) else { return [] }

        var grids: [MonthGrid] = []
        for offset in 0..<monthCount {
            guard let first = calendar.date(byAdding: .month, value: offset, to: firstMonth),
                  let range = calendar.range(of: .day, in: .month, for: first) else { continue }
            // weekday は日曜=1 … 土曜=7。空セル数は 0 起点にする
            let weekday = calendar.component(.weekday, from: first)
            grids.append(MonthGrid(
                firstDay: first,
                leadingBlanks: weekday - 1,
                dayCount: range.count))
        }
        return grids
    }

    /// start から end までが跨る月数を返す。カレンダー表示に使うため 1〜3 にクランプする。
    static func monthCount(
        from startDate: Date,
        to endDate: Date,
        calendar: Calendar = .jstGregorian
    ) -> Int {
        let startComps = calendar.dateComponents([.year, .month], from: startDate)
        let endComps = calendar.dateComponents([.year, .month], from: endDate)
        guard let start = calendar.date(from: startComps), let end = calendar.date(from: endComps) else {
            return 1
        }
        let months = (calendar.dateComponents([.month], from: start, to: end).month ?? 0) + 1
        return min(3, max(1, months))
    }
}

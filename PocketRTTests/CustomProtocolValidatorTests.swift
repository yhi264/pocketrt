import Testing
import Foundation
@testable import PocketRT

@Suite("自施設の判定基準の型")
struct CustomProtocolTests {

    @Test("Codable の往復で内容が一致する")
    func codableRoundTrip() throws {
        let original = CustomProtocol(
            id: "p1", name: "当院基準", note: "肺 SBRT 用",
            thresholds: [
                .r50: MetricThreshold(within: 4.5, tolerated: 5.5),
                .v20: MetricThreshold(within: 10.0, tolerated: nil)
            ],
            createdAt: Date(timeIntervalSince1970: 0))

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(CustomProtocol.self, from: data)
        #expect(decoded == original)
    }

    @Test("MetricKey は 4 指標を持つ")
    func metricKeyCases() {
        #expect(Set(MetricKey.allCases) == [.r100, .r50, .d2cm, .v20])
    }
}

@Suite("自施設の判定基準の入力検証")
struct CustomProtocolValidatorTests {

    private func validate(name: String = "当院基準", note: String = "",
                          thresholds: [MetricKey: MetricThresholdInput] = [.r50: MetricThresholdInput(within: "4.5")])
        -> Result<CustomProtocolDraft, CustomProtocolValidationError> {
        CustomProtocolValidator.validate(name: name, note: note, thresholds: thresholds)
    }

    // MARK: - 名前・メモ

    @Test("正しい入力は通る")
    func acceptsValidInput() throws {
        let d = try validate().get()
        #expect(d.name == "当院基準")
        #expect(d.note == nil)
        #expect(d.thresholds[.r50]?.within == 4.5)
    }

    @Test("名前が空白のみなら弾く")
    func rejectsBlankName() {
        #expect(validate(name: "   ") == .failure(.nameEmpty))
        #expect(validate(name: "") == .failure(.nameEmpty))
    }

    @Test("名前が 40 文字を超えたら弾く")
    func rejectsLongName() {
        #expect(validate(name: String(repeating: "あ", count: 41)) == .failure(.nameTooLong))
        #expect((try? validate(name: String(repeating: "あ", count: 40)).get()) != nil)
    }

    @Test("メモが 100 文字を超えたら弾く")
    func rejectsLongNote() {
        #expect(validate(note: String(repeating: "あ", count: 101)) == .failure(.noteTooLong))
        #expect((try? validate(note: String(repeating: "あ", count: 100)).get()) != nil)
    }

    @Test("前後の空白は落とす")
    func trimsWhitespace() throws {
        let d = try validate(name: "  当院基準  ", note: "  備考  ").get()
        #expect(d.name == "当院基準")
        #expect(d.note == "備考")
    }

    @Test("空のメモは nil になる")
    func emptyNoteBecomesNil() throws {
        #expect(try validate(note: "   ").get().note == nil)
    }

    // MARK: - 閾値: 段階数

    @Test("閾値 1 つだけ（basis 未指定の許容）は 2 段階として通る")
    func acceptsSingleThreshold() throws {
        let d = try validate(thresholds: [.v20: MetricThresholdInput(within: "10")]).get()
        #expect(d.thresholds[.v20]?.within == 10)
        #expect(d.thresholds[.v20]?.tolerated == nil)
    }

    @Test("閾値 2 つ（within + tolerated）は 3 段階として通る")
    func acceptsTwoLevelThreshold() throws {
        let d = try validate(thresholds: [.r50: MetricThresholdInput(within: "4.5", tolerated: "5.5")]).get()
        #expect(d.thresholds[.r50]?.within == 4.5)
        #expect(d.thresholds[.r50]?.tolerated == 5.5)
    }

    @Test("すべて空欄の指標は結果に含まれない")
    func emptyMetricIsOmitted() throws {
        let d = try validate(thresholds: [
            .r50: MetricThresholdInput(within: "4.5"),
            .v20: MetricThresholdInput(within: "", tolerated: "")
        ]).get()
        #expect(d.thresholds[.v20] == nil)
        #expect(d.thresholds.count == 1)
    }

    @Test("すべての閾値が空の基準は保存できない")
    func rejectsAllEmpty() {
        #expect(validate(thresholds: [:]) == .failure(.noThresholds))
        #expect(validate(thresholds: [.r50: MetricThresholdInput()]) == .failure(.noThresholds))
    }

    @Test("「基準内」が空欄で「許容」だけ入っている場合は弾く")
    func rejectsToleratedWithoutWithin() {
        let result = validate(thresholds: [.r50: MetricThresholdInput(within: "", tolerated: "5.5")])
        #expect(result == .failure(.toleratedWithoutWithin))
    }

    // MARK: - 閾値: 範囲

    @Test("R100% / R50% の閾値が範囲外なら弾く")
    func rejectsRatioOutOfRange() {
        #expect(validate(thresholds: [.r100: MetricThresholdInput(within: "0")])
            == .failure(.ratioThresholdOutOfRange))
        #expect(validate(thresholds: [.r50: MetricThresholdInput(within: "20.1")])
            == .failure(.ratioThresholdOutOfRange))
    }

    @Test("D2cm / V20 の閾値が範囲外なら弾く")
    func rejectsPercentOutOfRange() {
        #expect(validate(thresholds: [.d2cm: MetricThresholdInput(within: "0")])
            == .failure(.percentThresholdOutOfRange))
        #expect(validate(thresholds: [.v20: MetricThresholdInput(within: "200.1")])
            == .failure(.percentThresholdOutOfRange))
    }

    @Test("境界ちょうどの値は通る")
    func acceptsBoundaryValues() throws {
        #expect((try? validate(thresholds: [.r100: MetricThresholdInput(within: "0.1")]).get()) != nil)
        #expect((try? validate(thresholds: [.r100: MetricThresholdInput(within: "20")]).get()) != nil)
        #expect((try? validate(thresholds: [.d2cm: MetricThresholdInput(within: "0.1")]).get()) != nil)
        #expect((try? validate(thresholds: [.d2cm: MetricThresholdInput(within: "200")]).get()) != nil)
    }

    @Test("無限大と巨大な指数表記を弾く")
    func rejectsNonFinite() {
        #expect(validate(thresholds: [.r50: MetricThresholdInput(within: "inf")])
            == .failure(.ratioThresholdOutOfRange))
        #expect(validate(thresholds: [.r50: MetricThresholdInput(within: "1e309")])
            == .failure(.ratioThresholdOutOfRange))
        #expect(validate(thresholds: [.r50: MetricThresholdInput(within: "4.5", tolerated: "inf")])
            == .failure(.ratioThresholdOutOfRange))
    }

    @Test("tolerated が within 以下なら弾く")
    func rejectsToleratedNotGreaterThanWithin() {
        #expect(validate(thresholds: [.r50: MetricThresholdInput(within: "4.5", tolerated: "4.5")])
            == .failure(.toleratedNotGreaterThanWithin))
        #expect(validate(thresholds: [.r50: MetricThresholdInput(within: "4.5", tolerated: "4.0")])
            == .failure(.toleratedNotGreaterThanWithin))
    }

    @Test("複数指標を同時に検証できる")
    func acceptsMultipleMetrics() throws {
        let d = try validate(thresholds: [
            .r100: MetricThresholdInput(within: "1.2", tolerated: "1.5"),
            .r50:  MetricThresholdInput(within: "4.5", tolerated: "5.5"),
            .d2cm: MetricThresholdInput(within: "60"),
            .v20:  MetricThresholdInput(within: "10", tolerated: "15")
        ]).get()
        #expect(d.thresholds.count == 4)
    }

    // MARK: - 数値版（取り込み時の検証に使う）

    @Test("数値版: 正しい入力は通る")
    func numericAcceptsValidInput() throws {
        let d = try CustomProtocolValidator.validate(
            name: "当院基準", note: "備考",
            thresholds: [.r50: MetricThreshold(within: 4.5, tolerated: 5.5)]).get()
        #expect(d.name == "当院基準")
        #expect(d.note == "備考")
        #expect(d.thresholds[.r50] == MetricThreshold(within: 4.5, tolerated: 5.5))
    }

    @Test("数値版: 範囲外の巨大な閾値（1e100）を弾く")
    func numericRejectsHugeThreshold() {
        let result = CustomProtocolValidator.validate(
            name: "n", note: nil, thresholds: [.r50: MetricThreshold(within: 1e100, tolerated: nil)])
        #expect(result == .failure(.ratioThresholdOutOfRange))
    }

    @Test("数値版: 無限大の閾値を弾く")
    func numericRejectsInfiniteThreshold() {
        let result = CustomProtocolValidator.validate(
            name: "n", note: nil, thresholds: [.v20: MetricThreshold(within: .infinity, tolerated: nil)])
        #expect(result == .failure(.percentThresholdOutOfRange))
    }

    @Test("数値版: tolerated が within 以下なら弾く")
    func numericRejectsToleratedNotGreater() {
        let result = CustomProtocolValidator.validate(
            name: "n", note: nil, thresholds: [.r50: MetricThreshold(within: 4.5, tolerated: 4.5)])
        #expect(result == .failure(.toleratedNotGreaterThanWithin))
    }

    @Test("数値版: 閾値が空なら弾く")
    func numericRejectsEmptyThresholds() {
        let result = CustomProtocolValidator.validate(name: "n", note: nil, thresholds: [:])
        #expect(result == .failure(.noThresholds))
    }

    @Test("数値版: note が nil でも通る")
    func numericAllowsNilNote() throws {
        let d = try CustomProtocolValidator.validate(
            name: "n", note: nil, thresholds: [.r50: MetricThreshold(within: 4.5, tolerated: nil)]).get()
        #expect(d.note == nil)
    }
}

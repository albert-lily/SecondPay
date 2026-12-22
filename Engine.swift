import Foundation

let beijing: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    return c
}()
func bjClock(_ time: Date, seconds: Bool = true) -> String {
    let d = beijing.dateComponents([.hour, .minute, .second], from: time)
    let hour = hhmm(d.hour! * 60 + d.minute!)
    return seconds ? hour + String(format: ":%02d", d.second!) : hour
}

enum Unit: String, Codable, CaseIterable {
    case year = "年薪"
    case month = "月薪"
    case day = "日薪"
    case hour = "时薪"
}

struct Plan: Codable, Equatable {
    var unit: Unit = .day
    var amount = 800.0
    var hours = 8.0
    var days = 7
    var automatic = true
    var start = 540
    var lunch = 720
    var deductLunch = true
    var lunchEnd = 780
    var rest: Int { deductLunch ? max(0, lunchEnd - lunch) : 0 }
    // v1.0 stored a duration only. Keep the old "hours" key for manual runs.
    private var endMinutes: Int?
    var end: Int {
        get {
            if let saved = endMinutes { return saved }
            if start < 1080 && (!deductLunch || lunchEnd < 1080) { return 1080 }
            return min(1440, start + Int(hours * 60) + rest)
        }
        set { endMinutes = newValue }
    }
    mutating func fixSchedule() {
        if endMinutes == nil { endMinutes = end }
    }
    var netMinutes: Int { automatic ? end - start - rest : Int(hours * 60) }
    var paidSeconds: Double { Double(max(1, netMinutes)) * 60 }
    var dayTotal: Double { unit == .day ? amount : rate * paidSeconds / 3600 }
    func progress(_ seconds: Double) -> Double { min(1, max(0, seconds / paidSeconds)) }
    var rate: Double {
        let hours = paidSeconds / 3600
        let week = hours * Double(days)
        switch unit {
        case .year: return amount / (week * 52)
        case .month: return amount / (week * 4.33)
        case .day: return amount / hours
        case .hour: return amount
        }
    }
    var issue: String? {
        guard (0.01...99_999_999).contains(amount) else { return "请输入 0.01 至 99,999,999 元的金额" }
        if automatic {
            if deductLunch && lunchEnd <= lunch { return "午休结束时间须晚于开始时间" }
            if end <= start || end > 1440 { return "下班时间须晚于上班时间，且在同一天" }
            if rest > 0 && (lunch <= start || lunch + rest >= end) { return "请把午休放在工作时段内" }
        }
        return nil
    }
    func shift(_ date: Date, _ cal: Calendar = beijing) -> Shift {
        let day = cal.startOfDay(for: date)
        func time(_ m: Int) -> Date {
            if m == 1440 { return cal.date(byAdding: .day, value: 1, to: day)! }
            return cal.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) ?? day
        }
        return Shift(
            day: day, on: (cal.component(.weekday, from: day) + 5) % 7 < days,
            start: time(start), end: time(end), lunch: time(lunch), back: time(lunch + rest))
    }
}
struct Shift {
    let day: Date, on: Bool, start: Date, end: Date, lunch: Date, back: Date
    func paid(_ time: Date) -> Double {
        guard on else { return 0 }
        let until = min(time, end)
        return max(0, until.timeIntervalSince(start)) - max(0, min(back, until).timeIntervalSince(lunch))
    }
    func status(_ time: Date) -> String {
        if !on { return "休息日" }
        if time < start { return "未上班" }
        if time >= end { return "已下班" }
        if time >= lunch && time < back { return "午休中" }
        return "计薪中"
    }
}
struct Run: Codable {
    var origin: Date
    var anchor: Date
    init(anchor: Date) {
        self.anchor = anchor
        self.origin = anchor
    }
    func startLabel(_ time: Date, _ p: Plan) -> String {
        if !p.automatic { return bjClock(origin) }
        return hhmm(p.start)
    }
    var credit = 0.0
    var paused = false
    func value(_ time: Date, _ p: Plan) -> (seconds: Double, state: String) {
        if !p.automatic {
            let seconds = credit + (paused ? 0 : max(0, time.timeIntervalSince(anchor)))
            let cap = p.paidSeconds
            return (min(seconds, cap), seconds >= cap ? "已完成" : paused ? "已暂停" : "计薪中")
        }
        let shift = p.shift(time)
        return (shift.paid(time), shift.status(time))
    }
    mutating func toggle(_ time: Date, _ p: Plan) {
        guard !p.automatic else { return }
        let snapshot = value(time, p)
        credit = snapshot.seconds
        paused = snapshot.state != "已暂停"
        anchor = time
    }
    static func begin(_ time: Date, _ p: Plan) -> Run {
        Run(anchor: p.automatic ? beijing.startOfDay(for: time) : time)
    }
}
let goals: [(Double, String, String)] = [
    (8, "早餐", "sunrise.fill"), (12, "通勤", "tram.fill"), (18, "奶茶", "cup.and.saucer.fill"),
    (25, "加餐", "takeoutbag.and.cup.and.straw.fill"), (35, "午餐", "fork.knife"),
    (50, "下午茶", "cup.and.saucer.fill"), (70, "雨伞", "umbrella.fill"), (88, "一本书", "book.fill"),
    (100, "双人电影", "film.fill"), (120, "晚餐", "fork.knife"), (150, "零食补给", "basket.fill"),
    (500, "小金库", "banknote.fill"),
]
func goal(_ income: Double) -> (amount: Double, name: String, icon: String) {
    if let g = goals.first(where: { $0.0 > income }) { return g }
    return ((floor(income / 500) + 1) * 500, "存钱目标", "banknote.fill")
}
func clockText(_ t: Double) -> String {
    let n = Int(max(0, min(99_999_999_999, t)))
    return String(format: "%02ld:%02ld:%02ld", n / 3600, n / 60 % 60, n % 60)
}
func hhmm(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }

import Foundation

@main struct Tests {
    static func main() throws {
        let cal = beijing
        let mon = cal.date(from: DateComponents(year: 2026, month: 12, day: 21))!
        func at(_ h: Double) -> Date { mon.addingTimeInterval(h * 3600) }
        var p = Plan()
        precondition(p.unit == .day && p.automatic)
        let defaultRun = Run.begin(at(9), p)
        precondition(defaultRun.value(at(14), p).seconds * p.rate / 3600 == 400)
        precondition(defaultRun.value(at(18), p).seconds * p.rate / 3600 == 800)
        precondition(bjClock(Date(timeIntervalSince1970: 0)) == "08:00:00")
        p.automatic = false
        p.unit = .month
        p.days = 5
        p.amount = 20000
        precondition(String(format: "%.2f", p.rate) == "115.47")
        for (u, a) in [(Unit.year, 208000.0), (.month, 17320), (.day, 800), (.hour, 100)] {
            p.unit = u
            p.amount = a
            precondition(abs(p.rate - 100) < 0.00001)
        }
        var r = Run.begin(at(8), p)
        r.toggle(at(9), p)
        precondition(r.value(at(10), p).seconds == 3600)
        r.toggle(at(11), p)
        precondition(r.value(at(12), p).seconds == 7200)
        p.automatic = true
        r = .begin(at(8), p)
        precondition(r.value(at(8), p).seconds == 0)
        precondition(r.value(at(12.5), p).seconds == 10800)
        precondition(r.value(at(19), p).seconds == 28800)
        r.toggle(at(11), p)
        r.toggle(at(14), p)
        precondition(r.value(at(19), p).seconds == 28800)
        r.toggle(at(16), p)
        precondition(r.value(at(34), p).seconds == 3600)
        precondition(r.value(at(130), p).state == "休息日")
        let saved = try JSONDecoder().decode(Run.self, from: JSONEncoder().encode(r))
        precondition(saved.value(at(17), p).state == "计薪中")
        precondition(goal(8).amount == 12 && goal(500).amount == 1000)
        precondition(clockText(3699) == "01:01:39")
        p.deductLunch = false
        precondition(p.end == 18 * 60 && p.netMinutes == 540 && p.shift(at(13)).paid(at(13)) == 4 * 3600)
        precondition(p.shift(at(13)).status(at(12.5)) == "计薪中")
        p.deductLunch = true
        p.lunch = 12 * 60 + 15
        p.lunchEnd = 13 * 60 + 45
        precondition(p.end == 18 * 60 && p.netMinutes == 450)
        let shift = p.shift(at(14))
        precondition(shift.paid(at(12.25)) == shift.paid(at(13.75)))
        precondition(shift.paid(at(14)) == 12600 && shift.paid(at(18.5)) == 27000)
        p.lunchEnd = p.lunch
        precondition(p.issue != nil)
        p.lunchEnd = 780
        p.lunch = 450
        precondition(p.issue != nil)
        // v1 saved only the duration. A break must never push back the scheduled end.
        let old =
            #"{"unit":"日薪","amount":720,"hours":9,"days":5,"automatic":true,"start":540,"lunch":720,"deductLunch":true,"lunchEnd":810}"#
        var restored = try JSONDecoder().decode(Plan.self, from: Data(old.utf8))
        restored.fixSchedule()
        let paid = r.value(at(14.25), restored).seconds
        precondition(restored.issue == nil && restored.end == 1080 && restored.netMinutes == 450)
        precondition(paid == 13500 && restored.progress(paid) == 0.5)
        precondition(restored.dayTotal * restored.progress(paid) == 360)
        precondition(r.value(at(18), restored).state == "已下班")
        precondition(r.value(at(20), restored).seconds == 27000)
        precondition(restored.progress(r.value(at(18), restored).seconds) == 1)
        restored.deductLunch = false
        precondition(restored.end == 1080 && restored.paidSeconds == 32400)
        restored.deductLunch = true
        restored.end = 17 * 60 + 45
        let custom = try JSONDecoder().decode(Plan.self, from: JSONEncoder().encode(restored))
        precondition(custom.end == 1065 && custom.netMinutes == 435)
        restored.end = restored.start
        precondition(restored.issue != nil)
        print(
            "PASS: rates, pause, resume, lunch, end, rollover, weekend, restore, milestones, time, validation"
        )
    }
}

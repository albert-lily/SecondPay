import SwiftUI

struct TimeInput: View {
    @Binding var minutes: Int
    var body: some View {
        HStack(spacing: 3) {
            Picker("", selection: Binding(get: { minutes / 60 }, set: { minutes = $0 * 60 + minutes % 60 })) {
                ForEach(0..<24, id: \.self) { Text(String(format: "%02d", $0)) }
            }.frame(width: 62)
            Text(":")
            Picker("", selection: Binding(get: { minutes % 60 }, set: { minutes = minutes / 60 * 60 + $0 })) {
                ForEach(0..<60, id: \.self) { Text(String(format: "%02d", $0)) }
            }.frame(width: 62)
        }.labelsHidden()
    }
}
struct SettingsView: View {
    @State var p: Plan
    @State var input: String
    let demo: Bool
    let canReset: Bool
    @FocusState var editing: Bool
    init(_ data: StateData) {
        var saved = data.plan
        saved.fixSchedule()
        _p = State(initialValue: saved)
        _input = State(initialValue: data.demo ? "" : String(format: "%.2f", data.plan.amount))
        demo = data.demo
        canReset = !data.demo && !data.plan.automatic
    }
    var plan: Plan {
        var plan = p
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        plan.amount =
            raw.range(of: "^[0-9]+(\\.[0-9]{0,2})?$", options: .regularExpression) == nil
            ? 0 : Double(raw) ?? 0
        return plan
    }
    var body: some View {
        VStack(spacing: 15) {
            Picker("薪资类型", selection: $p.unit) {
                ForEach(Unit.allCases, id: \.self) { Text($0.rawValue) }
            }.pickerStyle(.segmented).labelsHidden()
            HStack {
                Text(p.unit == .day ? "日薪总额（元）" : "金额（元）")
                Spacer()
                TextField("请输入\(p.unit.rawValue)", text: $input).focused($editing)
                    .textFieldStyle(.roundedBorder).frame(width: 186)
            }
            if !p.automatic {
                HStack {
                    Text("每日净工时")
                    Spacer()
                    Text(String(format: "%.1f 小时", p.hours)).monospacedDigit()
                    Stepper("", value: $p.hours, in: 0.5...24, step: 0.5).labelsHidden()
                }
            }
            HStack {
                Text("每周工作")
                Spacer()
                Text(["周一", "周一至周二", "周一至周三", "周一至周四", "周一至周五", "周一至周六", "每天"][p.days - 1]).foregroundStyle(
                    .secondary)
                Text("\(p.days) 天")
                Stepper("", value: $p.days, in: 1...7).labelsHidden()
            }
            Divider()
            Picker("计时方式", selection: $p.automatic) {
                Text("手动计时").tag(false)
                Text("按作息计时").tag(true)
            }.pickerStyle(.segmented).labelsHidden()
            if p.automatic {
                HStack {
                    Text("上班（北京时间）")
                    Spacer()
                    TimeInput(minutes: $p.start)
                }
                HStack {
                    Text("下班（北京时间）")
                    Spacer()
                    TimeInput(minutes: $p.end)
                }
                HStack {
                    Toggle("扣除午休", isOn: $p.deductLunch).toggleStyle(.switch).controlSize(.small)
                    Spacer()
                    if p.deductLunch && p.rest > 0 {
                        Text("共 \(p.rest) 分钟").foregroundStyle(.secondary)
                    }
                }
                if p.deductLunch {
                    HStack(spacing: 0) {
                        TimeInput(minutes: $p.lunch)
                        Spacer()
                        Text("至").foregroundStyle(.secondary)
                        Spacer()
                        TimeInput(minutes: $p.lunchEnd)
                    }
                }
                if p.netMinutes > 0 {
                    Text("每日计薪 \(p.netMinutes/60) 小时 \(p.netMinutes%60) 分钟。午休只扣工时，下班时间固定为 \(hhmm(p.end))。")
                        .note()
                }
            } else {
                Text("从现在起累计，满额即停。休眠继续计薪，正常退出时暂停。").note()
            }
            Spacer(minLength: 0)
            if let issue = plan.issue, !input.isEmpty {
                Text(issue).foregroundStyle(.red).note()
            } else {
                Text(
                    input.isEmpty
                        ? "薪资信息仅保存在这台 Mac 上。"
                        : "时薪 ¥\(money(plan.rate))，秒薪 ¥\(String(format:"%.5f",plan.rate/3600))"
                ).note()
            }
            Divider()
            HStack {
                if canReset && !p.automatic {
                    Button("重置计时…") { AppHost.shared.reset() }
                }
                Spacer()
                Button("取消") { AppHost.shared.editor?.close() }.keyboardShortcut(.cancelAction)
                Button(demo ? "开始计薪" : "保存并重算") { AppHost.shared.apply(plan) }
                    .keyboardShortcut(.defaultAction).disabled(plan.issue != nil)
            }
        }.padding(22).frame(width: 376, height: p.automatic ? (p.deductLunch ? 527 : 488) : 400)
            .onAppear { editing = true }
    }
}
extension Text {
    func note() -> some View {
        self.font(.system(size: 12)).foregroundStyle(.secondary).lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
    }
}

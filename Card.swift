import AppKit
import SwiftUI

extension Color {
    init(rgb n: Int) {
        self.init(red: Double(n >> 16) / 255, green: Double(n >> 8 & 255) / 255, blue: Double(n & 255) / 255)
    }
}
let gold = Color(rgb: 0xffd883)
let lilac = Color(rgb: 0xe1dcff)
let cardW: CGFloat = 332
let cardH: CGFloat = 218

struct Coin: View {
    var body: some View {
        ZStack {
            Circle().fill(
                LinearGradient(
                    colors: [Color(rgb: 0xfffee1), gold, Color(rgb: 0xff904b)], startPoint: .topLeading,
                    endPoint: .bottomTrailing))
            Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1)
            Circle().fill(
                LinearGradient(
                    colors: [Color(rgb: 0xffb445), Color(rgb: 0xffe387)], startPoint: .top, endPoint: .bottom)
            )
            .overlay(Circle().stroke(Color(rgb: 0xe58a36).opacity(0.7), lineWidth: 1)).padding(4)
            Text("¥").font(.system(size: 29, weight: .black, design: .rounded))
                .foregroundStyle(Color(rgb: 0xb85d27)).shadow(color: .white.opacity(0.7), radius: 0, y: 1)
        }.frame(width: 48, height: 48)
    }
}
struct Sky: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(rgb: 0x25234e), Color(rgb: 0x443781), Color(rgb: 0x8063ce)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(
                colors: [
                    Color(rgb: 0xffaf71), Color(rgb: 0xe38bc8).opacity(0.90),
                    Color(rgb: 0x8e68ed).opacity(0.68), .clear,
                ], center: UnitPoint(x: 0.805, y: 0.51), startRadius: 2, endRadius: 130)
            Canvas { ctx, size in
                for i in 1...58 {
                    let x = CGFloat((i * 83 + 9) % 327)
                    let y = CGFloat((i * i * 23 + 29 * i) % 107)
                    let d: CGFloat = i % 6 == 0 ? 1.8 : 1
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                        with: .color(.white.opacity(x < 185 ? 0.13 : 0.57)))
                }
                for (x, y, r) in [
                    (213.0, 65.0, 4.3), (232, 47, 2.5), (298, 59, 3.3), (311, 78, 1.8), (222, 90, 2.2),
                    (170, 22, 2.2),
                ] {
                    var star = Path()
                    star.move(to: CGPoint(x: x, y: y - 1.4 * r))
                    for (dx, dy) in [
                        (0.25, -0.27), (1, 0), (0.25, 0.27), (0, 1.4), (-0.25, 0.27), (-1, 0), (-0.25, -0.27),
                    ] {
                        star.addLine(to: CGPoint(x: x + dx * r, y: y + dy * r))
                    }
                    star.closeSubpath()
                    ctx.fill(star, with: .color(Color(rgb: 0xffefc6)))
                }
            }
            Coin().rotationEffect(.degrees(12)).shadow(color: gold.opacity(0.7), radius: 12).position(
                x: 264, y: 81)
            Canvas { ctx, size in
                func hill(_ color: Int, _ start: CGFloat, _ curves: [[CGFloat]]) {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: start))
                    for c in curves {
                        path.addCurve(
                            to: CGPoint(x: c[4], y: c[5]), control1: CGPoint(x: c[0], y: c[1]),
                            control2: CGPoint(x: c[2], y: c[3]))
                    }
                    path.addLine(to: CGPoint(x: 332, y: 218))
                    path.addLine(to: CGPoint(x: 0, y: 218))
                    path.closeSubpath()
                    ctx.fill(path, with: .color(Color(rgb: color)))
                }
                hill(
                    0x9970cd, 150,
                    [
                        [130, 150, 178, 117, 208, 101], [240, 87, 246, 126, 287, 98],
                        [309, 83, 320, 84, 332, 88],
                    ])
                hill(0x6852b4, 152, [[142, 157, 180, 99, 213, 108], [255, 117, 274, 132, 332, 94]])
                hill(0x4b3d91, 152, [[90, 154, 153, 114, 200, 120], [243, 131, 292, 93, 332, 114]])
                hill(0x302960, 136, [[97, 157, 128, 112, 194, 131], [255, 150, 290, 109, 332, 121]])
                hill(0x211e49, 124, [[120, 118, 141, 139, 216, 130], [272, 114, 287, 136, 332, 122]])
            }
            LinearGradient(
                colors: [Color(rgb: 0x211e49).opacity(0.74), .clear], startPoint: .leading,
                endPoint: UnitPoint(x: 0.65, y: 0.5))
        }.frame(width: cardW, height: cardH)
    }
}

struct DragHandle: NSViewRepresentable {
    class Grip: NSView {
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override func rightMouseDown(with event: NSEvent) { AppHost.shared.showMenu(event, self) }
    }
    func makeNSView(context: Context) -> NSView { Grip() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}
struct ToolButton: View {
    let icon: String, title: String
    var active = false
    let action: () -> Void
    @State private var over = false
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                .foregroundStyle(active ? gold : .white.opacity(0.9))
                .frame(width: 27, height: 27).background(.white.opacity(over ? 0.2 : 0.001), in: Circle())
                .contentShape(Circle())
        }.buttonStyle(.plain).help(title).accessibilityLabel(title).onHover { over = $0 }
    }
}
func money(_ value: Double) -> String {
    value.formatted(.number.locale(Locale(identifier: "en_US")).precision(.fractionLength(2)))
}
struct Card: View {
    @ObservedObject var store: Store
    var previewTime: Date? = nil
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { t in
            face(previewTime ?? t.date)
        }
    }
    func face(_ now: Date) -> some View {
        let data = store.data
        let p = data.plan
        let v = data.run.value(now, p)
        let total = p.dayTotal
        let progress = p.progress(v.seconds)
        let income = total * progress
        let rate = [p.rate / 3600, p.rate / 60, p.rate][data.unitIndex]
        let digits = rate < 0.0001 ? 7 : (data.unitIndex == 0 ? 4 : 2)
        let rateString = String(format: "%.*f", digits, rate)
        let unit = ["秒", "分钟", "小时"][data.unitIndex]
        let hidden = data.hidden
        let running = v.state == "计薪中"
        let enabled = running || v.state == "已暂停"
        let percent = String(format: "%.2f%%", progress == 1 ? 100 : min(99.99, progress * 100))
        return ZStack {
            Sky().allowsHitTesting(false)
            if previewTime == nil { DragHandle() }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Circle().fill(running ? Color(rgb: 0x77efd3) : gold).frame(width: 7, height: 7)
                    Text(p.automatic ? "今日已赚" : "本次已赚")
                        .font(.system(size: 12, weight: .semibold))
                    Text((data.demo ? "示例 · " : "") + v.state).font(.system(size: 11, weight: .medium))
                        .foregroundStyle(lilac)
                    Spacer()
                    HStack(spacing: 2) {
                        ToolButton(icon: hidden ? "eye.slash" : "eye", title: hidden ? "显示金额" : "隐藏金额") {
                            store.data.hidden.toggle()
                        }
                        ToolButton(
                            icon: data.pin ? "pin.fill" : "pin", title: data.pin ? "放回桌面" : "始终置顶",
                            active: data.pin
                        ) { store.togglePin() }
                        if data.demo {
                            Button("设置") { AppHost.shared.settings() }.fixedSize()
                                .buttonStyle(.plain).font(.system(size: 12, weight: .semibold))
                                .padding(.horizontal, 10).padding(.vertical, 5).background(
                                    .white.opacity(0.16), in: Capsule())
                        } else {
                            ToolButton(icon: "gearshape", title: "薪资设置") { AppHost.shared.settings() }
                        }
                    }
                }.frame(height: 28)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("¥").font(.system(size: 23, weight: .bold, design: .rounded)).foregroundStyle(gold)
                    Text(hidden ? "••••••" : money(income)).font(
                        .system(size: 43, weight: .bold, design: .rounded)
                    )
                    .monospacedDigit().lineLimit(1).minimumScaleFactor(0.36)
                }.frame(width: 205, height: 55, alignment: .leading).allowsHitTesting(false)
                Button {
                    store.data.unitIndex = (data.unitIndex + 1) % 3
                } label: {
                    HStack(spacing: 5) {
                        Text(hidden ? "金额已隐藏" : "日薪 ¥\(money(total))  ·  ¥\(rateString)/\(unit)")
                            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.70)
                        if !hidden {
                            Image(systemName: "arrow.left.arrow.right").font(.system(size: 10, weight: .bold))
                        }
                    }.font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(lilac)
                        .frame(width: 207, height: 23, alignment: .leading).contentShape(Rectangle())
                }.buttonStyle(.plain).disabled(hidden).help("切换秒薪、分薪、时薪")
                Spacer()
                HStack(spacing: 15) {
                    VStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Text("开始").foregroundStyle(lilac)
                            Text(data.run.startLabel(now, p))
                            Spacer()
                            Text("北京时间").foregroundStyle(lilac)
                            Text(bjClock(now))
                            if p.automatic {
                                Spacer()
                                Text("下班").foregroundStyle(lilac)
                                Text(hhmm(p.end))
                            }
                        }.font(.system(size: 12, weight: .semibold, design: .rounded)).monospacedDigit()
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(.white.opacity(0.17))
                                Capsule().fill(
                                    LinearGradient(
                                        colors: [Color(rgb: 0xffa164), gold], startPoint: .leading,
                                        endPoint: .trailing)
                                )
                                .frame(width: geo.size.width * progress)
                            }
                        }.frame(height: 6)
                        HStack(spacing: 4) {
                            Text("已计薪").foregroundStyle(lilac)
                            Text(clockText(v.seconds))
                            Spacer()
                            Text(percent).foregroundStyle(gold)
                        }.font(.system(size: 12, weight: .semibold, design: .rounded)).monospacedDigit()
                    }.allowsHitTesting(false)
                    if !p.automatic {
                        Button {
                            store.toggleRun()
                        } label: {
                            Image(systemName: running ? "pause.fill" : enabled ? "play.fill" : "clock")
                                .font(.system(size: 14, weight: .bold)).foregroundStyle(Color(rgb: 0x2f2451))
                                .frame(width: 35, height: 35).background(gold, in: Circle()).contentShape(
                                    Circle())
                        }.buttonStyle(.plain).disabled(!enabled).help(
                            running ? "暂停" : enabled ? "继续" : v.state)
                    }
                }.frame(height: 55)
            }.padding(.horizontal, 19).padding(.top, 11).padding(.bottom, 17)
        }.frame(width: cardW, height: cardH).foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 23, style: .continuous).strokeBorder(
                    .white.opacity(0.21), lineWidth: 1
                ).allowsHitTesting(false))
    }
}

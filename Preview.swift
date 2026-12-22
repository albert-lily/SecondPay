import SwiftUI

@MainActor func renderAssets() {
    func save<V: View>(_ v: V, _ name: String, _ scale: Double) {
        let r = ImageRenderer(content: v)
        r.scale = scale
        guard let image = r.cgImage,
            let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { fatalError("Image") }
        try! data.write(to: URL(fileURLWithPath: name))
    }
    save(Sky(), "sky.png", 3)
    let store = Store(preview: true)
    let time = beijing.date(
        from: DateComponents(year: 2026, month: 12, day: 22, hour: 15, minute: 12, second: 36))!
    store.data.demo = false
    store.data.run = .begin(time, Plan())
    save(Card(store: store, previewTime: time), "preview.png", 2)
    store.data.demo = true
    save(Card(store: store, previewTime: time), "sample.png", 2)
    let mark = ZStack {
        RoundedRectangle(cornerRadius: 13, style: .continuous).fill(
            LinearGradient(
                colors: [Color(rgb: 0x43338c), Color(rgb: 0x8263d5)], startPoint: .topLeading,
                endPoint: .bottomTrailing)
        ).frame(width: 58, height: 58)
        Coin().scaleEffect(0.82).shadow(color: .black.opacity(0.22), radius: 2, y: 2)
    }.frame(width: 64, height: 64)
    for i in [16, 32, 128, 256, 512] {
        for s in 1...2 {
            save(mark, "Pay.iconset/icon_\(i)x\(i)\(s==2 ? "@2x" : "").png", Double(i * s) / 64)
        }
    }
}

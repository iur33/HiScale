import SwiftUI

@main struct Check {
  @MainActor static func main() throws {
    _ = NSApplication.shared
    let glyph = MenuGlyph.template
    precondition(glyph.isTemplate)
    let bitmapIcon = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 144, pixelsHigh: 128, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmapIcon)
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: 144, height: 128).fill()
    glyph.draw(in: NSRect(x: 0, y: 0, width: 144, height: 128))
    NSGraphicsContext.restoreGraphicsState()
    try bitmapIcon.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: ".build/glyph.png"))
    let m = Controller()
    let before = m.ids.map(Snapshot.init)
    precondition(!m.ids.isEmpty)
    for n in m.ids {
      m.select(n)
      print(
        label(n), m.target, m.modes.count, m.modes.filter { $0.high }.count, m.current?.token ?? "",
        m.modes.contains { $0.token == m.current?.token })
      precondition(Set(m.modes.map(\.token)).count == m.modes.count)
      if CGDisplayIsBuiltin(n) != 0 { print("backlight available", readLight(n) >= 0) }
      if CGDisplayIsBuiltin(n) == 0 {
        print("120hz", m.modes.filter { $0.high && $0.refreshRate == 120 }.map { $0.title })
      }
    }
    m.select(CGMainDisplayID())
    if CommandLine.arguments.contains("--dim") {
      m.adjust(\.level, 0.99)
      precondition(m.overlays.count == 1)
      RunLoop.main.run(until: Date().addingTimeInterval(0.35))
      m.reset()
      precondition(m.overlays.isEmpty && m.tones.isEmpty)
      print("dim/reset pass")
    }
    let v = NSHostingView(rootView: Panel(m: m))
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 900, height: 620), styleMask: .borderless,
      backing: .buffered, defer: false)
    w.contentView = v
    for (page, n) in m.ids.enumerated() {
      m.select(n)
      RunLoop.main.run(until: Date().addingTimeInterval(0.1))
      v.layoutSubtreeIfNeeded()
      if page == 0 || page == 1 {
        let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
        v.cacheDisplay(in: v.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])!.write(
          to: URL(fileURLWithPath: ".build/p\(page).png"))
      }
    }
    m.select(CGMainDisplayID())
    let q = QuickModes(m.id)
    print("quick", q.options.map { $0.title })
    precondition(q.options.allSatisfy { $0.high })
    precondition(q.options.map(\.width) == q.options.map(\.width).sorted())
    var state = BacklightState()
    state.read(0)
    precondition(state.value == 0)
    for v in [0.0, 0.01, 0.42, 1.0, 0.0] {
      state.begin()
      state.value = v
      state.read(0.84)
      let req = state.commit { input in
        precondition(input == Float(v))
        return true
      }!
      state.verify(req, Float(v))
      precondition(state.message.isEmpty && state.value == Double(Float(v)))
    }
    state.begin()
    state.value = 0
    let stale = state.commit { _ in false }!
    state.begin()
    state.value = 0.5
    state.verify(stale, 0)
    precondition(state.value == 0.5)
    print("brightness boundaries + stale callback passed")
    if let c = q.mode, let idx = q.options.firstIndex(where: { $0.token == c.token }) {
      print("slider", idx + 1, "of", q.options.count)
      precondition(q.options[..<idx].allSatisfy { $0.width < c.width })
      precondition(q.options.dropFirst(idx + 1).allSatisfy { $0.width > c.width })
    }
    let u = NSHostingView(rootView: Quick(m: m).background(Color(nsColor: .windowBackgroundColor)))
    w.contentView = u
    w.setContentSize(u.fittingSize)
    RunLoop.main.run(until: Date().addingTimeInterval(0.25))
    w.setContentSize(u.fittingSize)
    u.layoutSubtreeIfNeeded()
    let bitmap = u.bitmapImageRepForCachingDisplay(in: u.bounds)!
    u.cacheDisplay(in: u.bounds, to: bitmap)
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: ".build/quick.png"))
    for s in before {
      precondition(
        CGDisplayMirrorsDisplay(s.id) == s.master
          && CGDisplayCopyDisplayMode(s.id)?.token == s.mode?.token)
    }
    print("unchanged")
  }
}

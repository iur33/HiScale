import AppKit
import SwiftUI

extension NSScreen {
  var number: UInt32 { (deviceDescription[.init("NSScreenNumber")] as! NSNumber).uint32Value }
}
extension CGDisplayMode {
  var title: String { "\(width) × \(height)" }
  var high: Bool { pixelWidth > width }
  var rate: String {
    refreshRate > 0
      ? refreshRate.formatted(.number.precision(.fractionLength(0...2))) + " Hz" : "系统自动"
  }
}
extension CGDisplayMode {
  var token: String {
    "\(width):\(height):\(pixelWidth):\(pixelHeight):\(Int((refreshRate*1000).rounded()))"
  }
  var logicalPixels: Int { pixelWidth * pixelHeight }
}
func online() -> [UInt32] {
  var list = [UInt32](repeating: 0, count: 32)
  var n: UInt32 = 0
  guard CGGetOnlineDisplayList(32, &list, &n) == .success else { return [] }
  return Array(list.prefix(Int(n)))
}
func label(_ id: UInt32) -> String {
  if CGDisplayIsBuiltin(id) != 0 { return "内建显示屏" }
  return NSScreen.screens.first { $0.number == id }?.localizedName ?? "显示器 \(id)"
}
func identity(_ id: UInt32) -> String {
  guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else {
    return "display-\(id)"
  }
  return CFUUIDCreateString(nil, uuid) as String
}
struct Snapshot {
  var id: UInt32
  var master: UInt32
  var origin: CGPoint
  var mode: CGDisplayMode?
  init(_ n: UInt32) {
    id = n
    master = CGDisplayMirrorsDisplay(n)
    origin = CGDisplayBounds(n).origin
    mode = CGDisplayCopyDisplayMode(n)
  }
}
func configure(_ apply: (CGDisplayConfigRef) -> CGError) -> Bool {
  var ref: CGDisplayConfigRef?
  guard CGBeginDisplayConfiguration(&ref) == .success, let ref else { return false }
  guard apply(ref) == .success else {
    CGCancelDisplayConfiguration(ref)
    return false
  }
  return CGCompleteDisplayConfiguration(ref, .forAppOnly) == .success
}
struct Tone: Codable {
  var level = 1.0
}
@MainActor final class Controller: ObservableObject {
  @Published var ids = [UInt32]()
  @Published var id = CGMainDisplayID()
  @Published var current: CGDisplayMode?
  @Published var modes = [CGDisplayMode]()
  var baseline = [UInt32: CGDisplayMode]()
  @Published var error = ""
  @Published var seconds = 0
  @Published var prior: [Snapshot]?
  @Published var tones = [UInt32: Tone]()
  @Published var favorites = Set(UserDefaults.standard.stringArray(forKey: "favorites") ?? []) {
    didSet { UserDefaults.standard.set(Array(favorites), forKey: "favorites") }
  }
  var timer: Timer?
  var overlays = [UInt32: NSWindow]()
  var target: UInt32 {
    let m = CGDisplayMirrorsDisplay(id)
    return m == 0 ? id : m
  }
  var tone: Tone { tones[target] ?? Tone() }
  var key: String { identity(id) }
  init() { refresh() }
  func refresh() {
    let list = online()
    baseline = baseline.filter { list.contains($0.key) }
    for n in list where baseline[n] == nil { baseline[n] = CGDisplayCopyDisplayMode(n) }
    ids = list
    if !ids.contains(id) { id = ids.first ?? 0 }
    current = CGDisplayCopyDisplayMode(id)
    let all =
      CGDisplayCopyAllDisplayModes(
        id, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode]
      ?? []
    var seen = Set<String>()
    let chosen = current?.ioDisplayModeID
    modes = all.filter { $0.isUsableForDesktopGUI() }.sorted { a, b in
      if a.ioDisplayModeID == chosen && b.ioDisplayModeID != chosen { return true }
      if b.ioDisplayModeID == chosen { return false }
      return a.refreshRate > b.refreshRate
    }.filter { seen.insert($0.token).inserted }.sorted {
      ($0.width, $0.height, -$0.refreshRate) < ($1.width, $1.height, -$1.refreshRate)
    }
    for n in Array(overlays.keys) {
      if let s = NSScreen.screens.first(where: { $0.number == n }) {
        overlays[n]?.setFrame(s.frame, display: true)
      } else {
        clear(n)
      }
    }
  }
  func select(_ n: UInt32) {
    id = n
    error = ""
    refresh()
  }
  func clear(_ n: UInt32) {
    overlays.removeValue(forKey: n)?.orderOut(nil)
    tones[n] = nil
  }
  func reset() { for n in Array(overlays.keys) { clear(n) } }
  func adjust(_ path: WritableKeyPath<Tone, Double>, _ value: Double) {
    render(target, Tone(level: value))
  }
  func render(_ n: UInt32, _ t: Tone) {
    guard let screen = NSScreen.screens.first(where: { $0.number == n }) else { return }
    let alpha = 1 - t.level
    guard alpha > 0.001 else {
      clear(n)
      return
    }
    tones[n] = t
    let w =
      overlays[n]
      ?? NSWindow(
        contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false
    w.ignoresMouseEvents = true
    w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    w.hasShadow = false
    w.level = .statusBar
    w.backgroundColor = .black
    w.alphaValue = alpha
    if overlays[n] == nil {
      w.orderFrontRegardless()
      overlays[n] = w
    }
  }
  func preview(_ apply: () -> Bool) {
    guard prior == nil else { return }
    error = ""
    let before = online().map(Snapshot.init)
    guard apply() else {
      error = "系统未能切换显示模式，请选择其他分辨率。"
      refresh()
      return
    }
    prior = before
    seconds = 15
    refresh()
    let deadline = Date().addingTimeInterval(15)
    let clock = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
      Task { @MainActor in
        guard let self, self.prior != nil else { return }
        self.seconds = max(0, Int(ceil(deadline.timeIntervalSinceNow)))
        if self.seconds == 0 { self.finish(false) }
      }
    }
    timer = clock
    RunLoop.main.add(clock, forMode: .common)
  }
  func finish(_ keep: Bool) {
    guard let before = prior else { return }
    timer?.invalidate()
    timer = nil
    prior = nil
    seconds = 0
    if !keep {
      let available = online()
      let ok = configure { ref in
        for s in before
        where available.contains(s.id) && (s.master == 0 || available.contains(s.master)) {
          if CGDisplayMirrorsDisplay(s.id) != s.master
            && CGConfigureDisplayMirrorOfDisplay(ref, s.id, s.master) != .success
          {
            return .failure
          }
        }
        for s in before where s.master == 0 && available.contains(s.id) {
          if let m = s.mode, CGConfigureDisplayWithDisplayMode(ref, s.id, m, nil) != .success {
            return .failure
          }
          if CGConfigureDisplayOrigin(ref, s.id, Int32(s.origin.x), Int32(s.origin.y)) != .success {
            return .failure
          }
        }
        return .success
      }
      if !ok { error = "恢复失败，请退出 HiScale，或使用系统显示器设置恢复。" }
    }
    refresh()
  }
  func change(_ m: CGDisplayMode) {
    guard target == id, m.ioDisplayModeID != current?.ioDisplayModeID else { return }
    preview { CGDisplaySetDisplayMode(id, m, nil) == .success }
  }
}

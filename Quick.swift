import SwiftUI

extension CGDisplayMode {
  func fits(_ reference: CGDisplayMode?) -> Bool {
    guard let reference else { return false }
    if token == reference.token { return true }
    guard refreshRate > 0 && reference.refreshRate > 0 else { return false }
    return Double(logicalPixels) * refreshRate <= Double(reference.logicalPixels)
      * reference.refreshRate * 1.001
  }
  func sameShape(_ other: CGDisplayMode) -> Bool {
    abs(Double(width) / Double(height) - Double(other.width) / Double(other.height)) < 0.012
  }
}
struct QuickModes {
  let mode: CGDisplayMode?
  let options: [CGDisplayMode]
  init(_ id: UInt32) {
    let current = CGDisplayCopyDisplayMode(id)
    mode = current
    let all =
      CGDisplayCopyAllDisplayModes(
        id, [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary) as? [CGDisplayMode]
      ?? []
    guard let c = current else {
      options = []
      return
    }
    var byWidth = [Int: CGDisplayMode]()
    for a in all
    where a.high && a.isUsableForDesktopGUI() && a.sameShape(c)
      && abs(a.refreshRate - c.refreshRate) < 0.1
    {
      if byWidth[a.width] == nil || a.ioDisplayModeID == c.ioDisplayModeID { byWidth[a.width] = a }
    }
    options = byWidth.values.sorted { $0.width < $1.width }
  }
}
struct QuickCard: View {
  @ObservedObject var m: Controller
  let n: UInt32
  let light: Bool
  var manage: () -> Void
  @State private var modes: QuickModes?
  @State private var index = 0.0
  @State private var pending: CGDisplayMode?
  @State private var expanded = true
  @State private var dragging = false
  var source: UInt32 {
    let parent = CGDisplayMirrorsDisplay(n)
    return parent == 0 ? n : parent
  }
  var builtIn: Bool { CGDisplayIsBuiltin(n) != 0 }
  func reload() {
    let q = QuickModes(n)
    modes = q
    index = Double(q.options.firstIndex { $0.token == q.mode?.token } ?? 0)
  }
  var relation: String {
    if source != n { return "跟随 " + label(source) }
    if let other = m.ids.first(where: { CGDisplayMirrorsDisplay($0) == n }) {
      return "镜像到 " + label(other)
    }
    return n == CGMainDisplayID() ? "主显示器" : "扩展桌面"
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Button {
        expanded.toggle()
      } label: {
        HStack(spacing: 10) {
          Image(systemName: builtIn ? "laptopcomputer" : "display").font(.title3).foregroundStyle(
            Color.ocean)
          VStack(alignment: .leading, spacing: 3) {
            Text(label(n)).font(.headline)
            Text(relation).font(.caption).foregroundStyle(Color.mist)
          }
          Spacer()
          if let c = modes?.mode { Text(c.rate).font(.caption.bold()).foregroundStyle(Color.ocean) }
          Image(systemName: expanded ? "chevron.up" : "chevron.down").font(.caption)
        }.contentShape(Rectangle())
      }.buttonStyle(.plain)
      if expanded {
        Divider()
        if builtIn { BacklightControl(id: n).id(n) } else { brightness }
        if source == n {
          scale
        } else {
          Label("分辨率跟随镜像主屏", systemImage: "rectangle.on.rectangle").font(.caption).foregroundStyle(
            .secondary)
        }
      }
    }.padding(14).surface(16)
      .onAppear { reload() }
      .onChange(of: m.current?.token) { reload() }
      .onChange(of: m.ids) { reload() }
      .onChange(of: m.prior != nil) { reload() }
  }
  var brightness: some View {
    let value = m.tones[source]?.level ?? 1
    return VStack(spacing: 4) {
      HStack {
        Text(CGDisplayIsInMirrorSet(n) != 0 ? "亮度 · 镜像同步" : "亮度 · 软件")
        Spacer()
        Text(value.formatted(.percent.precision(.fractionLength(0)))).monospacedDigit()
      }
      HStack {
        Image(systemName: "sun.min")
        Slider(
          value: Binding(
            get: { m.tones[source]?.level ?? 1 },
            set: { v in
              if m.id != source { m.select(source) }
              m.adjust(\.level, v)
            }), in: 0.25...1)
        Image(systemName: "sun.max")
      }
    }
  }
  @ViewBuilder var scale: some View {
    if let q = modes {
      let i = min(max(Int(index.rounded()), 0), max(0, q.options.count - 1))
      let item = dragging && !q.options.isEmpty ? q.options[i] : q.mode
      HStack {
        Text("分辨率")
        if item?.high == true {
          Text("HiDPI").font(.caption.bold()).foregroundStyle(Color.ocean)
        }
        Spacer()
        Menu(item?.title ?? "选择") {
          ForEach(q.options, id: \.token) { mode in
            Button {
              applyMode(mode)
            } label: {
              if q.mode?.token == mode.token {
                Label(mode.title, systemImage: "checkmark")
              } else {
                Text(mode.title)
              }
            }
          }
          Divider()
          Button("查看全部模式…") {
            m.select(n)

            manage()
          }
        }.fixedSize()
      }
      if let proposed = pending {
        VStack(alignment: .leading, spacing: 6) {
          Text("切到 " + proposed.title + " 会增加渲染量。").font(.caption)
          HStack {
            Button("取消") {
              pending = nil
              reload()
            }
            Button("试用 15 秒") {
              pending = nil
              commitMode(proposed)
            }
          }
        }
      }
      if q.options.count > 1, q.options.contains(where: { $0.token == q.mode?.token }) {
        HStack {
          Text("大字").font(.caption)
          Slider(
            value: $index, in: 0...Double(q.options.count - 1), step: 1,
            onEditingChanged: { moving in
              dragging = moving
              if !moving {
                let ix = Int(index.rounded())
                if q.options.indices.contains(ix) { applyMode(q.options[ix]) }
              }
            }
          )
          .accessibilityLabel("HiDPI 分辨率").accessibilityValue(item?.title ?? "")
          Text("小字").font(.caption)
        }
      } else {
        Button("查看全部 HiDPI 模式") {
          m.select(n)

          manage()
        }.buttonStyle(.link)
      }
    }
  }
  func applyMode(_ mode: CGDisplayMode) {
    pending = nil
    if light && !mode.fits(m.baseline[n] ?? modes?.mode) {
      pending = mode
      reload()
      return
    }
    commitMode(mode)
  }
  func commitMode(_ mode: CGDisplayMode) {
    guard source == n, CGDisplayIsOnline(n) != 0 else { return }
    m.select(n)
    m.change(mode)
    reload()
  }
}
struct Quick: View {
  @ObservedObject var m: Controller
  @Environment(\.openWindow) var open
  @AppStorage("lightOnlyQuick") var light = true
  var cards: some View {
    VStack(spacing: 10) {
      ForEach(m.ids, id: \.self) { n in QuickCard(m: m, n: n, light: light, manage: show) }
    }
  }
  func show() {
    open(id: "main")
    NSApp.activate(ignoringOtherApps: true)
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Brand(size: 34)
        Spacer()
        Toggle("轻负载", isOn: $light).toggleStyle(.switch).controlSize(.small)
          .help("高于连接时的渲染量会先请求确认。")
      }.padding(.horizontal, 4)
      if m.prior != nil {
        HStack {
          Text("\(m.seconds) 秒后恢复")
          Spacer()
          Button("恢复") { m.finish(false) }
          Button("保留至退出") { m.finish(true) }.buttonStyle(.borderedProminent)
        }
      }
      if !m.error.isEmpty { Text(m.error).foregroundStyle(.orange).font(.caption) }
      ViewThatFits(in: .vertical) {
        cards
        ScrollView { cards }.frame(height: 410)
      }.frame(maxHeight: 460).fixedSize(horizontal: false, vertical: true).disabled(m.prior != nil)
      Text(light ? "向左放大文字，向右增加桌面空间。超过初始渲染量时会先询问。" : "同刷新率、同比例的 HiDPI 模式。松手试用 15 秒。").font(
        .caption
      ).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
      Divider()
      HStack {
        Button("管理显示器") { show() }
        Spacer()
        Button("恢复软件亮度") { m.reset() }
        Button {
          NSApp.terminate(nil)
        } label: {
          Image(systemName: "power")
        }.help("退出 HiScale")
      }
    }.padding(12).frame(width: 350).silverTheme().onAppear { m.refresh() }
  }
}

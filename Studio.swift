import SwiftUI

struct Panel: View {
  @ObservedObject var m: Controller
  @State var high = true
  @State var lightOnly = false
  @State var stars = false
  @State var rate = ""
  @State var search = ""
  var body: some View {
    HStack(spacing: 0) {
      sidebar.frame(width: 234).background(Satin(strong: true))
      Divider()
      VStack(alignment: .leading, spacing: 14) {
        header
        if m.prior != nil {
          HStack {
            Text("\(m.seconds) 秒后恢复").monospacedDigit()
            Spacer()
            Button("恢复") { m.finish(false) }.keyboardShortcut(.cancelAction)
            Button("保留至退出") { m.finish(true) }.buttonStyle(.borderedProminent)
          }
        }
        if !m.error.isEmpty { Text(m.error).foregroundStyle(.orange) }
        if m.target != m.id {
          VStack(spacing: 14) {
            Image(systemName: "rectangle.on.rectangle").font(.system(size: 32)).foregroundStyle(
              Color.ocean)
            Text("分辨率跟随 " + label(m.target)).font(.headline)
            Text("镜像时，两块屏幕共享桌面。").foregroundStyle(Color.mist)
            Button("前往镜像主屏") { m.select(m.target) }.buttonStyle(.borderedProminent)
          }.frame(maxWidth: .infinity, maxHeight: .infinity).surface().disabled(m.prior != nil)
        } else {
          modes.disabled(m.prior != nil)
        }
      }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }.frame(minWidth: 812, minHeight: 490).silverTheme()
      .onChange(of: m.id) {
        rate = ""
        search = ""
        stars = false
      }
      .onReceive(
        NotificationCenter.default.publisher(
          for: NSApplication.didChangeScreenParametersNotification)
      ) { _ in m.refresh() }
      .onDisappear { m.finish(false) }
  }
  var sidebar: some View {
    VStack(alignment: .leading, spacing: 15) {
      Brand(size: 46)
      HStack {
        Text("显示器").font(.headline).foregroundStyle(Color.mist)
        Spacer()
        Button {
          m.refresh()
        } label: {
          Image(systemName: "arrow.clockwise")
        }.buttonStyle(.plain).keyboardShortcut("r").help("刷新显示器")
      }.padding(.horizontal, 6)
      ScrollView {
        VStack(spacing: 5) {
          ForEach(m.ids, id: \.self) { n in
            Button {
              m.select(n)
            } label: {
              HStack(spacing: 10) {
                Image(systemName: CGDisplayIsBuiltin(n) == 0 ? "display" : "laptopcomputer").font(
                  .system(size: 16)
                ).frame(width: 23)
                VStack(alignment: .leading, spacing: 4) {
                  Text(label(n)).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                  Text(role(n)).font(.caption).foregroundStyle(Color.mist)
                }
                Spacer()
                if n == m.id {
                  Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.ocean)
                }
              }.padding(11).foregroundStyle(n == m.id ? Color.ocean : Color.primary)
                .background(
                  n == m.id ? Color.ocean.opacity(0.12) : .clear,
                  in: RoundedRectangle(cornerRadius: 12)
                )
                .overlay(
                  RoundedRectangle(cornerRadius: 12).strokeBorder(
                    n == m.id ? Color.ocean.opacity(0.21) : .clear)
                )
                .contentShape(Rectangle())
            }.buttonStyle(.plain)
          }
        }
      }.scrollBounceBehavior(.basedOnSize)
      if CGDisplayIsBuiltin(m.id) != 0 { BacklightControl(id: m.id).id(m.id).padding(12).surface() }
      VStack(alignment: .leading, spacing: 9) {
        HStack {
          Text("软件亮度").font(.headline)
          Spacer()
          Text(m.tone.level.formatted(.percent.precision(.fractionLength(0)))).monospacedDigit()
            .foregroundStyle(Color.ocean)
        }
        HStack {
          Image(systemName: "sun.min")
          Slider(
            value: Binding(get: { m.tone.level }, set: { m.adjust(\.level, $0) }), in: 0.25...1)
          Image(systemName: "sun.max")
        }
        Text(CGDisplayIsInMirrorSet(m.id) != 0 ? "镜像屏同步调暗，背光不变。" : "调暗画面，背光不变。").font(.caption)
          .foregroundStyle(Color.mist)
      }.padding(12).surface()
      HStack {
        Button {
          m.reset()
        } label: {
          Label("恢复软件亮度", systemImage: "arrow.uturn.backward")
        }.buttonStyle(.plain).keyboardShortcut("0", modifiers: [.command, .option])
        Spacer()
        Text("0.3.2").font(.caption).foregroundStyle(Color.mist)
      }.padding(.horizontal, 5)
    }.padding(14).disabled(m.prior != nil)
  }
  func role(_ n: UInt32) -> String {
    if CGDisplayMirrorsDisplay(n) != 0 { return "镜像副屏" }
    if CGDisplayIsInMirrorSet(n) != 0 { return "镜像主屏" }
    return n == CGMainDisplayID() ? "主显示器" : "扩展显示器"
  }
  var header: some View {
    HStack {
      VStack(alignment: .leading, spacing: 7) {
        HStack {
          Text(label(m.id)).font(.headline).lineLimit(1)
          Text("·  " + role(m.id)).foregroundStyle(Color.white.opacity(0.83))
        }
        if let c = m.current {
          HStack(alignment: .center, spacing: 12) {
            Text(c.title).font(.system(size: 31, weight: .semibold, design: .rounded))
              .monospacedDigit()
            Text(c.high ? "HiDPI" : "标准").font(.caption.bold()).padding(.horizontal, 8).padding(
              .vertical, 4
            ).background(Color.ice, in: Capsule()).foregroundStyle(Color.navy)
          }
          Text(c.rate + "    ·    渲染尺寸  " + String(c.pixelWidth) + " × " + String(c.pixelHeight))
            .foregroundStyle(Color.white.opacity(0.85)).monospacedDigit()
        }
      }
      Spacer()
      Emblem().padding(.trailing, 12)
    }.padding(.horizontal, 22).frame(height: 126)
      .foregroundStyle(.white).background(Waves()).clipShape(RoundedRectangle(cornerRadius: 18))
      .surface(18, blue: true)
  }
  var modes: some View {
    let prefix = m.key + "-"
    let choices = m.modes.filter {
      (!lightOnly || $0.fits(m.current)) && (!high || $0.high)
        && (!stars || m.favorites.contains(prefix + $0.token)) && (rate.isEmpty || rate == $0.rate)
        && (search.isEmpty || $0.title.contains(search))
    }
    return VStack(alignment: .leading, spacing: 10) {
      HStack {
        HStack(spacing: 5) {
          Image(systemName: "magnifyingglass").foregroundStyle(Color.mist)
          TextField("宽或高", text: $search).textFieldStyle(.plain)
        }.padding(.horizontal, 10).frame(width: 104, height: 28).background(
          .white.opacity(0.68), in: Capsule())
        Picker("", selection: $rate) {
          Text("全部刷新率").tag("")
          ForEach(
            Array(Set(m.modes.map(\.rate))).sorted {
              $0.compare($1, options: .numeric) == .orderedAscending
            }, id: \.self
          ) { Text($0) }
        }.labelsHidden().frame(width: 110)
        Spacer()
        Toggle("HiDPI", isOn: $high).toggleStyle(FilterChip(symbol: "sparkles"))
        Toggle("轻负载", isOn: $lightOnly).toggleStyle(FilterChip(symbol: "leaf")).help(
          "只显示每秒渲染像素不超过当前模式的选项，实际功耗因应用而异。")
        Toggle("收藏", isOn: $stars).toggleStyle(FilterChip(symbol: "star"))
      }
      VStack(spacing: 0) {
        HStack(spacing: 8) {
          Text("分辨率").frame(width: 112, alignment: .leading)
          Text("模式")
          Spacer()
          Text("渲染尺寸")
          Text("刷新率").frame(width: 93, alignment: .trailing)
        }.font(.caption.weight(.medium)).foregroundStyle(Color.mist).padding(.leading, 39).padding(
          .trailing, 40
        ).frame(height: 34).background(Color.navy.opacity(0.065))
        Divider()
        ScrollViewReader { reader in
          ScrollView {
            VStack(spacing: 0) {
              if choices.isEmpty { Text("没有匹配模式，请更改筛选。").padding() }
              ForEach(choices, id: \.token) { mode in
                modeRow(mode, prefix + mode.token).id(mode.token)
              }
            }
          }.scrollIndicators(.hidden)
            .task(id: m.current?.token) {
              try? await Task.sleep(for: .milliseconds(35))
              if !Task.isCancelled, let t = m.current?.token { reader.scrollTo(t, anchor: .center) }
            }
            .onChange(of: m.id) {
              if let t = m.current?.token { reader.scrollTo(t, anchor: .center) }
            }
        }
      }.clipShape(RoundedRectangle(cornerRadius: 14)).surface()
      Text("共 \(choices.count) 种模式 · 点击试用 15 秒，未确认将自动恢复。").font(.caption).foregroundStyle(
        Color.mist)
    }
  }
  func modeRow(_ mode: CGDisplayMode, _ key: String) -> some View {
    let selected = m.current?.token == mode.token
    let fav = m.favorites.contains(key)
    return HStack {
      Button {
        m.change(mode)
      } label: {
        HStack {
          Image(systemName: selected ? "checkmark.circle.fill" : "circle").frame(width: 16).opacity(
            selected ? 1 : 0.38
          ).foregroundStyle(
            selected ? Color.ocean : Color.mist)
          Text(mode.title).monospacedDigit().frame(width: 112, alignment: .leading)
          Text(mode.high ? "HiDPI" : "标准").font(.caption.bold()).foregroundStyle(
            mode.high ? Color.ocean.opacity(0.92) : Color.mist)
          Spacer()
          Text("\(String(mode.pixelWidth)) × \(String(mode.pixelHeight))").font(.caption)
            .foregroundStyle(Color.mist)
          Text(mode.rate).monospacedDigit().frame(width: 93, alignment: .trailing)
        }.contentShape(Rectangle())
      }.disabled(m.target != m.id)
      Button {
        if fav { m.favorites.remove(key) } else { m.favorites.insert(key) }
      } label: {
        Image(systemName: fav ? "star.fill" : "star").foregroundStyle(
          fav ? Color.orange : Color.mist)
      }
    }.buttonStyle(.plain).padding(.horizontal, 15).frame(height: 40).background(
      selected ? Color.ocean.opacity(0.14) : .clear
    ).overlay(alignment: .leading) {
      if selected { Capsule().fill(Color.ocean).frame(width: 3, height: 26) }
    }
  }
}
#if !TEST
  @main struct HiScaleApp: App {
    @StateObject var m = Controller()
    var body: some Scene {
      Window("HiScale", id: "main") { Panel(m: m) }.defaultSize(width: 900, height: 620)
        .commands {
          CommandMenu("画面") {
            Button("调亮") { m.adjust(\.level, min(1, m.tone.level + 0.05)) }.keyboardShortcut(
              .upArrow, modifiers: [.command, .option])
            Button("调暗") { m.adjust(\.level, max(0.25, m.tone.level - 0.05)) }.keyboardShortcut(
              .downArrow, modifiers: [.command, .option])
          }
        }
      MenuBarExtra {
        Quick(m: m)
      } label: {
        Image(nsImage: MenuGlyph.template).renderingMode(.template).accessibilityLabel("HiScale")
      }.menuBarExtraStyle(.window)
    }
  }
#endif

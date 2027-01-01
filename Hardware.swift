import SwiftUI

struct BacklightState {
  var value: Double?
  var tracking = false
  var waiting = false
  var message = ""
  var generation = 0
  mutating func read(_ sample: Float) {
    guard !tracking && !waiting else { return }
    guard (0...1).contains(sample) else {
      message = "暂时读不到内屏背光，请重试。"
      return
    }
    value = Double(sample)
    if message.hasPrefix("暂时") { message = "" }
  }
  mutating func begin() {
    generation += 1
    tracking = true
    waiting = false
    message = ""
  }
  mutating func commit(_ write: (Float) -> Bool) -> (Int, Float, Bool)? {
    tracking = false
    guard let value, value.isFinite else { return nil }
    let target = Float(min(1, max(0, value)))
    generation += 1
    waiting = true
    return (generation, target, write(target))
  }
  mutating func verify(_ request: (Int, Float, Bool), _ actual: Float) {
    guard generation == request.0 && !tracking else { return }
    waiting = false
    read(actual)
    guard (0...1).contains(actual) else { return }
    if abs(actual - request.1) < 0.005 {
      message = ""
    } else if !request.2 {
      message = "内屏背光设置未生效，已显示系统读数。"
    } else if abs(actual - request.1) > 0.04 || request.1 == 0 {
      message = "系统背光与目标不同，已按实际读数更新。"
    } else {
      message = ""
    }
  }
}
struct BacklightControl: View {
  let id: UInt32
  @State private var state = BacklightState()
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text("亮度 · 内建背光")
        Spacer()
        if let v = state.value {
          Text(v.formatted(.percent.precision(.fractionLength(0)))).monospacedDigit()
        } else {
          Button("重读") { state.read(readLight(id)) }
        }
      }
      HStack {
        Image(systemName: "sun.min")
        Slider(
          value: Binding(
            get: { state.value ?? 0 }, set: { state.value = ($0 * 100).rounded() / 100 }),
          in: 0...1,
          onEditingChanged: { editing in
            if editing {
              state.begin()
              return
            }
            let display = id
            guard let request = state.commit({ setLight(display, $0) }) else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
              state.verify(request, readLight(display))
            }
          }
        ).disabled(state.value == nil).accessibilityLabel("内建屏幕背光")
        Image(systemName: "sun.max")
      }
      if !state.message.isEmpty {
        Text(state.message).font(.caption).foregroundStyle(.orange)
      } else {
        Text("0% 可使内屏变黑，按键盘调亮键可恢复。").font(.caption).foregroundStyle(.secondary)
      }
    }.onAppear { state.read(readLight(id)) }
      .task(id: id) {
        while !Task.isCancelled {
          do { try await Task.sleep(for: .seconds(2)) } catch { return }
          if !state.tracking && !state.waiting { state.read(readLight(id)) }
        }
      }
  }
}

import SwiftUI

extension Color {
  static let ice = Color(red: 0.67, green: 0.88, blue: 1)
  static let ocean = Color(red: 0.035, green: 0.315, blue: 0.51)
  static let mist = Color(red: 0.275, green: 0.313, blue: 0.365)
  static let navy = Color(red: 0.048, green: 0.124, blue: 0.205)
}
struct Satin: View {
  var strong = false
  var body: some View {
    LinearGradient(
      colors: strong
        ? [
          Color(white: 0.98), Color(red: 0.82, green: 0.835, blue: 0.855), Color(white: 0.937),
          Color(red: 0.77, green: 0.79, blue: 0.82),
        ]
        : [
          Color(red: 0.83, green: 0.85, blue: 0.87), Color(white: 0.975),
          Color(red: 0.854, green: 0.861, blue: 0.88), Color(white: 0.95),
        ], startPoint: .topLeading, endPoint: .bottomTrailing
    )
    .overlay {
      Canvas { ctx, sz in
        var strokes = Path()
        for i in 0..<Int(sz.height * 2) {
          let x = CGFloat((i * 401) % 127) / 127 * sz.width
          let y = CGFloat(i) * 0.5
          strokes.move(to: CGPoint(x: x - sz.width * 0.38, y: y))
          strokes.addLine(to: CGPoint(x: x + sz.width * 0.38, y: y))
        }
        ctx.stroke(strokes, with: .color(.black.opacity(strong ? 0.032 : 0.015)), lineWidth: 0.42)
      }.clipped().allowsHitTesting(false)
    }
  }
}
extension View {
  func surface(_ radius: CGFloat = 14, blue: Bool = false) -> some View {
    let frame = RoundedRectangle(cornerRadius: radius, style: .continuous)
    return background {
      frame.fill(
        LinearGradient(
          colors: blue
            ? [Color(red: 0.14, green: 0.265, blue: 0.384), .navy]
            : [
              Color.white.opacity(0.92), Color(red: 0.91, green: 0.927, blue: 0.945).opacity(0.88),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
      )
      .shadow(color: Color.navy.opacity(blue ? 0.23 : 0.095), radius: blue ? 5 : 3, y: blue ? 3 : 2)
    }
    .overlay(
      frame.strokeBorder(
        LinearGradient(
          colors: [.white, Color(white: 0.72), .white.opacity(0.85), Color(white: 0.65)],
          startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: blue ? 2 : 1
      ).allowsHitTesting(false)
    )
    .overlay(frame.stroke(.black.opacity(0.14), lineWidth: 0.6).allowsHitTesting(false))
  }
  func silverTheme() -> some View {
    self.background(Satin()).tint(.ocean).accentColor(.ocean).environment(\.colorScheme, .light)
      .preferredColorScheme(.light)
  }
}
struct Brand: View {
  var size: CGFloat
  static let logo: NSImage = {
    #if TEST
      return NSImage(contentsOfFile: ".build/icons/Silver.icns")!
    #else
      return NSImage(contentsOf: Bundle.main.url(forResource: "Silver", withExtension: "icns")!)
        ?? NSApp.applicationIconImage
    #endif
  }()
  var body: some View {
    HStack(spacing: 6) {
      Image(nsImage: Self.logo).resizable().interpolation(.high).frame(width: size, height: size)
      Text("HiScale").font(.system(size: size * 0.48, weight: .semibold, design: .rounded))
        .tracking(-0.5)
    }
  }
}
struct Waves: View {
  var body: some View {
    Canvas { ctx, sz in
      let w = sz.width
      let h = sz.height
      for i in 0...1 {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.80))
        if i == 0 {
          p.addCurve(
            to: CGPoint(x: w, y: h * 0.24), control1: CGPoint(x: w * 0.58, y: h * 1.46),
            control2: CGPoint(x: w * 0.68, y: h * 0.04))
        } else {
          p.addCurve(
            to: CGPoint(x: w, y: h * 0.84), control1: CGPoint(x: w * 0.52, y: h * 0.08),
            control2: CGPoint(x: w * 0.7, y: h * 1.28))
        }
        p.addLine(to: CGPoint(x: w, y: h))
        p.closeSubpath()
        ctx.fill(
          p,
          with: .linearGradient(
            Gradient(colors: [.ice.opacity(0.48), .navy.opacity(0.92)]),
            startPoint: CGPoint(x: w * 0.6, y: h * (i == 0 ? 0.06 : 0.34)),
            endPoint: CGPoint(x: w * 0.6, y: h)))
        ctx.stroke(p, with: .color(.ice.opacity(0.2)), lineWidth: 0.65)
      }
    }.mask(
      LinearGradient(
        colors: [.clear, .white.opacity(0.18), .white], startPoint: .leading, endPoint: .trailing))
  }
}
struct Emblem: View {
  var body: some View {
    ZStack {
      ForEach([0, 180], id: \.self) { i in
        Path { p in
          p.move(to: CGPoint(x: 43, y: 4))
          p.addLine(to: CGPoint(x: 59, y: 4))
          p.addQuadCurve(to: CGPoint(x: 64, y: 9), control: CGPoint(x: 64, y: 4))
          p.addLine(to: CGPoint(x: 64, y: 25))
        }
        .stroke(
          LinearGradient(
            colors: [.white, Color(white: 0.68)], startPoint: .topLeading, endPoint: .bottomTrailing
          ), style: StrokeStyle(lineWidth: 6, lineCap: .round)
        ).rotationEffect(.degrees(Double(i)))
      }
      RoundedRectangle(cornerRadius: 7).fill(
        LinearGradient(
          colors: [.ice, Color(red: 0.26, green: 0.45, blue: 0.58), .ice], startPoint: .topLeading,
          endPoint: .bottomTrailing)
      ).frame(width: 26, height: 26).overlay(
        RoundedRectangle(cornerRadius: 7).stroke(.white.opacity(0.65)))
    }.frame(width: 68, height: 68).shadow(color: .black.opacity(0.4), radius: 3, y: 2)
  }
}
struct FilterChip: ToggleStyle {
  var symbol: String
  func makeBody(configuration: Configuration) -> some View {
    Button {
      configuration.isOn.toggle()
    } label: {
      HStack(spacing: 4) {
        Image(systemName: symbol)
        configuration.label
      }
      .font(.system(size: 12, weight: .medium))
      .padding(.horizontal, 9).frame(height: 28)
      .foregroundStyle(configuration.isOn ? Color.ocean : Color.mist)
      .background(
        configuration.isOn ? Color.ocean.opacity(0.13) : Color.white.opacity(0.5), in: Capsule()
      )
      .overlay(
        Capsule().strokeBorder(configuration.isOn ? Color.ocean.opacity(0.32) : .black.opacity(0.1))
      )
    }.buttonStyle(.plain).accessibilityValue(configuration.isOn ? "已开启" : "已关闭")
  }
}

enum MenuGlyph {
  static let template: NSImage = {
    let icon = NSImage(size: NSSize(width: 18, height: 16), flipped: true) { rect in
      NSColor.black.set()
      let marks = NSBezierPath()
      marks.lineWidth = 1.75
      marks.lineCapStyle = .round
      marks.move(to: NSPoint(x: 11.5, y: 1.5))
      marks.line(to: NSPoint(x: 15, y: 1.5))
      marks.curve(
        to: NSPoint(x: 16.5, y: 3), controlPoint1: NSPoint(x: 16, y: 1.5),
        controlPoint2: NSPoint(x: 16.5, y: 2))
      marks.line(to: NSPoint(x: 16.5, y: 6))
      marks.move(to: NSPoint(x: 6.5, y: 14.5))
      marks.line(to: NSPoint(x: 3, y: 14.5))
      marks.curve(
        to: NSPoint(x: 1.5, y: 13), controlPoint1: NSPoint(x: 2, y: 14.5),
        controlPoint2: NSPoint(x: 1.5, y: 14))
      marks.line(to: NSPoint(x: 1.5, y: 10))
      marks.stroke()
      NSBezierPath(
        roundedRect: NSRect(x: 6.25, y: 5.25, width: 5.5, height: 5.5), xRadius: 1.4, yRadius: 1.4
      ).fill()
      return true
    }
    icon.isTemplate = true
    return icon
  }()
}

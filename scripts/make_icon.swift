// 앱 아이콘(1024px PNG)을 그린다: 레몬색 포스트잇 + 접힌 모서리 + 손글씨 줄
// 사용법: swift scripts/make_icon.swift 출력.png
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let size: CGFloat = 1024

let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
    let inset: CGFloat = 100
    let rect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let fold: CGFloat = 170

    // 그림자
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowBlurRadius = 36
    shadow.shadowOffset = NSSize(width: 0, height: -16)
    shadow.set()

    // 포스트잇 본체 (오른쪽 아래 모서리가 접힌 모양)
    let body = NSBezierPath()
    body.move(to: NSPoint(x: rect.minX, y: rect.maxY))
    body.line(to: NSPoint(x: rect.maxX, y: rect.maxY))
    body.line(to: NSPoint(x: rect.maxX, y: rect.minY + fold))
    body.line(to: NSPoint(x: rect.maxX - fold, y: rect.minY))
    body.line(to: NSPoint(x: rect.minX, y: rect.minY))
    body.close()
    NSColor(srgbRed: 1.0, green: 0.953, blue: 0.639, alpha: 1).setFill()   // #FFF3A3
    body.fill()

    NSShadow().set()

    // 접힌 부분
    let flap = NSBezierPath()
    flap.move(to: NSPoint(x: rect.maxX, y: rect.minY + fold))
    flap.line(to: NSPoint(x: rect.maxX - fold, y: rect.minY + fold))
    flap.line(to: NSPoint(x: rect.maxX - fold, y: rect.minY))
    flap.close()
    NSColor(srgbRed: 0.93, green: 0.85, blue: 0.45, alpha: 1).setFill()
    flap.fill()

    // 상단 띠 (로즈)
    NSColor(srgbRed: 1.0, green: 0.776, blue: 0.827, alpha: 1).setFill()   // #FFC6D3
    NSBezierPath(rect: NSRect(x: rect.minX, y: rect.maxY - 110, width: rect.width, height: 110)).fill()

    // 손글씨 줄 + 체크
    NSColor(srgbRed: 0.2, green: 0.2, blue: 0.2, alpha: 0.85).setStroke()
    for (i, w) in [CGFloat(0.62), 0.5, 0.56].enumerated() {
        let y = rect.maxY - 250 - CGFloat(i) * 150
        let check = NSBezierPath()
        check.lineWidth = 26
        check.lineCapStyle = .round
        check.lineJoinStyle = .round
        check.move(to: NSPoint(x: rect.minX + 80, y: y))
        check.line(to: NSPoint(x: rect.minX + 115, y: y - 35))
        check.line(to: NSPoint(x: rect.minX + 175, y: y + 40))
        check.stroke()

        let line = NSBezierPath()
        line.lineWidth = 24
        line.lineCapStyle = .round
        line.move(to: NSPoint(x: rect.minX + 230, y: y))
        line.curve(to: NSPoint(x: rect.minX + 230 + rect.width * w, y: y + 6),
                   controlPoint1: NSPoint(x: rect.minX + 330, y: y + 22),
                   controlPoint2: NSPoint(x: rect.minX + 230 + rect.width * w - 100, y: y - 18))
        line.stroke()
    }
    return true
}

guard let tiff = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    FileHandle.standardError.write("아이콘 생성 실패\n".data(using: .utf8)!)
    exit(1)
}
try png.write(to: URL(fileURLWithPath: out))
print("아이콘 생성: \(out)")

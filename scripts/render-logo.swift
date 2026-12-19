// From repo root, compile with Caelvyr/Sources/CaelvyrLogo.swift using swiftc -parse-as-library.
import SwiftUI

@main
struct RenderLogo {
    @MainActor static func main() throws {
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let suffix = scale == 1 ? "" : "@2x"
                let width = CGFloat(points * scale)
                let icon = CaelvyrLogo(size: width * 0.8125)
                    .shadow(color: .black.opacity(0.24), radius: width * 0.026, y: width * 0.024)
                    .frame(width: width, height: width)
                try write(icon, "AppIcon.appiconset/icon_\(points)x\(points)\(suffix).png")
            }
        }
        try write(CaelvyrLogo(size: 512), "CaelvyrIcon.imageset/caelvyr-icon.png")
        try write(CaelvyrMark(size: 128, monochrome: true), "MenuBarIcon.imageset/menu-bar-icon.png")
    }

    @MainActor static func write(_ view: some View, _ path: String) throws {
        guard let image = ImageRenderer(content: view).cgImage,
              let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { throw CocoaError(.fileWriteUnknown) }
        try data.write(to: URL(fileURLWithPath: "Caelvyr/Assets.xcassets/" + path), options: .atomic)
    }
}

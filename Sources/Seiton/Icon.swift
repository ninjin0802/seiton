import AppKit
import SwiftUI

/// A vendored SVG icon (Phosphor duotone / spinner) rendered as a template image, tinted by `foregroundStyle`.
struct Icon: View {
    let name: String
    let size: CGFloat

    init(_ name: String, size: CGFloat = 16) {
        self.name = name
        self.size = size
    }

    var body: some View {
        Image(nsImage: Self.image(named: name))
            .resizable()
            .renderingMode(.template)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @MainActor private static var cache: [String: NSImage] = [:]

    // In the .app the resource bundle lives in Contents/Resources; Bundle.module serves `swift run`.
    private static let resources: Bundle = Bundle.main.resourceURL
        .map { $0.appendingPathComponent("Seiton_Seiton.bundle") }
        .flatMap(Bundle.init(url:)) ?? .module

    @MainActor private static func image(named name: String) -> NSImage {
        if let cached = cache[name] { return cached }
        let url = resources.url(forResource: name, withExtension: "svg", subdirectory: "Icons")
        guard let image = url.flatMap(NSImage.init(contentsOf:)) else {
            NSLog("Seiton: icon %@ failed to load from %@", name, resources.bundlePath)
            return NSImage()
        }
        image.isTemplate = true
        image.size = NSSize(width: 16, height: 16)  // SVG viewBox is 256; menus draw at intrinsic size
        cache[name] = image
        return image
    }
}

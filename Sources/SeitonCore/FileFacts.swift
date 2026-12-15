import Foundation
import CoreServices
import UniformTypeIdentifiers

public struct FileFacts: Sendable {
    public var url: URL
    public var type: UTType?
    public var isScreenCapture: Bool
    public var isLocallyAvailable: Bool

    public init(url: URL, type: UTType?, isScreenCapture: Bool, isLocallyAvailable: Bool) {
        self.url = url
        self.type = type
        self.isScreenCapture = isScreenCapture
        self.isLocallyAvailable = isLocallyAvailable
    }

    public static func read(_ url: URL) -> FileFacts {
        let values = try? url.resourceValues(forKeys: [.contentTypeKey, .ubiquitousItemDownloadingStatusKey])
        let type = values?.contentType ?? UTType(filenameExtension: url.pathExtension)
        let available = values?.ubiquitousItemDownloadingStatus.map { $0 == .current } ?? true

        var screen = false
        if let item = MDItemCreateWithURL(nil, url as CFURL),
           let v = MDItemCopyAttribute(item, "kMDItemIsScreenCapture" as CFString) as? NSNumber {
            screen = v.boolValue
        } else {
            let name = url.lastPathComponent
            screen = (name.hasPrefix("スクリーンショット ") || name.hasPrefix("Screenshot "))
                && (type?.conforms(to: .image) ?? false)
        }
        return FileFacts(url: url, type: type, isScreenCapture: screen, isLocallyAvailable: available)
    }
}

import Foundation

public struct DesktopScanner {
    private static let partialExtensions: Set<String> = ["crdownload", "download", "part"]
    private static let packageExtensions: Set<String> = ["pages", "key", "numbers", "app", "rtfd"]

    public init() {}

    public func candidates(in directory: URL) throws -> [URL] {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey]
        let urls = try FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: keys, options: .skipsHiddenFiles)
        return urls.filter { url in
            let ext = url.pathExtension.lowercased()
            if Self.partialExtensions.contains(ext) { return false }
            let values = try? url.resourceValues(forKeys: Set(keys))
            guard values?.isDirectory == true else { return true }
            return values?.isPackage == true || Self.packageExtensions.contains(ext)
        }
        .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }
}

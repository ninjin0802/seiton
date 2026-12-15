import Foundation

public enum NameNormalizer {
    /// NFC, then full-width ASCII to half-width.
    public static func normalize(_ s: String) -> String {
        let nfc = s.precomposedStringWithCanonicalMapping
        return nfc.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? nfc
    }
}

import Foundation

public enum NameNormalizer {
    /// NFC, then full-width ASCII (U+FF01–FF5E) and ideographic space to half-width. Katakana stays full-width.
    public static func normalize(_ s: String) -> String {
        let scalars = s.precomposedStringWithCanonicalMapping.unicodeScalars.map { u -> Unicode.Scalar in
            switch u.value {
            case 0xFF01...0xFF5E: Unicode.Scalar(u.value - 0xFEE0)!
            case 0x3000: " "
            default: u
            }
        }
        return String(String.UnicodeScalarView(scalars))
    }
}

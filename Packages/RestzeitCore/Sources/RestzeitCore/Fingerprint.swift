import Foundation

/// Kurze, stabile Prüfsumme (FNV-1a). Nur zum Vergleichen, nicht zur Absicherung.
public enum Fingerprint {
    public static func of(_ data: Data) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in data { hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01b3 }
        return String(hash, radix: 16) + "-\(data.count)"
    }

    public static func of(_ text: String) -> String { of(Data(text.utf8)) }
}

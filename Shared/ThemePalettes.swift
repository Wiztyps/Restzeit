// Automatisch erzeugt (Farbthemen aus dem Entwurf). Nicht von Hand ändern.

/// Farben eines Themas in einer Helligkeitsstufe (0xRRGGBB).
struct ThemeShades {
    let page: UInt32
    let card: UInt32
    let raised: UInt32
    let fill: UInt32
    let line: UInt32
    let ink: UInt32
    let ink2: UInt32
    let main: UInt32
    let onMain: UInt32
    let main2: UInt32
    let accent: UInt32
    let onAccent: UInt32
    let soft: UInt32
    let sand: UInt32
    let over: UInt32
    let good: UInt32
}

extension ThemeID {
    var shades: (light: ThemeShades, dark: ThemeShades) {
        switch self {
        case .indigo:
            return (
                light: ThemeShades(
                    page: 0xEFF0F9, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xE2E3EE, line: 0xDADBE4, ink: 0x1A1B26, ink2: 0x5D5E6A,
                    main: 0x5042CE, onMain: 0xFFFFFF, main2: 0x645FDF, accent: 0x5042CE, onAccent: 0xFFFFFF, soft: 0xE4E7FF, sand: 0xF7CD6C, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x0B0C12, card: 0x1A1A22, raised: 0x3F404B, fill: 0x262730, line: 0x31313B, ink: 0xEFF0F4, ink2: 0xA7A8B3,
                    main: 0x4136A9, onMain: 0xFFFFFF, main2: 0x5350BB, accent: 0xABB1FF, onAccent: 0x0F1024, soft: 0x272950, sand: 0xF7CD6C, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .marine:
            return (
                light: ThemeShades(
                    page: 0xECF1F9, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xDEE4EE, line: 0xD7DCE4, ink: 0x151C26, ink2: 0x58606A,
                    main: 0x1C4172, onMain: 0xFFFFFF, main2: 0x345685, accent: 0x1C4172, onAccent: 0xFFFFFF, soft: 0xDDEAFC, sand: 0xFA987A, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x090C12, card: 0x171B22, raised: 0x3B424B, fill: 0x222831, line: 0x2D333B, ink: 0xEEF0F4, ink2: 0xA3AAB3,
                    main: 0x193761, onMain: 0xFFFFFF, main2: 0x2F4C74, accent: 0x94BBF3, onAccent: 0x071324, soft: 0x202E43, sand: 0xFA987A, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .himmel:
            return (
                light: ThemeShades(
                    page: 0xE9F2FA, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xDAE5EE, line: 0xD4DDE4, ink: 0x111D27, ink2: 0x54616B,
                    main: 0x076CAD, onMain: 0xFFFFFF, main2: 0x3783C0, accent: 0x076CAD, onAccent: 0xFFFFFF, soft: 0xD7EBFF, sand: 0xEFDA74, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x070D12, card: 0x141C23, raised: 0x38434B, fill: 0x1F2931, line: 0x2A343C, ink: 0xECF1F4, ink2: 0xA0ABB4,
                    main: 0x015183, onMain: 0xFFFFFF, main2: 0x266699, accent: 0x79C0FE, onAccent: 0x031423, soft: 0x113049, sand: 0xEFDA74, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .lagune:
            return (
                light: ThemeShades(
                    page: 0xE7F4F5, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xD8E7E9, line: 0xD2DEE0, ink: 0x0E1F21, ink2: 0x526365,
                    main: 0x0A6D78, onMain: 0xFFFFFF, main2: 0x33838D, accent: 0x0A6D78, onAccent: 0xFFFFFF, soft: 0xD6EEF1, sand: 0xFAAD7D, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x050E0F, card: 0x121D1F, raised: 0x354446, fill: 0x1C2B2C, line: 0x283537, ink: 0xEBF1F2, ink2: 0x9EADAE,
                    main: 0x065860, onMain: 0xFFFFFF, main2: 0x2A6D75, accent: 0x77C8D3, onAccent: 0x00171A, soft: 0x133338, sand: 0xFAAD7D, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .tanne:
            return (
                light: ThemeShades(
                    page: 0xEBF3ED, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xDDE7DE, line: 0xD6DED8, ink: 0x151F16, ink2: 0x586259,
                    main: 0x1B5A3E, onMain: 0xFFFFFF, main2: 0x386F53, accent: 0x1B5A3E, onAccent: 0xFFFFFF, soft: 0xDCEEE3, sand: 0xF9BE6D, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x080E09, card: 0x161D17, raised: 0x3B443C, fill: 0x222A23, line: 0x2C352E, ink: 0xEDF1EE, ink2: 0xA3ACA4,
                    main: 0x1A4D35, onMain: 0xFFFFFF, main2: 0x33614A, accent: 0x8EC8A8, onAccent: 0x01180C, soft: 0x1D3328, sand: 0xF9BE6D, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .kupfer:
            return (
                light: ThemeShades(
                    page: 0xF8EFE9, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xECE1DA, line: 0xE2DAD4, ink: 0x241912, ink2: 0x685C55,
                    main: 0x8C4B28, onMain: 0xFFFFFF, main2: 0xA06343, accent: 0x8C4B28, onAccent: 0xFFFFFF, soft: 0xFAE3D8, sand: 0x8BD1C1, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x110B07, card: 0x211914, raised: 0x493F38, fill: 0x2F251F, line: 0x39302A, ink: 0xF3EFEC, ink2: 0xB1A7A0,
                    main: 0x723D1F, onMain: 0xFFFFFF, main2: 0x875338, accent: 0xECA783, onAccent: 0x210C03, soft: 0x402719, sand: 0x8BD1C1, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .pflaume:
            return (
                light: ThemeShades(
                    page: 0xF6EEF4, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xEAE0E8, line: 0xE1D9DF, ink: 0x221820, ink2: 0x665B63,
                    main: 0x702D60, onMain: 0xFFFFFF, main2: 0x844574, accent: 0x702D60, onAccent: 0xFFFFFF, soft: 0xF9E0F1, sand: 0xF6C094, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x100A0E, card: 0x20181E, raised: 0x473E45, fill: 0x2D242B, line: 0x382F36, ink: 0xF3EFF2, ink2: 0xB0A6AD,
                    main: 0x5F2751, onMain: 0xFFFFFF, main2: 0x743E65, accent: 0xE79ED1, onAccent: 0x1E0B19, soft: 0x3E2337, sand: 0xF6C094, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .graphit:
            return (
                light: ThemeShades(
                    page: 0xEFF1F3, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xE1E4E7, line: 0xDADCDE, ink: 0x1A1C1F, ink2: 0x5D5F63,
                    main: 0x2A2E34, onMain: 0xFFFFFF, main2: 0x3E4147, accent: 0x2A2E34, onAccent: 0xFFFFFF, soft: 0xE7E8EB, sand: 0xFBCD3C, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x0B0C0E, card: 0x191B1D, raised: 0x3F4144, fill: 0x26282B, line: 0x303235, ink: 0xEFF0F1, ink2: 0xA7A9AC,
                    main: 0x2E3238, onMain: 0xFFFFFF, main2: 0x40444A, accent: 0xFBCD3C, onAccent: 0x1D1A05, soft: 0x3D3317, sand: 0xFBCD3C, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .arbeit:
            return (
                light: ThemeShades(
                    page: 0xF1F4F5, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xE3E8EB, line: 0xD6DCE0, ink: 0x1A2228, ink2: 0x55626D,
                    main: 0x23404A, onMain: 0xFFFFFF, main2: 0x3A5963, accent: 0x1C5D69, onAccent: 0xFFFFFF, soft: 0xDCEBEE, sand: 0xA9D6DE, over: 0xA32E1C, good: 0x2C6E49
                ),
                dark: ThemeShades(
                    page: 0x0E1316, card: 0x181F24, raised: 0x3A474F, fill: 0x242E34, line: 0x313D45, ink: 0xEAEFF2, ink2: 0xA0AEB8,
                    main: 0x1F3A43, onMain: 0xFFFFFF, main2: 0x34525C, accent: 0x7EC3CF, onAccent: 0x0B1B1F, soft: 0x1D343A, sand: 0xA9D6DE, over: 0xF2917F, good: 0x7CCB9B
                )
            )
        case .hannahconda:
            return (
                light: ThemeShades(
                    page: 0xFFE9F1, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xFFD6E5, line: 0xF9C6DA, ink: 0x3B0F27, ink2: 0x87445F,
                    main: 0xD6246E, onMain: 0xFFFFFF, main2: 0xE75A94, accent: 0xC31B60, onAccent: 0xFFFFFF, soft: 0xFFE0EB, sand: 0xFFE1EC, over: 0xA31355, good: 0x0F7F63
                ),
                dark: ThemeShades(
                    page: 0x210817, card: 0x34112A, raised: 0x6B2B52, fill: 0x4A1A3A, line: 0x5A2247, ink: 0xFFEAF3, ink2: 0xEBA9C6,
                    main: 0xB92468, onMain: 0xFFFFFF, main2: 0xD2477F, accent: 0xFF7DB2, onAccent: 0x2A0718, soft: 0x5A1D42, sand: 0xFFD3E4, over: 0xFF9C8A, good: 0x6FE0BF
                )
            )
        }
    }
}

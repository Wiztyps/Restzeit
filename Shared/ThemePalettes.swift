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
    let signal: UInt32
    let over: UInt32
    let good: UInt32
}

extension ThemeID {
    var shades: (light: ThemeShades, dark: ThemeShades) {
        switch self {
        case .marine:
            return (
                light: ThemeShades(
                    page: 0xECF1F9, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xDEE4EE, line: 0xD7DCE4, ink: 0x151C26, ink2: 0x58606A,
                    main: 0x1C4172, onMain: 0xFFFFFF, main2: 0x345685, accent: 0x1C4172, onAccent: 0xFFFFFF, soft: 0xDDEAFC, signal: 0xFA987A, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x090C12, card: 0x171B22, raised: 0x3B424B, fill: 0x222831, line: 0x2D333B, ink: 0xEEF0F4, ink2: 0xA3AAB3,
                    main: 0x193761, onMain: 0xFFFFFF, main2: 0x2F4C74, accent: 0x94BBF3, onAccent: 0x071324, soft: 0x202E43, signal: 0xFA987A, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .tanne:
            return (
                light: ThemeShades(
                    page: 0xEBF3ED, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xDDE7DE, line: 0xD6DED8, ink: 0x151F16, ink2: 0x586259,
                    main: 0x1B5A3E, onMain: 0xFFFFFF, main2: 0x386F53, accent: 0x1B5A3E, onAccent: 0xFFFFFF, soft: 0xDCEEE3, signal: 0xF9BE6D, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x080E09, card: 0x161D17, raised: 0x3B443C, fill: 0x222A23, line: 0x2C352E, ink: 0xEDF1EE, ink2: 0xA3ACA4,
                    main: 0x1A4D35, onMain: 0xFFFFFF, main2: 0x33614A, accent: 0x8EC8A8, onAccent: 0x01180C, soft: 0x1D3328, signal: 0xF9BE6D, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .pflaume:
            return (
                light: ThemeShades(
                    page: 0xF3EFF6, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xE6E1EA, line: 0xDEDAE1, ink: 0x1F1922, ink2: 0x625D66,
                    main: 0x5A3470, onMain: 0xFFFFFF, main2: 0x6E4B83, accent: 0x5A3470, onAccent: 0xFFFFFF, soft: 0xF0E3F8, signal: 0xF3C672, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x0E0B10, card: 0x1D1920, raised: 0x443F47, fill: 0x2A262D, line: 0x353038, ink: 0xF1EFF3, ink2: 0xACA7AF,
                    main: 0x4D2D5F, onMain: 0xFFFFFF, main2: 0x614372, accent: 0xCEA7E8, onAccent: 0x190D1F, soft: 0x36273F, signal: 0xF3C672, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .graphit:
            return (
                light: ThemeShades(
                    page: 0xEFF1F3, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xE1E4E7, line: 0xDADCDE, ink: 0x1A1C1F, ink2: 0x5D5F63,
                    main: 0x2A2E34, onMain: 0xFFFFFF, main2: 0x3E4147, accent: 0x2A2E34, onAccent: 0xFFFFFF, soft: 0xE7E8EB, signal: 0xFBCD3C, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x0B0C0E, card: 0x191B1D, raised: 0x3F4144, fill: 0x26282B, line: 0x303235, ink: 0xEFF0F1, ink2: 0xA7A9AC,
                    main: 0x2E3238, onMain: 0xFFFFFF, main2: 0x40444A, accent: 0xFBCD3C, onAccent: 0x1D1A05, soft: 0x3D3317, signal: 0xFBCD3C, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        case .arbeit:
            return (
                light: ThemeShades(
                    page: 0xF1F4F5, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xE3E8EB, line: 0xD6DCE0, ink: 0x1A2228, ink2: 0x55626D,
                    main: 0x23404A, onMain: 0xFFFFFF, main2: 0x3A5963, accent: 0x1C5D69, onAccent: 0xFFFFFF, soft: 0xDCEBEE, signal: 0xF5B498, over: 0xA32E1C, good: 0x2C6E49
                ),
                dark: ThemeShades(
                    page: 0x0E1316, card: 0x181F24, raised: 0x3A474F, fill: 0x242E34, line: 0x313D45, ink: 0xEAEFF2, ink2: 0xA0AEB8,
                    main: 0x1F3A43, onMain: 0xFFFFFF, main2: 0x34525C, accent: 0x7EC3CF, onAccent: 0x0B1B1F, soft: 0x1D343A, signal: 0xF5B498, over: 0xF2917F, good: 0x7CCB9B
                )
            )
        case .hannahconda:
            return (
                light: ThemeShades(
                    page: 0xFFE9F1, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xFFD6E5, line: 0xF9C6DA, ink: 0x3B0F27, ink2: 0x87445F,
                    main: 0xD6246E, onMain: 0xFFFFFF, main2: 0xE75A94, accent: 0xC31B60, onAccent: 0xFFFFFF, soft: 0xFFE0EB, signal: 0xFFE1EC, over: 0xA31355, good: 0x0F7F63
                ),
                dark: ThemeShades(
                    page: 0x210817, card: 0x34112A, raised: 0x6B2B52, fill: 0x4A1A3A, line: 0x5A2247, ink: 0xFFEAF3, ink2: 0xEBA9C6,
                    main: 0xB92468, onMain: 0xFFFFFF, main2: 0xD2477F, accent: 0xFF7DB2, onAccent: 0x2A0718, soft: 0x5A1D42, signal: 0xFFD3E4, over: 0xFF9C8A, good: 0x6FE0BF
                )
            )
        case .hannahmarine:
            return (
                light: ThemeShades(
                    page: 0xECF1F9, card: 0xFFFFFF, raised: 0xFFFFFF, fill: 0xDEE4EE, line: 0xD7DCE4, ink: 0x151C26, ink2: 0x58606A,
                    main: 0x1C4172, onMain: 0xFFFFFF, main2: 0x345685, accent: 0x1C4172, onAccent: 0xFFFFFF, soft: 0xDDEAFC, signal: 0xFA987A, over: 0xC01E24, good: 0x2C7F44
                ),
                dark: ThemeShades(
                    page: 0x090C12, card: 0x171B22, raised: 0x3B424B, fill: 0x222831, line: 0x2D333B, ink: 0xEEF0F4, ink2: 0xA3AAB3,
                    main: 0x27528C, onMain: 0xFFFFFF, main2: 0x3F6CA8, accent: 0x94BBF3, onAccent: 0x071324, soft: 0x202E43, signal: 0xFA987A, over: 0xF97F7A, good: 0x76CF8A
                )
            )
        }
    }
}

import Shaft

enum TodoStyles {
    static let appBackground = Color(0xFFF4_F6FB)
    static let panelBackground = Color(0xFFFF_FFFF)
    static let mutedText = Color(0xFF6B_7280)
    static let primaryText = Color(0xFF11_1827)
    static let accent = Color(0xFF4F_46E5)
    static let inputBackground = Color(0xFFF9_FAFB)
    static let itemBackground = Color(0xFFFF_FFFF)
    static let accentOnPrimary = Color(0xFFFF_FFFF)

    // Border colors for visual hierarchy without shadows
    static let subtleBorder = Color(0xFFE5_E7EB)
    static let inputBorder = Color(0xFFD1_D5DB)
    static let accentBorder = Color(0xFF3C_34D1)

    static let panelRadius: BorderRadius = .circular(28)
    static let itemRadius: BorderRadius = .circular(16)

    // Removed all shadow definitions - using borders instead
}

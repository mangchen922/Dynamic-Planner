import SwiftUI

enum AppTheme {
    static let background = LinearGradient(
        colors: [Color(.systemBackground), Color(.secondarySystemBackground).opacity(0.6)],
        startPoint: .top,
        endPoint: .bottom
    )
}

struct CardSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func cardSurface() -> some View {
        modifier(CardSurface())
    }
}

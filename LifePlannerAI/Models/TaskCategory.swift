import Foundation
import SwiftUI

enum TaskCategory: String, CaseIterable, Codable, Identifiable {
    case workCareer = "Work / Career"
    case selfDevelopment = "Self Development"
    case experienceExploration = "Experience / Exploration"
    case healthLifestyle = "Health / Lifestyle"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .workCareer: return .blue
        case .selfDevelopment: return .purple
        case .experienceExploration: return .orange
        case .healthLifestyle: return .green
        }
    }
}

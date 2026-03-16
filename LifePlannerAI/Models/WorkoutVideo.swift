import Foundation
import SwiftData

@Model
final class WorkoutVideo {
    var title: String
    var videoLink: String
    var durationMinutes: Int
    var difficultyLevel: Int
    var energyRequired: Int

    init(title: String, videoLink: String, durationMinutes: Int, difficultyLevel: Int, energyRequired: Int) {
        self.title = title
        self.videoLink = videoLink
        self.durationMinutes = max(5, durationMinutes)
        self.difficultyLevel = max(1, min(difficultyLevel, 5))
        self.energyRequired = max(1, min(energyRequired, 5))
    }

    // Backward-compatible alias for older call sites.
    var estimatedDurationMinutes: Int {
        get { durationMinutes }
        set { durationMinutes = max(5, newValue) }
    }

    var videoURL: URL? {
        URL(string: videoLink)
    }
}

import Foundation
import SwiftData

@Model
final class ExerciseEntry {
    var name: String
    var caloriesBurned: Int
    var durationMinutes: Int
    var date: Date
    var note: String
    var healthKitWorkoutUUID: String?

    init(
        name: String,
        caloriesBurned: Int,
        durationMinutes: Int,
        date: Date = Date(),
        note: String = "",
        healthKitWorkoutUUID: String? = nil
    ) {
        self.name = name
        self.caloriesBurned = caloriesBurned
        self.durationMinutes = durationMinutes
        self.date = date
        self.note = note
        self.healthKitWorkoutUUID = healthKitWorkoutUUID
    }
}

import Foundation
import SwiftData

@Model
final class SavedFoodItem {
    var normalizedName: String
    var name: String
    var calories: Int
    var mealTypeRaw: String?
    var servingNote: String
    var lastUsedAt: Date
    var useCount: Int

    init(
        name: String,
        calories: Int,
        defaultMeal: MealType? = nil,
        servingNote: String = ""
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        self.normalizedName = trimmed.lowercased()
        self.name = trimmed
        self.calories = calories
        self.mealTypeRaw = defaultMeal?.rawValue
        self.servingNote = servingNote
        self.lastUsedAt = Date()
        self.useCount = 1
    }

    var defaultMeal: MealType? {
        guard let raw = mealTypeRaw else { return nil }
        return MealType(rawValue: raw)
    }
}

@Model
final class SavedExerciseItem {
    var normalizedName: String
    var name: String
    var caloriesPerMinute: Double
    var defaultDurationMinutes: Int
    var intensityNote: String
    var lastUsedAt: Date
    var useCount: Int

    init(
        name: String,
        caloriesPerMinute: Double,
        defaultDurationMinutes: Int,
        intensityNote: String = ""
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        self.normalizedName = trimmed.lowercased()
        self.name = trimmed
        self.caloriesPerMinute = caloriesPerMinute
        self.defaultDurationMinutes = defaultDurationMinutes
        self.intensityNote = intensityNote
        self.lastUsedAt = Date()
        self.useCount = 1
    }

    func calories(forMinutes minutes: Int) -> Int {
        Int(caloriesPerMinute * Double(minutes))
    }
}

enum SavedItemStore {
    static func upsertFood(
        context: ModelContext,
        name: String,
        calories: Int,
        defaultMeal: MealType?
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let normalized = trimmed.lowercased()

        let descriptor = FetchDescriptor<SavedFoodItem>(
            predicate: #Predicate { $0.normalizedName == normalized }
        )

        if let existing = try? context.fetch(descriptor).first {
            existing.name = trimmed
            existing.calories = calories
            existing.lastUsedAt = Date()
            existing.useCount += 1
            if let defaultMeal {
                existing.mealTypeRaw = defaultMeal.rawValue
            }
        } else {
            context.insert(SavedFoodItem(name: trimmed, calories: calories, defaultMeal: defaultMeal))
        }
    }

    static func upsertExercise(
        context: ModelContext,
        name: String,
        durationMinutes: Int,
        caloriesBurned: Int
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, durationMinutes > 0 else { return }
        let normalized = trimmed.lowercased()
        let perMinute = Double(caloriesBurned) / Double(durationMinutes)

        let descriptor = FetchDescriptor<SavedExerciseItem>(
            predicate: #Predicate { $0.normalizedName == normalized }
        )

        if let existing = try? context.fetch(descriptor).first {
            existing.name = trimmed
            existing.caloriesPerMinute = perMinute
            existing.defaultDurationMinutes = durationMinutes
            existing.lastUsedAt = Date()
            existing.useCount += 1
        } else {
            context.insert(
                SavedExerciseItem(
                    name: trimmed,
                    caloriesPerMinute: perMinute,
                    defaultDurationMinutes: durationMinutes
                )
            )
        }
    }
}

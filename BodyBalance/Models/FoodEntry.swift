import Foundation
import SwiftData

@Model
final class FoodEntry {
    var name: String
    var calories: Int
    var mealTypeRaw: String
    var date: Date
    var note: String

    init(name: String, calories: Int, mealType: MealType, date: Date = Date(), note: String = "") {
        self.name = name
        self.calories = calories
        self.mealTypeRaw = mealType.rawValue
        self.date = date
        self.note = note
    }

    var mealType: MealType {
        get { MealType(rawValue: mealTypeRaw) ?? .snack }
        set { mealTypeRaw = newValue.rawValue }
    }
}

enum MealType: String, Codable, CaseIterable, Identifiable {
    case breakfast = "아침"
    case lunch = "점심"
    case dinner = "저녁"
    case snack = "간식"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.fill"
        case .snack: return "cup.and.saucer.fill"
        }
    }
}

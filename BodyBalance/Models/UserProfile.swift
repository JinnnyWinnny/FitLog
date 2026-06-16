import Foundation
import SwiftData

@Model
final class UserProfile {
    var name: String
    var weightKg: Double
    var heightCm: Double
    var age: Int = 30
    var genderRaw: String
    var targetWeightKg: Double
    var activityLevelRaw: String
    var createdAt: Date

    var gender: Gender {
        get { Gender(rawValue: genderRaw) ?? .male }
        set { genderRaw = newValue.rawValue }
    }

    var activityLevel: ActivityLevel {
        get { ActivityLevel(rawValue: activityLevelRaw) ?? .moderate }
        set { activityLevelRaw = newValue.rawValue }
    }

    init(
        name: String = "",
        weightKg: Double,
        heightCm: Double,
        age: Int = 30,
        gender: Gender,
        targetWeightKg: Double,
        activityLevel: ActivityLevel = .moderate
    ) {
        self.name = name
        self.weightKg = weightKg
        self.heightCm = heightCm
        self.age = age
        self.genderRaw = gender.rawValue
        self.targetWeightKg = targetWeightKg
        self.activityLevelRaw = activityLevel.rawValue
        self.createdAt = Date()
    }

    var bmr: Double {
        CalorieCalculator.bmr(weightKg: weightKg, heightCm: heightCm, gender: gender, age: age)
    }

    var tdee: Double {
        CalorieCalculator.tdee(bmr: bmr, activityLevel: activityLevel)
    }

    var weightToGoal: Double {
        targetWeightKg - weightKg
    }

    var goalDescription: String {
        if abs(weightToGoal) < 0.1 {
            return "목표 달성!"
        }
        return weightToGoal > 0 ? "\(String(format: "%.1f", weightToGoal))kg 증량 필요" : "\(String(format: "%.1f", abs(weightToGoal)))kg 감량 필요"
    }
}

import Foundation

enum Gender: String, Codable, CaseIterable, Identifiable {
    case male = "남성"
    case female = "여성"

    var id: String { rawValue }
}

enum ActivityLevel: String, Codable, CaseIterable, Identifiable {
    case sedentary = "거의 안 함"
    case light = "가벼운 활동"
    case moderate = "보통"
    case active = "활발함"
    case veryActive = "매우 활발함"

    var id: String { rawValue }

    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        case .veryActive: return 1.9
        }
    }
}

enum WeightTrend: String {
    case gaining = "증량"
    case losing = "감량"
    case maintaining = "유지"

    var emoji: String {
        switch self {
        case .gaining: return "📈"
        case .losing: return "📉"
        case .maintaining: return "⚖️"
        }
    }

    var description: String {
        switch self {
        case .gaining: return "오늘 칼로리가 초과되어 체중이 늘 가능성이 있어요"
        case .losing: return "오늘 칼로리가 부족하여 체중이 줄 가능성이 있어요"
        case .maintaining: return "오늘 칼로리가 균형을 이루고 있어요"
        }
    }

    var colorName: String {
        switch self {
        case .gaining: return "orange"
        case .losing: return "green"
        case .maintaining: return "blue"
        }
    }
}

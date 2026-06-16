import Foundation
import SwiftData

@Model
final class WeightLog {
    var date: Date
    var weightKg: Double
    var loggedAt: Date

    init(date: Date, weightKg: Double) {
        self.date = Calendar.current.startOfDay(for: date)
        self.weightKg = weightKg
        self.loggedAt = Date()
    }
}

enum WeightLogStore {
    static func upsert(context: ModelContext, date: Date, weightKg: Double, profile: UserProfile) {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)

        let descriptor = FetchDescriptor<WeightLog>()
        let existing = (try? context.fetch(descriptor))?.first { log in
            calendar.isDate(log.date, inSameDayAs: day)
        }

        if let existing {
            existing.weightKg = weightKg
            existing.loggedAt = Date()
        } else {
            context.insert(WeightLog(date: day, weightKg: weightKg))
        }

        if calendar.isDateInToday(day) || day <= calendar.startOfDay(for: Date()) {
            profile.weightKg = weightKg
        }
    }

    static func logFor(date: Date, logs: [WeightLog], calendar: Calendar = .current) -> WeightLog? {
        logs.first { calendar.isDate($0.date, inSameDayAs: date) }
    }

    static func latestLog(onOrBefore date: Date, logs: [WeightLog], calendar: Calendar = .current) -> WeightLog? {
        let day = calendar.startOfDay(for: date)
        return logs
            .filter { calendar.startOfDay(for: $0.date) <= day }
            .max(by: { $0.date < $1.date })
    }
}

enum EffectiveWeightSource {
    case loggedToday
    case loggedPast
    case projected
    case profile
}

struct EffectiveWeight {
    let weightKg: Double
    let source: EffectiveWeightSource

    var isProjected: Bool {
        source == .projected || source == .profile
    }

    var label: String {
        switch source {
        case .loggedToday: return "오늘 측정"
        case .loggedPast: return "측정값"
        case .projected: return "예측값"
        case .profile: return "프로필 기준"
        }
    }
}

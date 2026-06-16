import Foundation

struct DailySummary {
    let caloriesConsumed: Int
    let caloriesBurned: Int
    let tdee: Double
    let netBalance: Double
    let trend: WeightTrend

    var remainingCalories: Int {
        Int(tdee) - caloriesConsumed + caloriesBurned
    }
}

/// 예측·트렌드에 쓰는 기준일 (오늘 기록이 없으면 어제 등 최근 기록 사용)
struct ProjectionBasis {
    let summary: DailySummary
    let referenceDate: Date?
    let usesTodayRecords: Bool

    var netBalance: Double { summary.netBalance }

    var forecastTitle: String {
        guard let referenceDate else { return "유지한다면" }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if calendar.isDate(referenceDate, inSameDayAs: today) {
            return "오늘처럼 먹으면"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
           calendar.isDate(referenceDate, inSameDayAs: yesterday) {
            return "어제처럼 먹으면"
        }
        let days = calendar.dateComponents([.day], from: referenceDate, to: today).day ?? 0
        return "\(days)일 전처럼 먹으면"
    }

    var basisCaption: String {
        guard let referenceDate else {
            return "최근 기록 없음 · 유지 가정"
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if calendar.isDate(referenceDate, inSameDayAs: today) {
            return "오늘 기록 기준"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
           calendar.isDate(referenceDate, inSameDayAs: yesterday) {
            return "어제 식사·운동 기준"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일"
        return "\(formatter.string(from: referenceDate)) 기록 기준"
    }

    var trendDescription: String {
        let prefix: String
        if usesTodayRecords {
            prefix = "오늘"
        } else if let referenceDate,
                  let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: Date())),
                  Calendar.current.isDate(referenceDate, inSameDayAs: yesterday) {
            prefix = "어제"
        } else {
            prefix = "최근"
        }

        switch summary.trend {
        case .gaining:
            return "\(prefix) 칼로리가 초과되어 체중이 늘 가능성이 있어요"
        case .losing:
            return "\(prefix) 칼로리가 부족하여 체중이 줄 가능성이 있어요"
        case .maintaining:
            return "\(prefix) 칼로리가 균형을 이루고 있어요"
        }
    }
}

enum CalorieCalculator {
    /// Mifflin-St Jeor 공식 (기초대사량 BMR)
    static func bmr(weightKg: Double, heightCm: Double, gender: Gender, age: Int) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(age)
        switch gender {
        case .male: return base + 5
        case .female: return base - 161
        }
    }

    /// 하루 소모 칼로리 (TDEE)
    static func tdee(bmr: Double, activityLevel: ActivityLevel) -> Double {
        bmr * activityLevel.multiplier
    }

    /// 1kg 체중 변화 ≈ 7,700 kcal
    static let caloriesPerKg: Double = 7700

    static func dailySummary(
        profile: UserProfile,
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        date: Date = Date()
    ) -> DailySummary {
        let calendar = Calendar.current
        let dayFood = foodEntries.filter { calendar.isDate($0.date, inSameDayAs: date) }
        let dayExercise = exerciseEntries.filter { calendar.isDate($0.date, inSameDayAs: date) }

        let consumed = dayFood.reduce(0) { $0 + $1.calories }
        let burned = dayExercise.reduce(0) { $0 + $1.caloriesBurned }
        let tdee = profile.tdee

        // 순 칼로리 = 섭취 - (기초소모 + 운동소모)
        // 양수면 증량, 음수면 감량
        let netBalance = Double(consumed) - tdee - Double(burned)
        let trend = determineTrend(netBalance: netBalance)

        return DailySummary(
            caloriesConsumed: consumed,
            caloriesBurned: burned,
            tdee: tdee,
            netBalance: netBalance,
            trend: trend
        )
    }

    static func hasRecord(
        on date: Date,
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        calendar: Calendar = .current
    ) -> Bool {
        foodEntries.contains { calendar.isDate($0.date, inSameDayAs: date) }
            || exerciseEntries.contains { calendar.isDate($0.date, inSameDayAs: date) }
    }

    /// 오늘 기록이 있으면 오늘, 없으면 어제 → 최근 7일 중 기록일, 없으면 유지 가정
    static func projectionBasis(
        profile: UserProfile,
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        calendar: Calendar = .current
    ) -> ProjectionBasis {
        let today = calendar.startOfDay(for: Date())

        if hasRecord(on: today, foodEntries: foodEntries, exerciseEntries: exerciseEntries) {
            let summary = dailySummary(
                profile: profile,
                foodEntries: foodEntries,
                exerciseEntries: exerciseEntries,
                date: today
            )
            return ProjectionBasis(summary: summary, referenceDate: today, usesTodayRecords: true)
        }

        for daysAgo in 1...7 {
            guard let date = calendar.date(byAdding: .day, value: -daysAgo, to: today) else { continue }
            if hasRecord(on: date, foodEntries: foodEntries, exerciseEntries: exerciseEntries) {
                let summary = dailySummary(
                    profile: profile,
                    foodEntries: foodEntries,
                    exerciseEntries: exerciseEntries,
                    date: date
                )
                return ProjectionBasis(summary: summary, referenceDate: date, usesTodayRecords: false)
            }
        }

        let tdee = profile.tdee
        let maintenanceSummary = DailySummary(
            caloriesConsumed: Int(tdee),
            caloriesBurned: 0,
            tdee: tdee,
            netBalance: 0,
            trend: .maintaining
        )
        return ProjectionBasis(summary: maintenanceSummary, referenceDate: nil, usesTodayRecords: false)
    }

    static func determineTrend(netBalance: Double, threshold: Double = 200) -> WeightTrend {
        if netBalance > threshold {
            return .gaining
        } else if netBalance < -threshold {
            return .losing
        } else {
            return .maintaining
        }
    }

    static func estimatedWeeklyWeightChange(netBalancePerDay: Double) -> Double {
        // 주간 체중 변화 (kg)
        (netBalancePerDay * 7) / caloriesPerKg
    }

    static func weightChangeKg(netCalories: Double) -> Double {
        netCalories / caloriesPerKg
    }

    static func netBalanceForProjection(
        on date: Date,
        profile: UserProfile,
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        today: Date,
        calendar: Calendar = .current
    ) -> Double {
        if hasRecord(on: date, foodEntries: foodEntries, exerciseEntries: exerciseEntries, calendar: calendar) {
            return dailySummary(
                profile: profile,
                foodEntries: foodEntries,
                exerciseEntries: exerciseEntries,
                date: date
            ).netBalance
        }
        if calendar.isDate(date, inSameDayAs: today) {
            return projectionBasis(
                profile: profile,
                foodEntries: foodEntries,
                exerciseEntries: exerciseEntries,
                calendar: calendar
            ).netBalance
        }
        return 0
    }

    static func effectiveWeight(
        on date: Date,
        profile: UserProfile,
        weightLogs: [WeightLog],
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        calendar: Calendar = .current
    ) -> EffectiveWeight {
        let day = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: Date())

        if let log = WeightLogStore.logFor(date: day, logs: weightLogs, calendar: calendar) {
            let source: EffectiveWeightSource = calendar.isDate(day, inSameDayAs: today) ? .loggedToday : .loggedPast
            return EffectiveWeight(weightKg: log.weightKg, source: source)
        }

        guard let anchor = WeightLogStore.latestLog(onOrBefore: day, logs: weightLogs, calendar: calendar) else {
            return EffectiveWeight(weightKg: profile.weightKg, source: .profile)
        }

        let anchorDay = calendar.startOfDay(for: anchor.date)
        if calendar.isDate(anchorDay, inSameDayAs: day) {
            return EffectiveWeight(weightKg: anchor.weightKg, source: .loggedPast)
        }

        var weight = anchor.weightKg
        var cursor = calendar.date(byAdding: .day, value: 1, to: anchorDay)!
        while cursor <= day {
            let net = netBalanceForProjection(
                on: cursor,
                profile: profile,
                foodEntries: foodEntries,
                exerciseEntries: exerciseEntries,
                today: today,
                calendar: calendar
            )
            weight += weightChangeKg(netCalories: net)
            cursor = calendar.date(byAdding: .day, value: 1, to: cursor)!
        }

        return EffectiveWeight(weightKg: weight, source: .projected)
    }

    /// 월별 날짜마다 예상 몸무게 계산
    /// - 몸무게: 측정 기록 우선, 없으면 칼로리 기록으로 예측
    /// - 미래: 최근 식사·운동 패턴을 매일 반복한다고 가정
    static func weightProjections(
        profile: UserProfile,
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        weightLogs: [WeightLog],
        month: Date
    ) -> [WeightProjectionDay] {
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: month) else {
            return []
        }

        let today = calendar.startOfDay(for: Date())
        let basis = projectionBasis(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            calendar: calendar
        )
        let patternNet = basis.netBalance
        let effectiveToday = effectiveWeight(
            on: today,
            profile: profile,
            weightLogs: weightLogs,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            calendar: calendar
        )

        func hasFoodExerciseRecord(on date: Date) -> Bool {
            Self.hasRecord(on: date, foodEntries: foodEntries, exerciseEntries: exerciseEntries, calendar: calendar)
        }

        func netBalance(on date: Date) -> Double {
            netBalanceForProjection(
                on: date,
                profile: profile,
                foodEntries: foodEntries,
                exerciseEntries: exerciseEntries,
                today: today,
                calendar: calendar
            )
        }

        var weightByDay: [Date: Double] = [:]
        var weightLoggedByDay: [Date: Bool] = [:]
        weightByDay[today] = effectiveToday.weightKg
        weightLoggedByDay[today] = WeightLogStore.logFor(date: today, logs: weightLogs, calendar: calendar) != nil

        var day = calendar.date(byAdding: .day, value: 1, to: today)!
        var forwardWeight = effectiveToday.weightKg
        while day < monthInterval.end {
            forwardWeight += weightChangeKg(netCalories: patternNet)
            if day >= monthInterval.start {
                weightByDay[day] = forwardWeight
                weightLoggedByDay[day] = false
            }
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        }

        day = calendar.date(byAdding: .day, value: -1, to: today)!
        var backwardWeight = effectiveToday.weightKg
        while day >= monthInterval.start {
            if let log = WeightLogStore.logFor(date: day, logs: weightLogs, calendar: calendar) {
                weightByDay[day] = log.weightKg
                weightLoggedByDay[day] = true
                backwardWeight = log.weightKg
            } else {
                let net = netBalance(on: day)
                backwardWeight -= weightChangeKg(netCalories: net)
                weightByDay[day] = backwardWeight
                weightLoggedByDay[day] = false
            }
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }

        var results: [WeightProjectionDay] = []
        day = monthInterval.start
        while day < monthInterval.end {
            guard let weight = weightByDay[day] else {
                day = calendar.date(byAdding: .day, value: 1, to: day)!
                continue
            }

            let isToday = calendar.isDate(day, inSameDayAs: today)
            let isFuture = day > today
            let todayHasRecords = hasFoodExerciseRecord(on: today)
            let isWeightLogged = weightLoggedByDay[day] ?? false

            let netCalories: Double?
            let trend: WeightTrend?
            let hasRecordForDay: Bool

            if isFuture {
                netCalories = patternNet
                trend = determineTrend(netBalance: patternNet)
                hasRecordForDay = false
            } else if isToday {
                if todayHasRecords {
                    let net = netBalance(on: day)
                    netCalories = net
                    trend = determineTrend(netBalance: net)
                    hasRecordForDay = true
                } else {
                    netCalories = nil
                    trend = nil
                    hasRecordForDay = false
                }
            } else if hasFoodExerciseRecord(on: day) {
                let net = netBalance(on: day)
                netCalories = net
                trend = determineTrend(netBalance: net)
                hasRecordForDay = true
            } else {
                netCalories = nil
                trend = nil
                hasRecordForDay = false
            }

            results.append(WeightProjectionDay(
                date: day,
                projectedWeightKg: weight,
                netCalories: netCalories,
                trend: trend,
                isProjection: isFuture,
                isToday: isToday,
                hasRecord: hasRecordForDay,
                isWeightLogged: isWeightLogged
            ))
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        }

        return results
    }

    static func projectedWeight(
        from currentWeight: Double,
        daysAhead: Int,
        dailyNetCalories: Double
    ) -> Double {
        currentWeight + weightChangeKg(netCalories: dailyNetCalories * Double(daysAhead))
    }
}

struct WeightProjectionDay: Identifiable {
    let date: Date
    let projectedWeightKg: Double
    let netCalories: Double?
    let trend: WeightTrend?
    let isProjection: Bool
    let isToday: Bool
    let hasRecord: Bool
    let isWeightLogged: Bool

    var id: Date { date }
}

import SwiftUI
import SwiftData

struct DashboardView: View {
    @Query private var profiles: [UserProfile]
    @Query(sort: \FoodEntry.date, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: \ExerciseEntry.date, order: .reverse) private var exerciseEntries: [ExerciseEntry]
    @Query(sort: \WeightLog.date, order: .reverse) private var weightLogs: [WeightLog]
    @Query private var groups: [FitnessGroup]

    @Environment(\.modelContext) private var modelContext

    @State private var showWeightSheet = false
    @State private var selectedDate = Calendar.current.startOfDay(for: Date())

    private var profile: UserProfile? { profiles.first }

    private var isViewingToday: Bool {
        Calendar.current.isDateInToday(selectedDate)
    }

    private var dayLabel: String {
        selectedDate.dayLabel
    }

    private var selectedSummary: DailySummary? {
        guard let profile else { return nil }
        return CalorieCalculator.dailySummary(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            date: selectedDate
        )
    }

    private var projectionBasis: ProjectionBasis? {
        guard let profile, isViewingToday else { return nil }
        return CalorieCalculator.projectionBasis(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        )
    }

    private var effectiveWeightForSelectedDay: EffectiveWeight? {
        guard let profile else { return nil }
        return CalorieCalculator.effectiveWeight(
            on: selectedDate,
            profile: profile,
            weightLogs: weightLogs,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        )
    }

    private var todayEffectiveWeight: EffectiveWeight? {
        guard let profile else { return nil }
        return CalorieCalculator.effectiveWeight(
            on: Date(),
            profile: profile,
            weightLogs: weightLogs,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        )
    }

    private var selectedFoodEntries: [FoodEntry] {
        let calendar = Calendar.current
        return foodEntries.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var selectedExerciseEntries: [ExerciseEntry] {
        let calendar = Calendar.current
        return exerciseEntries.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var hasDayRecords: Bool {
        !selectedFoodEntries.isEmpty || !selectedExerciseEntries.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let profile, let summary = selectedSummary, let dayWeight = effectiveWeightForSelectedDay {
                    VStack(spacing: 24) {
                        datePickerSection
                        weightSection(weight: dayWeight)
                        trendSection(summary: summary)
                        calorieRingSection(profile: profile, summary: summary)
                        statsGrid(profile: profile, summary: summary)
                        dayDetailSection
                        if isViewingToday, let basis = projectionBasis, let todayWeight = todayEffectiveWeight {
                            forecastPreview(profile: profile, basis: basis, currentWeight: todayWeight.weightKg)
                            goalSection(profile: profile, currentWeight: todayWeight.weightKg)
                        }
                    }
                    .padding()
                } else {
                    ContentUnavailableView(
                        "프로필 없음",
                        systemImage: "person.crop.circle.badge.questionmark",
                        description: Text("프로필을 먼저 설정해주세요")
                    )
                }
            }
            .navigationTitle(isViewingToday ? "오늘의 밸런스" : "\(dayLabel) 밸런스")
            .onAppear { syncGroupsIfToday() }
            .sheet(isPresented: $showWeightSheet) {
                if let profile, let weight = effectiveWeightForSelectedDay {
                    LogWeightSheet(
                        profile: profile,
                        initialWeight: weight.weightKg,
                        selectedDate: selectedDate
                    )
                }
            }
        }
    }

    private var datePickerSection: some View {
        VStack(spacing: 0) {
            DayPickerHeader(selectedDate: $selectedDate)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func weightSection(weight: EffectiveWeight) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(isViewingToday ? "현재 몸무게" : "\(dayLabel) 몸무게")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(String(format: "%.1f", weight.weightKg)) kg")
                    .font(.title.bold())
                Text(weight.label)
                    .font(.caption)
                    .foregroundStyle(weight.isProjected ? .purple : .green)
            }
            Spacer()
            Button {
                showWeightSheet = true
            } label: {
                Label("기록", systemImage: "scalemass.fill")
                    .font(.subheadline.bold())
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func trendSection(summary: DailySummary) -> some View {
        VStack(spacing: 12) {
            if hasDayRecords {
                // 선택한 날에 실제 기록이 있을 때 — 그 날의 실제 트렌드
                TrendBadge(trend: summary.trend)
                Text(trendDescription(for: summary))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                let weeklyChange = CalorieCalculator.estimatedWeeklyWeightChange(netBalancePerDay: summary.netBalance)
                if abs(weeklyChange) > 0.01 {
                    Text("이 속도면 주당 약 \(String(format: "%+.2f", weeklyChange))kg")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if isViewingToday, let basis = projectionBasis, basis.referenceDate != nil {
                // 오늘 기록은 없지만 최근 기록이 있어 그 패턴으로 추정
                TrendBadge(trend: basis.summary.trend)
                Text(basis.trendDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text(basis.basisCaption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if isViewingToday {
                // 오늘도 최근에도 기록이 없음 — 중립(유지)으로 안내
                TrendBadge(trend: .maintaining)
                Text("아직 기록이 없어요. 식사·운동을 기록하면 증량/감량을 예측해드려요.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("기록 없음")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text("\(dayLabel) 식사·운동 기록이 없어요. 식사/운동 탭에서 추가할 수 있어요.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func trendDescription(for summary: DailySummary) -> String {
        let prefix = isViewingToday ? "오늘" : dayLabel
        switch summary.trend {
        case .gaining:
            return "\(prefix) 칼로리가 초과되어 체중이 늘 가능성이 있어요"
        case .losing:
            return "\(prefix) 칼로리가 부족하여 체중이 줄 가능성이 있어요"
        case .maintaining:
            return "\(prefix) 칼로리가 균형을 이루고 있어요"
        }
    }

    private func calorieRingSection(profile: UserProfile, summary: DailySummary) -> some View {
        VStack(spacing: 8) {
            CalorieRing(
                consumed: summary.caloriesConsumed,
                target: Int(profile.tdee),
                burned: summary.caloriesBurned
            )
            if hasDayRecords || isViewingToday {
                Text(summary.remainingCalories >= 0
                     ? "남은 칼로리: \(summary.remainingCalories) kcal"
                     : "초과: \(abs(summary.remainingCalories)) kcal")
                    .font(.subheadline)
                    .foregroundStyle(summary.remainingCalories >= 0 ? .green : .orange)
            }
        }
    }

    private func statsGrid(profile: UserProfile, summary: DailySummary) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(title: "섭취", value: "\(summary.caloriesConsumed) kcal", icon: "fork.knife", color: .orange)
            StatCard(title: "운동 소모", value: "\(summary.caloriesBurned) kcal", icon: "figure.run", color: .green)
            StatCard(title: "기초소모", value: "\(Int(summary.tdee)) kcal", icon: "flame.fill", color: .red)
            StatCard(
                title: "순 칼로리",
                value: "\(Int(summary.netBalance)) kcal",
                icon: "equal.circle.fill",
                color: Color.trendColor(summary.trend)
            )
        }
    }

    @ViewBuilder
    private var dayDetailSection: some View {
        if hasDayRecords {
            VStack(alignment: .leading, spacing: 16) {
                Text("\(dayLabel) 상세")
                    .font(.headline)

                if !selectedFoodEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("식사", systemImage: "fork.knife")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)

                        ForEach(selectedFoodEntries) { entry in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name)
                                    Text(entry.mealType.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(entry.calories) kcal")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }

                if !selectedExerciseEntries.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("운동", systemImage: "figure.run")
                            .font(.subheadline.bold())
                            .foregroundStyle(.green)

                        ForEach(selectedExerciseEntries) { entry in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name)
                                    Text("\(entry.durationMinutes)분")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("-\(entry.caloriesBurned) kcal")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func forecastPreview(profile: UserProfile, basis: ProjectionBasis, currentWeight: Double) -> some View {
        let tomorrow = CalorieCalculator.projectedWeight(
            from: currentWeight,
            daysAhead: 1,
            dailyNetCalories: basis.netBalance
        )
        let diff = tomorrow - currentWeight

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundStyle(.purple)
                Text(basis.forecastTitle)
                    .font(.headline)
            }

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("내일 예상")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(String(format: "%.1f", tomorrow)) kg")
                        .font(.title2.bold())
                }
                Spacer()
                Text(diff == 0 ? "변화 없음" : String(format: "%+.2f kg", diff))
                    .font(.subheadline.bold())
                    .foregroundStyle(diff > 0 ? .orange : diff < 0 ? .green : .secondary)
            }

            Text(basis.basisCaption)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("예측 탭에서 캘린더로 더 많은 날짜를 확인하세요")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.purple.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func goalSection(profile: UserProfile, currentWeight: Double) -> some View {
        let toGoal = profile.targetWeightKg - currentWeight
        let goalText: String = {
            if abs(toGoal) < 0.1 { return "목표 달성!" }
            return toGoal > 0
                ? "\(String(format: "%.1f", toGoal))kg 증량 필요"
                : "\(String(format: "%.1f", abs(toGoal)))kg 감량 필요"
        }()

        return VStack(alignment: .leading, spacing: 12) {
            Text("목표 진행")
                .font(.headline)

            HStack {
                VStack(alignment: .leading) {
                    Text("현재")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(String(format: "%.1f", currentWeight)) kg")
                        .font(.title2.bold())
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                Spacer()
                VStack(alignment: .trailing) {
                    Text("목표")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(String(format: "%.1f", profile.targetWeightKg)) kg")
                        .font(.title2.bold())
                        .foregroundStyle(.blue)
                }
            }

            let progress = goalProgress(profile: profile, currentWeight: currentWeight)
            ProgressView(value: progress)
                .tint(.blue)

            Text(goalText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func goalProgress(profile: UserProfile, currentWeight: Double) -> Double {
        let start = weightLogs.map(\.weightKg).min() ?? profile.weightKg
        let target = profile.targetWeightKg
        let total = abs(target - start)
        guard total > 0.1 else { return 1.0 }
        let remaining = abs(target - currentWeight)
        return max(0, min(1, 1 - remaining / total))
    }

    private func syncGroupsIfToday() {
        guard isViewingToday, let profile else { return }
        let manager = GroupManager(modelContext: modelContext)
        let myGroups = groups.filter { $0.memberID == AppIdentity.memberID }
        let targets = myGroups.isEmpty ? Array(groups.prefix(1)) : myGroups
        Task {
            for group in targets {
                await manager.syncSummary(
                    for: Date(),
                    group: group,
                    profile: profile,
                    foodEntries: foodEntries,
                    exerciseEntries: exerciseEntries,
                    weightLogs: weightLogs
                )
            }
        }
    }
}

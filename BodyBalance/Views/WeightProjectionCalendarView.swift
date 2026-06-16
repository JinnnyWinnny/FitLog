import SwiftUI
import SwiftData

struct WeightProjectionCalendarView: View {
    @Query private var profiles: [UserProfile]
    @Query(sort: \FoodEntry.date, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: \ExerciseEntry.date, order: .reverse) private var exerciseEntries: [ExerciseEntry]
    @Query(sort: \WeightLog.date, order: .reverse) private var weightLogs: [WeightLog]

    @State private var displayedMonth = Date()
    @State private var selectedDay: WeightProjectionDay?
    @State private var showWeightSheet = false

    private var profile: UserProfile? { profiles.first }

    private var projections: [WeightProjectionDay] {
        guard let profile else { return [] }
        return CalorieCalculator.weightProjections(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            weightLogs: weightLogs,
            month: displayedMonth
        )
    }

    private var projectionBasis: ProjectionBasis? {
        guard let profile else { return nil }
        return CalorieCalculator.projectionBasis(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        )
    }

    private var effectiveWeight: EffectiveWeight? {
        guard let profile else { return nil }
        return CalorieCalculator.effectiveWeight(
            on: Date(),
            profile: profile,
            weightLogs: weightLogs,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        )
    }

    private var todaySummary: DailySummary? {
        guard let profile else { return nil }
        return CalorieCalculator.dailySummary(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        )
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]

    var body: some View {
        NavigationStack {
            ScrollView {
                if let profile, let summary = todaySummary, let basis = projectionBasis, let weight = effectiveWeight {
                    VStack(spacing: 20) {
                        projectionSummaryCard(profile: profile, basis: basis, currentWeight: weight.weightKg, weightLabel: weight.label)
                        monthNavigator
                        calendarGrid
                        legend
                    }
                    .padding()
                } else {
                    ContentUnavailableView(
                        "프로필 없음",
                        systemImage: "calendar",
                        description: Text("프로필을 먼저 설정해주세요")
                    )
                }
            }
            .navigationTitle("몸무게 예측")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showWeightSheet = true
                    } label: {
                        Image(systemName: "scalemass.fill")
                    }
                }
            }
            .sheet(isPresented: $showWeightSheet) {
                if let profile, let weight = effectiveWeight {
                    LogWeightSheet(profile: profile, initialWeight: weight.weightKg)
                }
            }
            .sheet(item: $selectedDay) { day in
                DayDetailSheet(day: day, targetWeight: profile?.targetWeightKg ?? 0)
            }
        }
    }

    private func projectionSummaryCard(
        profile: UserProfile,
        basis: ProjectionBasis,
        currentWeight: Double,
        weightLabel: String
    ) -> some View {
        let tomorrow = CalorieCalculator.projectedWeight(
            from: currentWeight,
            daysAhead: 1,
            dailyNetCalories: basis.netBalance
        )
        let weekLater = CalorieCalculator.projectedWeight(
            from: currentWeight,
            daysAhead: 7,
            dailyNetCalories: basis.netBalance
        )
        let monthLater = CalorieCalculator.projectedWeight(
            from: currentWeight,
            daysAhead: 30,
            dailyNetCalories: basis.netBalance
        )

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(.purple)
                Text(basis.forecastTitle)
                    .font(.headline)
            }

            HStack(spacing: 0) {
                quickForecast(label: "내일", weight: tomorrow, current: currentWeight)
                Divider().frame(height: 40)
                quickForecast(label: "7일 후", weight: weekLater, current: currentWeight)
                Divider().frame(height: 40)
                quickForecast(label: "30일 후", weight: monthLater, current: currentWeight)
            }

            Text("현재 \(String(format: "%.1f", currentWeight)) kg (\(weightLabel))")
                .font(.caption)
                .foregroundStyle(.secondary)

            if basis.usesTodayRecords {
                Text("하루 순 칼로리 \(Int(basis.netBalance) >= 0 ? "+" : "")\(Int(basis.netBalance)) kcal 기준 (오늘 기록)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("하루 순 칼로리 \(Int(basis.netBalance) >= 0 ? "+" : "")\(Int(basis.netBalance)) kcal 기준 · \(basis.basisCaption)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func quickForecast(label: String, weight: Double, current: Double) -> some View {
        let diff = weight - current
        return VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(String(format: "%.1f", weight))
                .font(.title3.bold())
            Text(diff == 0 ? "±0.0" : String(format: "%+.1f", diff))
                .font(.caption2)
                .foregroundStyle(diff > 0 ? .orange : diff < 0 ? .green : .secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var monthNavigator: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.title2)
            }

            Spacer()

            Text(monthTitle)
                .font(.title2.bold())

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
            }
        }
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy년 M월"
        return formatter.string(from: displayedMonth)
    }

    private var calendarGrid: some View {
        VStack(spacing: 8) {
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(weekdays, id: \.self) { day in
                    Text(day)
                        .font(.caption.bold())
                        .foregroundStyle(day == "일" ? .red : day == "토" ? .blue : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(leadingBlankDays, id: \.self) { _ in
                    Color.clear.frame(height: 72)
                }

                ForEach(projections) { day in
                    CalendarDayCell(day: day)
                        .onTapGesture { selectedDay = day }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var leadingBlankDays: [Int] {
        let calendar = Calendar.current
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: displayedMonth)) else {
            return []
        }
        let weekday = calendar.component(.weekday, from: monthStart)
        return Array(repeating: 0, count: weekday - 1)
    }

    private var legend: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("몸무게 측정일: 실제 기록", systemImage: "scalemass.fill")
            Label("최근 기록 기준 예측 (오늘 기록 없으면 어제)", systemImage: "arrow.right.circle")
            Label("기록 있는 날: 실제 섭취·운동 반영", systemImage: "checkmark.circle")
            Label("기록 없는 과거: 유지 가정", systemImage: "minus.circle")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.tertiarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func shiftMonth(by value: Int) {
        if let newMonth = Calendar.current.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = newMonth
        }
    }
}

struct CalendarDayCell: View {
    let day: WeightProjectionDay

    private var dayNumber: String {
        "\(Calendar.current.component(.day, from: day.date))"
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(dayNumber)
                .font(.caption.bold())
                .foregroundStyle(day.isToday ? .white : .primary)

            Text(String(format: "%.1f", day.projectedWeightKg))
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(day.isToday ? .white : weightColor)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            if let trend = day.trend {
                Circle()
                    .fill(Color.trendColor(trend))
                    .frame(width: 6, height: 6)
            } else if day.isWeightLogged {
                Image(systemName: "scalemass.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(day.isToday ? .white.opacity(0.9) : .blue)
            } else {
                Circle()
                    .fill(Color.clear)
                    .frame(width: 6, height: 6)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 72)
        .background(backgroundStyle)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            if day.isProjection {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4]))
                    .foregroundStyle(.purple.opacity(0.4))
            }
        }
    }

    private var weightColor: Color {
        if day.isProjection { return .purple }
        if day.hasRecord, let trend = day.trend { return Color.trendColor(trend) }
        return .secondary
    }

    @ViewBuilder
    private var backgroundStyle: some View {
        if day.isToday {
            Color.blue
        } else if day.isProjection {
            Color.purple.opacity(0.08)
        } else {
            Color(.systemBackground)
        }
    }
}

struct DayDetailSheet: View {
    let day: WeightProjectionDay
    let targetWeight: Double

    @Environment(\.dismiss) private var dismiss

    private var dateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 (EEEE)"
        return formatter.string(from: day.date)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text("예상 몸무게")
                        Spacer()
                        Text(String(format: "%.1f kg", day.projectedWeightKg))
                            .font(.title2.bold())
                    }

                    if let trend = day.trend {
                        HStack {
                            Text("상태")
                            Spacer()
                            TrendBadge(trend: trend)
                        }
                    }

                    if day.isWeightLogged {
                        LabeledContent("몸무게", value: "측정 기록")
                    } else if day.isProjection || day.isToday {
                        LabeledContent("몸무게", value: "예측값")
                    }
                }

                if let net = day.netCalories {
                    Section("칼로리") {
                        LabeledContent("순 칼로리", value: "\(Int(net) >= 0 ? "+" : "")\(Int(net)) kcal")
                        LabeledContent("체중 변화", value: String(
                            format: "%+.2f kg",
                            CalorieCalculator.weightChangeKg(netCalories: net)
                        ))
                    }
                }

                Section("목표") {
                    let diff = targetWeight - day.projectedWeightKg
                    LabeledContent("목표 몸무게", value: String(format: "%.1f kg", targetWeight))
                    LabeledContent("목표까지", value: abs(diff) < 0.1
                        ? "달성!"
                        : String(format: "%+.1f kg", diff))
                }

                Section {
                    if day.isToday {
                        Text("오늘 몸무게입니다. 측정 기록이 없으면 칼로리 기록으로 예측합니다.")
                    } else if day.isProjection {
                        Text("최근 식사·운동 패턴과 몸무게 기록을 바탕으로 한 예상 몸무게입니다.")
                    } else if day.hasRecord {
                        Text("해당 날짜의 실제 식사·운동 기록을 반영했습니다.")
                    } else {
                        Text("기록이 없어 체중 유지로 가정했습니다.")
                    }
                }
            }
            .navigationTitle(dateText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

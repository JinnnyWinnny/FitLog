import SwiftUI

extension Color {
    static func trendColor(_ trend: WeightTrend) -> Color {
        switch trend {
        case .gaining: return .orange
        case .losing: return .green
        case .maintaining: return .blue
        }
    }
}

struct TrendBadge: View {
    let trend: WeightTrend

    var body: some View {
        HStack(spacing: 6) {
            Text(trend.emoji)
            Text(trend.rawValue)
                .fontWeight(.bold)
        }
        .font(.title2)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.trendColor(trend).opacity(0.15))
        .foregroundStyle(Color.trendColor(trend))
        .clipShape(Capsule())
    }
}

struct CalorieRing: View {
    let consumed: Int
    let target: Int
    let burned: Int

    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(Double(consumed) / Double(target), 1.5)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: 16)
            Circle()
                .trim(from: 0, to: min(progress, 1.0))
                .stroke(
                    progress > 1 ? Color.orange : Color.green,
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: consumed)

            VStack(spacing: 4) {
                Text("\(consumed)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                Text("/ \(target) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if burned > 0 {
                    Text("운동 -\(burned)")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
            }
        }
        .frame(width: 180, height: 180)
    }
}

struct DayPickerHeader: View {
    @Binding var selectedDate: Date

    private var canGoForward: Bool {
        !Calendar.current.isDateInToday(selectedDate)
    }

    var body: some View {
        HStack {
            Button {
                if let previous = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) {
                    selectedDate = previous
                }
            } label: {
                Image(systemName: "chevron.left")
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderless)

            VStack(spacing: 2) {
                DatePicker("", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .environment(\.locale, Locale(identifier: "ko_KR"))
                Text(selectedDate.weekdayLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)

            Button {
                if canGoForward,
                   let next = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) {
                    selectedDate = next
                }
            } label: {
                Image(systemName: "chevron.right")
                    .fontWeight(.semibold)
            }
            .buttonStyle(.borderless)
            .disabled(!canGoForward)
        }
    }
}

extension Date {
    var dayLabel: String {
        if Calendar.current.isDateInToday(self) {
            return "오늘"
        }
        if Calendar.current.isDateInYesterday(self) {
            return "어제"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 (E)"
        return formatter.string(from: self)
    }

    /// 날짜 선택기 아래에 보여줄 요일 라벨 (예: "오늘 · 일요일", "월요일")
    var weekdayLabel: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "EEEE"
        let weekday = formatter.string(from: self)
        if Calendar.current.isDateInToday(self) {
            return "오늘 · \(weekday)"
        }
        if Calendar.current.isDateInYesterday(self) {
            return "어제 · \(weekday)"
        }
        return weekday
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title3.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
    }
}

struct LogWeightSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let profile: UserProfile
    let initialWeight: Double
    let selectedDate: Date

    @State private var logDate: Date
    @State private var weightText: String

    init(profile: UserProfile, initialWeight: Double, selectedDate: Date = Date()) {
        self.profile = profile
        self.initialWeight = initialWeight
        self.selectedDate = selectedDate
        _logDate = State(initialValue: selectedDate)
        _weightText = State(initialValue: String(format: "%.1f", initialWeight))
    }

    private var isValid: Bool {
        guard let value = Double(weightText.trimmingCharacters(in: .whitespaces)) else { return false }
        return value > 0
    }

    private var dateLabel: String {
        if Calendar.current.isDateInToday(logDate) {
            return "오늘"
        }
        return logDate.formatted(date: .abbreviated, time: .omitted)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("기록 날짜") {
                    DatePicker("날짜", selection: $logDate, in: ...Date(), displayedComponents: .date)
                    Text("\(dateLabel) 몸무게를 기록합니다")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("몸무게") {
                    HStack {
                        TextField("몸무게", text: $weightText)
                            .keyboardType(.decimalPad)
                        Text("kg")
                    }
                }
            }
            .navigationTitle("몸무게 기록")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { save() }
                        .disabled(!isValid)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        guard let weight = Double(weightText.trimmingCharacters(in: .whitespaces)) else { return }
        WeightLogStore.upsert(context: modelContext, date: logDate, weightKg: weight, profile: profile)
        dismiss()
    }
}

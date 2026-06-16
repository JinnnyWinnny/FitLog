import SwiftUI
import SwiftData

struct HealthWorkoutImportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var allExerciseEntries: [ExerciseEntry]

    let selectedDate: Date

    @StateObject private var healthService = HealthKitWorkoutService.shared
    @State private var workouts: [HealthWorkoutItem] = []
    @State private var selectedIDs: Set<UUID> = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var importedUUIDs: Set<String> {
        Set(allExerciseEntries.compactMap(\.healthKitWorkoutUUID))
    }

    private var importableWorkouts: [HealthWorkoutItem] {
        workouts.filter { !importedUUIDs.contains($0.id.uuidString) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !healthService.isAvailable {
                    ContentUnavailableView(
                        "Health 사용 불가",
                        systemImage: "heart.slash",
                        description: Text("이 기기에서는 Apple Health를 사용할 수 없습니다.")
                    )
                } else if isLoading {
                    ProgressView("Apple Health에서 운동 불러오는 중…")
                } else if let errorMessage {
                    ContentUnavailableView(
                        "불러오기 실패",
                        systemImage: "exclamationmark.triangle",
                        description: Text(errorMessage)
                    )
                } else if workouts.isEmpty {
                    ContentUnavailableView(
                        "운동 기록 없음",
                        systemImage: "figure.run",
                        description: Text("\(selectedDate.dayLabel) Apple Health에 저장된 운동이 없어요.")
                    )
                } else if importableWorkouts.isEmpty {
                    ContentUnavailableView(
                        "가져올 기록 없음",
                        systemImage: "checkmark.circle",
                        description: Text("\(selectedDate.dayLabel) 운동은 이미 모두 가져왔어요.")
                    )
                } else {
                    List {
                        Section {
                            Text("\(selectedDate.dayLabel) Apple Health 운동 \(importableWorkouts.count)개")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Section("가져올 운동") {
                            ForEach(importableWorkouts) { workout in
                                workoutRow(workout)
                            }
                        }

                        if !alreadyImportedWorkouts.isEmpty {
                            Section("이미 가져온 운동") {
                                ForEach(alreadyImportedWorkouts) { workout in
                                    workoutRow(workout, disabled: true)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Apple Health")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("가져오기") { importSelected() }
                        .disabled(selectedIDs.isEmpty)
                }
            }
            .task {
                await loadWorkouts()
            }
        }
    }

    private var alreadyImportedWorkouts: [HealthWorkoutItem] {
        workouts.filter { importedUUIDs.contains($0.id.uuidString) }
    }

    private func workoutRow(_ workout: HealthWorkoutItem, disabled: Bool = false) -> some View {
        Button {
            guard !disabled else { return }
            toggleSelection(workout.id)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.name)
                        .font(.body)
                    HStack(spacing: 8) {
                        Text("\(workout.durationMinutes)분")
                        if let source = workout.sourceName {
                            Text(source)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Text("-\(workout.caloriesBurned) kcal")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
                if disabled {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                } else if selectedIDs.contains(workout.id) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Image(systemName: "circle")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .disabled(disabled)
        .foregroundStyle(.primary)
    }

    private func toggleSelection(_ id: UUID) {
        if selectedIDs.contains(id) {
            selectedIDs.remove(id)
        } else {
            selectedIDs.insert(id)
        }
    }

    private func loadWorkouts() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await healthService.requestAuthorization()
            workouts = try await healthService.fetchWorkouts(for: selectedDate)
            selectedIDs = Set(importableWorkouts.map(\.id))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func importSelected() {
        let toImport = importableWorkouts.filter { selectedIDs.contains($0.id) }
        for workout in toImport {
            let note: String
            if let source = workout.sourceName {
                note = "Apple Health · \(source)"
            } else {
                note = "Apple Health"
            }

            let entry = ExerciseEntry(
                name: workout.name,
                caloriesBurned: workout.caloriesBurned,
                durationMinutes: workout.durationMinutes,
                date: workout.date,
                note: note,
                healthKitWorkoutUUID: workout.id.uuidString
            )
            modelContext.insert(entry)
            SavedItemStore.upsertExercise(
                context: modelContext,
                name: workout.name,
                durationMinutes: workout.durationMinutes,
                caloriesBurned: workout.caloriesBurned
            )
        }
        dismiss()
    }
}

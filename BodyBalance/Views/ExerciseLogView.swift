import SwiftUI
import SwiftData

struct ExerciseLogView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExerciseEntry.date, order: .reverse) private var allEntries: [ExerciseEntry]

    @State private var showAddSheet = false
    @State private var showHealthImport = false
    @State private var selectedDate = Calendar.current.startOfDay(for: Date())

    private var selectedEntries: [ExerciseEntry] {
        let calendar = Calendar.current
        return allEntries.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var totalBurned: Int {
        selectedEntries.reduce(0) { $0 + $1.caloriesBurned }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DayPickerHeader(selectedDate: $selectedDate)
                }

                Section {
                    HStack {
                        Text("\(selectedDate.dayLabel) 총 소모")
                        Spacer()
                        Text("\(totalBurned) kcal")
                            .fontWeight(.bold)
                            .foregroundStyle(.green)
                    }
                }

                if selectedEntries.isEmpty {
                    Section {
                        ContentUnavailableView(
                            "아직 운동 기록이 없어요",
                            systemImage: "figure.run",
                            description: Text("직접 추가하거나 Apple Health에서 가져오세요")
                        )
                    }
                    if HealthKitWorkoutService.shared.isAvailable {
                        Section {
                            Button {
                                showHealthImport = true
                            } label: {
                                Label("Apple Health에서 가져오기", systemImage: "heart.fill")
                            }
                        }
                    }
                } else {
                    Section("\(selectedDate.dayLabel) 운동") {
                        ForEach(selectedEntries) { entry in
                            ExerciseEntryRow(entry: entry)
                        }
                        .onDelete(perform: deleteEntries)
                    }
                }
            }
            .navigationTitle("운동 기록")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showAddSheet = true
                        } label: {
                            Label("직접 추가", systemImage: "plus")
                        }
                        if HealthKitWorkoutService.shared.isAvailable {
                            Button {
                                showHealthImport = true
                            } label: {
                                Label("Apple Health에서 가져오기", systemImage: "heart.fill")
                            }
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddExerciseView(initialDate: selectedDate)
            }
            .sheet(isPresented: $showHealthImport) {
                HealthWorkoutImportView(selectedDate: selectedDate)
            }
        }
    }

    private func deleteEntries(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(selectedEntries[index])
        }
    }
}

struct ExerciseEntryRow: View {
    let entry: ExerciseEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(entry.name)
                        .font(.body)
                    if entry.healthKitWorkoutUUID != nil {
                        Image(systemName: "heart.fill")
                            .font(.caption2)
                            .foregroundStyle(.pink)
                    }
                }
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

struct AddExerciseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \SavedExerciseItem.lastUsedAt, order: .reverse) private var savedExercises: [SavedExerciseItem]

    @State private var addMode: ExerciseAddMode = .catalog
    @State private var selectedCategory: ExerciseCategory = .myList
    @State private var searchText = ""
    @State private var selectedCatalogExercise: CatalogExercise?
    @State private var selectedSavedExercise: SavedExerciseItem?
    @State private var name = ""
    @State private var duration = ""
    @State private var caloriesBurned = ""
    @State private var note = ""
    @State private var selectedDate: Date

    init(initialDate: Date = Date()) {
        _selectedDate = State(initialValue: Calendar.current.startOfDay(for: initialDate))
    }

    private var filteredCatalogExercises: [CatalogExercise] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty {
            return ExerciseCatalog.exercises(in: selectedCategory)
        }
        return ExerciseCatalog.search(query)
    }

    private var filteredSavedExercises: [SavedExerciseItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty {
            return savedExercises
        }
        return savedExercises.filter {
            $0.name.localizedCaseInsensitiveContains(query)
        }
    }

    private var listSectionTitle: String {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            return "검색 결과"
        }
        return selectedCategory.rawValue
    }

    private var hasCatalogSelection: Bool {
        selectedCatalogExercise != nil || selectedSavedExercise != nil
    }

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && Int(duration) != nil
            && Int(caloriesBurned) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("기록 날짜") {
                    DatePicker("날짜", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
                }

                Section {
                    Picker("추가 방식", selection: $addMode) {
                        ForEach(ExerciseAddMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                }

                if addMode == .catalog {
                    catalogContent
                } else {
                    customContent
                }

                if isValid {
                    Section("저장 내용") {
                        HStack {
                            Text(name)
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(duration)분 · \(caloriesBurned) kcal")
                                    .foregroundStyle(.green)
                                    .fontWeight(.semibold)
                            }
                        }
                    }
                }

                Section {
                    TextField("메모 (선택)", text: $note)
                }
            }
            .navigationTitle("운동 추가")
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
            .onChange(of: addMode) { _, newMode in
                if newMode == .custom {
                    clearExerciseSelection()
                }
            }
        }
    }

    @ViewBuilder
    private var catalogContent: some View {
        Section {
            TextField("운동 이름 검색", text: $searchText)
                .textInputAutocapitalization(.never)
        }

        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            Section("카테고리") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ExerciseCategory.allCases) { category in
                            Button {
                                selectedCategory = category
                            } label: {
                                Label(category.rawValue, systemImage: category.icon)
                                    .font(.subheadline)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        selectedCategory == category
                                            ? Color.green.opacity(0.2)
                                            : Color(.secondarySystemBackground)
                                    )
                                    .foregroundStyle(
                                        selectedCategory == category ? .green : .primary
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }
        }

        if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            if !filteredSavedExercises.isEmpty {
                Section("내 목록") {
                    ForEach(filteredSavedExercises) { exercise in
                        savedExerciseRow(exercise)
                    }
                }
            }
            if !filteredCatalogExercises.isEmpty {
                Section("기본 목록") {
                    ForEach(filteredCatalogExercises) { exercise in
                        catalogExerciseRow(exercise)
                    }
                }
            }
            if filteredSavedExercises.isEmpty && filteredCatalogExercises.isEmpty {
                Section {
                    Text("검색 결과가 없어요. 직접 입력을 이용해주세요.")
                        .foregroundStyle(.secondary)
                }
            }
        } else if selectedCategory == .myList {
            Section(listSectionTitle) {
                if filteredSavedExercises.isEmpty {
                    Text("추가한 운동이 여기에 저장돼요.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredSavedExercises) { exercise in
                        savedExerciseRow(exercise)
                    }
                }
            }
        } else {
            Section(listSectionTitle) {
                if filteredCatalogExercises.isEmpty {
                    Text("검색 결과가 없어요. 직접 입력을 이용해주세요.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredCatalogExercises) { exercise in
                        catalogExerciseRow(exercise)
                    }
                }
            }
        }

        if hasCatalogSelection {
            Section("운동 시간") {
                TextField("시간 (분)", text: $duration)
                    .keyboardType(.numberPad)
                    .onChange(of: duration) { _, _ in recalculateCalories() }
                HStack {
                    Text("예상 소모")
                    Spacer()
                    Text("\(caloriesBurned) kcal")
                        .foregroundStyle(.green)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func catalogExerciseRow(_ exercise: CatalogExercise) -> some View {
        Button {
            selectCatalogExercise(exercise)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                    if !exercise.intensityNote.isEmpty {
                        Text(exercise.intensityNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(exercise.defaultDurationMinutes)분 · \(exercise.calories(forMinutes: exercise.defaultDurationMinutes)) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if selectedCatalogExercise == exercise {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .foregroundStyle(.primary)
    }

    private func savedExerciseRow(_ exercise: SavedExerciseItem) -> some View {
        Button {
            selectSavedExercise(exercise)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                    if exercise.useCount > 1 {
                        Text("\(exercise.useCount)회 사용")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(exercise.defaultDurationMinutes)분 · \(exercise.calories(forMinutes: exercise.defaultDurationMinutes)) kcal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if selectedSavedExercise?.normalizedName == exercise.normalizedName {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .foregroundStyle(.primary)
    }

    @ViewBuilder
    private var customContent: some View {
        Section("운동 정보") {
            TextField("운동 이름", text: $name)
            TextField("시간 (분)", text: $duration)
                .keyboardType(.numberPad)
            TextField("소모 칼로리 (kcal)", text: $caloriesBurned)
                .keyboardType(.numberPad)
        }
    }

    private func clearExerciseSelection() {
        selectedCatalogExercise = nil
        selectedSavedExercise = nil
    }

    private func selectCatalogExercise(_ exercise: CatalogExercise) {
        selectedCatalogExercise = exercise
        selectedSavedExercise = nil
        name = exercise.name
        duration = "\(exercise.defaultDurationMinutes)"
        caloriesBurned = "\(exercise.calories(forMinutes: exercise.defaultDurationMinutes))"
    }

    private func selectSavedExercise(_ exercise: SavedExerciseItem) {
        selectedSavedExercise = exercise
        selectedCatalogExercise = nil
        name = exercise.name
        duration = "\(exercise.defaultDurationMinutes)"
        caloriesBurned = "\(exercise.calories(forMinutes: exercise.defaultDurationMinutes))"
    }

    private func recalculateCalories() {
        guard let mins = Int(duration), mins > 0 else { return }
        if let exercise = selectedCatalogExercise {
            caloriesBurned = "\(exercise.calories(forMinutes: mins))"
        } else if let saved = selectedSavedExercise {
            caloriesBurned = "\(saved.calories(forMinutes: mins))"
        }
    }

    private func save() {
        guard let mins = Int(duration), let cal = Int(caloriesBurned) else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let entry = ExerciseEntry(
            name: trimmedName,
            caloriesBurned: cal,
            durationMinutes: mins,
            date: selectedDate,
            note: note
        )
        modelContext.insert(entry)
        SavedItemStore.upsertExercise(
            context: modelContext,
            name: trimmedName,
            durationMinutes: mins,
            caloriesBurned: cal
        )
        dismiss()
    }
}

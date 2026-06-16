import SwiftUI
import SwiftData

struct FoodLogView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodEntry.date, order: .reverse) private var allEntries: [FoodEntry]

    @State private var showAddSheet = false
    @State private var selectedDate = Calendar.current.startOfDay(for: Date())

    private var selectedEntries: [FoodEntry] {
        let calendar = Calendar.current
        return allEntries.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var groupedByMeal: [(MealType, [FoodEntry])] {
        MealType.allCases.compactMap { meal in
            let items = selectedEntries.filter { $0.mealType == meal }
            return items.isEmpty ? nil : (meal, items)
        }
    }

    private var totalCalories: Int {
        selectedEntries.reduce(0) { $0 + $1.calories }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DayPickerHeader(selectedDate: $selectedDate)
                }

                Section {
                    HStack {
                        Text("\(selectedDate.dayLabel) 총 섭취")
                        Spacer()
                        Text("\(totalCalories) kcal")
                            .fontWeight(.bold)
                            .foregroundStyle(.orange)
                    }
                }

                if selectedEntries.isEmpty {
                    ContentUnavailableView(
                        "아직 기록이 없어요",
                        systemImage: "fork.knife",
                        description: Text("+ 버튼을 눌러 음식을 추가하세요")
                    )
                } else {
                    ForEach(groupedByMeal, id: \.0) { meal, entries in
                        Section {
                            ForEach(entries) { entry in
                                FoodEntryRow(entry: entry)
                            }
                            .onDelete { offsets in
                                deleteEntries(entries, at: offsets)
                            }
                        } header: {
                            Label(meal.rawValue, systemImage: meal.icon)
                        }
                    }
                }
            }
            .navigationTitle("식사 기록")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddFoodView(initialDate: selectedDate)
            }
        }
    }

    private func deleteEntries(_ entries: [FoodEntry], at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(entries[index])
        }
    }
}

struct FoodEntryRow: View {
    let entry: FoodEntry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name)
                    .font(.body)
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text("\(entry.calories) kcal")
                .font(.subheadline.bold())
                .foregroundStyle(.orange)
        }
    }
}

struct AddFoodView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \SavedFoodItem.lastUsedAt, order: .reverse) private var savedFoods: [SavedFoodItem]

    @State private var addMode: FoodAddMode = .catalog
    @State private var selectedCategory: FoodCategory = .myList
    @State private var searchText = ""
    @State private var selectedCatalogFood: CatalogFood?
    @State private var selectedSavedFood: SavedFoodItem?
    @State private var name = ""
    @State private var calories = ""
    @State private var mealType: MealType = .lunch
    @State private var note = ""
    @State private var selectedDate: Date

    init(initialDate: Date = Date()) {
        _selectedDate = State(initialValue: Calendar.current.startOfDay(for: initialDate))
    }

    private var filteredCatalogFoods: [CatalogFood] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty {
            return FoodCatalog.foods(in: selectedCategory)
        }
        return FoodCatalog.search(query)
    }

    private var filteredSavedFoods: [SavedFoodItem] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty {
            return savedFoods
        }
        return savedFoods.filter {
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

    private var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && Int(calories) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("기록 날짜") {
                    DatePicker("날짜", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
                }

                Section("식사 종류") {
                    Picker("식사 종류", selection: $mealType) {
                        ForEach(MealType.allCases) { meal in
                            Label(meal.rawValue, systemImage: meal.icon).tag(meal)
                        }
                    }
                }

                Section {
                    Picker("추가 방식", selection: $addMode) {
                        ForEach(FoodAddMode.allCases) { mode in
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
                            Text("\(calories) kcal")
                                .foregroundStyle(.orange)
                                .fontWeight(.semibold)
                        }
                    }
                }

                Section {
                    TextField("메모 (선택)", text: $note)
                }
            }
            .navigationTitle("음식 추가")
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
                    clearFoodSelection()
                }
            }
        }
    }

    @ViewBuilder
    private var catalogContent: some View {
        Section {
            TextField("음식 이름 검색", text: $searchText)
                .textInputAutocapitalization(.never)
        }

        if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            Section("카테고리") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FoodCategory.allCases) { category in
                            Button {
                                selectedCategory = category
                            } label: {
                                Label(category.rawValue, systemImage: category.icon)
                                    .font(.subheadline)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(
                                        selectedCategory == category
                                            ? Color.orange.opacity(0.2)
                                            : Color(.secondarySystemBackground)
                                    )
                                    .foregroundStyle(
                                        selectedCategory == category ? .orange : .primary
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
            if !filteredSavedFoods.isEmpty {
                Section("내 목록") {
                    ForEach(filteredSavedFoods) { food in
                        savedFoodRow(food)
                    }
                }
            }
            if !filteredCatalogFoods.isEmpty {
                Section("기본 목록") {
                    ForEach(filteredCatalogFoods) { food in
                        catalogFoodRow(food)
                    }
                }
            }
            if filteredSavedFoods.isEmpty && filteredCatalogFoods.isEmpty {
                Section {
                    Text("검색 결과가 없어요. 직접 입력을 이용해주세요.")
                        .foregroundStyle(.secondary)
                }
            }
        } else if selectedCategory == .myList {
            Section(listSectionTitle) {
                if filteredSavedFoods.isEmpty {
                    Text("추가한 음식이 여기에 저장돼요.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredSavedFoods) { food in
                        savedFoodRow(food)
                    }
                }
            }
        } else {
            Section(listSectionTitle) {
                if filteredCatalogFoods.isEmpty {
                    Text("검색 결과가 없어요. 직접 입력을 이용해주세요.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredCatalogFoods) { food in
                        catalogFoodRow(food)
                    }
                }
            }
        }
    }

    private func catalogFoodRow(_ food: CatalogFood) -> some View {
        Button {
            selectCatalogFood(food)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(food.name)
                    if !food.servingNote.isEmpty {
                        Text(food.servingNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(food.calories) kcal")
                    .foregroundStyle(.secondary)
                if selectedCatalogFood == food {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.orange)
                }
            }
        }
        .foregroundStyle(.primary)
    }

    private func savedFoodRow(_ food: SavedFoodItem) -> some View {
        Button {
            selectSavedFood(food)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(food.name)
                    if food.useCount > 1 {
                        Text("\(food.useCount)회 사용")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Text("\(food.calories) kcal")
                    .foregroundStyle(.secondary)
                if selectedSavedFood?.normalizedName == food.normalizedName {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.orange)
                }
            }
        }
        .foregroundStyle(.primary)
    }

    @ViewBuilder
    private var customContent: some View {
        Section("음식 정보") {
            TextField("음식 이름", text: $name)
            TextField("칼로리 (kcal)", text: $calories)
                .keyboardType(.numberPad)
        }
    }

    private func clearFoodSelection() {
        selectedCatalogFood = nil
        selectedSavedFood = nil
    }

    private func selectCatalogFood(_ food: CatalogFood) {
        selectedCatalogFood = food
        selectedSavedFood = nil
        name = food.name
        calories = "\(food.calories)"
        if let defaultMeal = food.defaultMeal {
            mealType = defaultMeal
        }
    }

    private func selectSavedFood(_ food: SavedFoodItem) {
        selectedSavedFood = food
        selectedCatalogFood = nil
        name = food.name
        calories = "\(food.calories)"
        if let defaultMeal = food.defaultMeal {
            mealType = defaultMeal
        }
    }

    private func save() {
        guard let cal = Int(calories) else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let entry = FoodEntry(name: trimmedName, calories: cal, mealType: mealType, date: selectedDate, note: note)
        modelContext.insert(entry)
        SavedItemStore.upsertFood(context: modelContext, name: trimmedName, calories: cal, defaultMeal: mealType)
        dismiss()
    }
}

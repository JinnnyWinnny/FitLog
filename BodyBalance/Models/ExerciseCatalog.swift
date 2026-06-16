import Foundation

enum ExerciseCategory: String, CaseIterable, Identifiable {
    case myList = "내 목록"
    case cardio = "유산소"
    case strength = "근력"
    case flexibility = "요가·스트레칭"
    case sports = "스포츠"
    case other = "기타"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .myList: return "star.fill"
        case .cardio: return "figure.run"
        case .strength: return "dumbbell.fill"
        case .flexibility: return "figure.mind.and.body"
        case .sports: return "sportscourt.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

struct CatalogExercise: Identifiable, Hashable {
    let id: String
    let name: String
    let category: ExerciseCategory
    let caloriesPerMinute: Double
    let defaultDurationMinutes: Int
    let intensityNote: String

    init(
        name: String,
        category: ExerciseCategory,
        caloriesPerMinute: Double,
        defaultDurationMinutes: Int = 30,
        intensityNote: String = ""
    ) {
        self.id = "\(category.rawValue)-\(name)"
        self.name = name
        self.category = category
        self.caloriesPerMinute = caloriesPerMinute
        self.defaultDurationMinutes = defaultDurationMinutes
        self.intensityNote = intensityNote
    }

    func calories(forMinutes minutes: Int) -> Int {
        Int(caloriesPerMinute * Double(minutes))
    }
}

enum ExerciseCatalog {
    static let allExercises: [CatalogExercise] = [
        // 유산소
        CatalogExercise(name: "걷기", category: .cardio, caloriesPerMinute: 4, defaultDurationMinutes: 30, intensityNote: "보통 페이스"),
        CatalogExercise(name: "빠르게 걷기", category: .cardio, caloriesPerMinute: 6, defaultDurationMinutes: 30, intensityNote: "빠른 페이스"),
        CatalogExercise(name: "조깅", category: .cardio, caloriesPerMinute: 10, defaultDurationMinutes: 30, intensityNote: "보통 페이스"),
        CatalogExercise(name: "달리기", category: .cardio, caloriesPerMinute: 14, defaultDurationMinutes: 20, intensityNote: "보통 페이스"),
        CatalogExercise(name: "자전거", category: .cardio, caloriesPerMinute: 8, defaultDurationMinutes: 30, intensityNote: "실내/야외"),
        CatalogExercise(name: "수영", category: .cardio, caloriesPerMinute: 11, defaultDurationMinutes: 30, intensityNote: "자유형"),
        CatalogExercise(name: "등산", category: .cardio, caloriesPerMinute: 9, defaultDurationMinutes: 60, intensityNote: "보통 난이도"),
        CatalogExercise(name: "줄넘기", category: .cardio, caloriesPerMinute: 12, defaultDurationMinutes: 15, intensityNote: "보통 페이스"),
        CatalogExercise(name: "스텝퍼", category: .cardio, caloriesPerMinute: 9, defaultDurationMinutes: 20, intensityNote: "보통 강도"),
        CatalogExercise(name: "러닝머신", category: .cardio, caloriesPerMinute: 10, defaultDurationMinutes: 30, intensityNote: "보통 페이스"),

        // 근력
        CatalogExercise(name: "웨이트 트레이닝", category: .strength, caloriesPerMinute: 6, defaultDurationMinutes: 45, intensityNote: "전신"),
        CatalogExercise(name: "벤치프레스", category: .strength, caloriesPerMinute: 5, defaultDurationMinutes: 30, intensityNote: "가슴"),
        CatalogExercise(name: "스쿼트", category: .strength, caloriesPerMinute: 6, defaultDurationMinutes: 30, intensityNote: "하체"),
        CatalogExercise(name: "데드리프트", category: .strength, caloriesPerMinute: 6, defaultDurationMinutes: 30, intensityNote: "전신"),
        CatalogExercise(name: "풀업", category: .strength, caloriesPerMinute: 7, defaultDurationMinutes: 20, intensityNote: "상체"),
        CatalogExercise(name: "플랭크", category: .strength, caloriesPerMinute: 4, defaultDurationMinutes: 10, intensityNote: "코어"),
        CatalogExercise(name: "팔굽혀펴기", category: .strength, caloriesPerMinute: 7, defaultDurationMinutes: 15, intensityNote: "상체"),
        CatalogExercise(name: "런지", category: .strength, caloriesPerMinute: 6, defaultDurationMinutes: 20, intensityNote: "하체"),
        CatalogExercise(name: "케이블 크로스", category: .strength, caloriesPerMinute: 5, defaultDurationMinutes: 30, intensityNote: "전신"),
        CatalogExercise(name: "복근 운동", category: .strength, caloriesPerMinute: 5, defaultDurationMinutes: 15, intensityNote: "코어"),

        // 요가·스트레칭
        CatalogExercise(name: "요가", category: .flexibility, caloriesPerMinute: 3, defaultDurationMinutes: 45, intensityNote: "하타 요가"),
        CatalogExercise(name: "필라테스", category: .flexibility, caloriesPerMinute: 4, defaultDurationMinutes: 45, intensityNote: "매트 필라테스"),
        CatalogExercise(name: "스트레칭", category: .flexibility, caloriesPerMinute: 2, defaultDurationMinutes: 15, intensityNote: "전신"),
        CatalogExercise(name: "명상", category: .flexibility, caloriesPerMinute: 1, defaultDurationMinutes: 20, intensityNote: "가벼운 활동"),
        CatalogExercise(name: "바렐 필라테스", category: .flexibility, caloriesPerMinute: 5, defaultDurationMinutes: 45, intensityNote: "기구 필라테스"),

        // 스포츠
        CatalogExercise(name: "축구", category: .sports, caloriesPerMinute: 10, defaultDurationMinutes: 60, intensityNote: "경기/연습"),
        CatalogExercise(name: "농구", category: .sports, caloriesPerMinute: 9, defaultDurationMinutes: 45, intensityNote: "경기/연습"),
        CatalogExercise(name: "테니스", category: .sports, caloriesPerMinute: 8, defaultDurationMinutes: 45, intensityNote: "싱글"),
        CatalogExercise(name: "배드민턴", category: .sports, caloriesPerMinute: 7, defaultDurationMinutes: 45, intensityNote: "더블"),
        CatalogExercise(name: "골프", category: .sports, caloriesPerMinute: 4, defaultDurationMinutes: 60, intensityNote: "워킹 포함"),
        CatalogExercise(name: "클라이밍", category: .sports, caloriesPerMinute: 9, defaultDurationMinutes: 45, intensityNote: "볼더링"),
        CatalogExercise(name: "탁구", category: .sports, caloriesPerMinute: 6, defaultDurationMinutes: 30, intensityNote: "보통 강도"),
        CatalogExercise(name: "스쿼시", category: .sports, caloriesPerMinute: 10, defaultDurationMinutes: 30, intensityNote: "보통 강도"),

        // 기타
        CatalogExercise(name: "HIIT", category: .other, caloriesPerMinute: 12, defaultDurationMinutes: 20, intensityNote: "고강도"),
        CatalogExercise(name: "크로스핏", category: .other, caloriesPerMinute: 11, defaultDurationMinutes: 30, intensityNote: "WOD"),
        CatalogExercise(name: "댄스", category: .other, caloriesPerMinute: 7, defaultDurationMinutes: 45, intensityNote: "에어로빅"),
        CatalogExercise(name: "에어로빅", category: .other, caloriesPerMinute: 8, defaultDurationMinutes: 45, intensityNote: "그룹 수업"),
        CatalogExercise(name: "복싱", category: .other, caloriesPerMinute: 11, defaultDurationMinutes: 30, intensityNote: "샌드백/스파링"),
    ]

    static func exercises(in category: ExerciseCategory) -> [CatalogExercise] {
        guard category != .myList else { return [] }
        return allExercises.filter { $0.category == category }
    }

    static func search(_ query: String) -> [CatalogExercise] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return allExercises.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed)
                || $0.category.rawValue.localizedCaseInsensitiveContains(trimmed)
                || $0.intensityNote.localizedCaseInsensitiveContains(trimmed)
        }
    }
}

enum ExerciseAddMode: String, CaseIterable, Identifiable {
    case catalog = "목록에서 선택"
    case custom = "직접 입력"

    var id: String { rawValue }
}

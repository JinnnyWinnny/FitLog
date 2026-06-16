import Foundation

enum FoodCategory: String, CaseIterable, Identifiable {
    case myList = "내 목록"
    case korean = "한식"
    case western = "양식"
    case chinese = "중식"
    case japanese = "일식"
    case snack = "간식·음료"
    case other = "기타"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .myList: return "star.fill"
        case .korean: return "leaf.fill"
        case .western: return "fork.knife"
        case .chinese: return "takeoutbag.and.cup.and.straw.fill"
        case .japanese: return "fish.fill"
        case .snack: return "cup.and.saucer.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

struct CatalogFood: Identifiable, Hashable {
    let id: String
    let name: String
    let calories: Int
    let category: FoodCategory
    let servingNote: String
    let defaultMeal: MealType?

    init(
        name: String,
        calories: Int,
        category: FoodCategory,
        servingNote: String = "",
        defaultMeal: MealType? = nil
    ) {
        self.id = "\(category.rawValue)-\(name)"
        self.name = name
        self.calories = calories
        self.category = category
        self.servingNote = servingNote
        self.defaultMeal = defaultMeal
    }
}

enum FoodCatalog {
    static let allFoods: [CatalogFood] = [
        // 한식
        CatalogFood(name: "밥", calories: 300, category: .korean, servingNote: "1공기", defaultMeal: .lunch),
        CatalogFood(name: "김치찌개", calories: 250, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "된장찌개", calories: 180, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "순두부찌개", calories: 350, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "비빔밥", calories: 550, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "김치볶음밥", calories: 650, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "불고기", calories: 400, category: .korean, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "삼겹살", calories: 450, category: .korean, servingNote: "100g", defaultMeal: .dinner),
        CatalogFood(name: "제육볶음", calories: 500, category: .korean, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "계란찜", calories: 150, category: .korean, servingNote: "1인분", defaultMeal: .breakfast),
        CatalogFood(name: "김밥", calories: 350, category: .korean, servingNote: "1줄", defaultMeal: .lunch),
        CatalogFood(name: "라면", calories: 500, category: .korean, servingNote: "1봉", defaultMeal: .lunch),
        CatalogFood(name: "치킨", calories: 280, category: .korean, servingNote: "1조각", defaultMeal: .dinner),
        CatalogFood(name: "떡볶이", calories: 400, category: .korean, servingNote: "1인분", defaultMeal: .snack),
        CatalogFood(name: "갈비탕", calories: 450, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "삼계탕", calories: 600, category: .korean, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "잡채", calories: 250, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "김치전", calories: 320, category: .korean, servingNote: "1장", defaultMeal: .snack),
        CatalogFood(name: "냉면", calories: 480, category: .korean, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "콩나물국밥", calories: 420, category: .korean, servingNote: "1인분", defaultMeal: .lunch),

        // 양식
        CatalogFood(name: "토마토 파스타", calories: 550, category: .western, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "크림 파스타", calories: 700, category: .western, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "햄버거", calories: 550, category: .western, servingNote: "1개", defaultMeal: .lunch),
        CatalogFood(name: "피자", calories: 280, category: .western, servingNote: "1조각", defaultMeal: .dinner),
        CatalogFood(name: "샐러드", calories: 150, category: .western, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "스테이크", calories: 500, category: .western, servingNote: "200g", defaultMeal: .dinner),
        CatalogFood(name: "샌드위치", calories: 400, category: .western, servingNote: "1개", defaultMeal: .lunch),
        CatalogFood(name: "빵", calories: 200, category: .western, servingNote: "1조각", defaultMeal: .breakfast),
        CatalogFood(name: "리조또", calories: 480, category: .western, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "핫도그", calories: 350, category: .western, servingNote: "1개", defaultMeal: .snack),
        CatalogFood(name: "감자튀김", calories: 320, category: .western, servingNote: "1인분", defaultMeal: .snack),
        CatalogFood(name: "오믈렛", calories: 280, category: .western, servingNote: "1인분", defaultMeal: .breakfast),

        // 중식
        CatalogFood(name: "짜장면", calories: 800, category: .chinese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "짬뽕", calories: 700, category: .chinese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "탕수육", calories: 600, category: .chinese, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "마라탕", calories: 650, category: .chinese, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "깐풍기", calories: 550, category: .chinese, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "볶음밥", calories: 600, category: .chinese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "딤섬", calories: 350, category: .chinese, servingNote: "4개", defaultMeal: .lunch),
        CatalogFood(name: "양장피", calories: 450, category: .chinese, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "유산슬", calories: 380, category: .chinese, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "마라샹궈", calories: 720, category: .chinese, servingNote: "1인분", defaultMeal: .dinner),

        // 일식
        CatalogFood(name: "초밥", calories: 350, category: .japanese, servingNote: "8피스", defaultMeal: .lunch),
        CatalogFood(name: "돈까스", calories: 650, category: .japanese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "우동", calories: 450, category: .japanese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "라멘", calories: 550, category: .japanese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "사시미", calories: 300, category: .japanese, servingNote: "1세트", defaultMeal: .dinner),
        CatalogFood(name: "연어덮밥", calories: 550, category: .japanese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "규동", calories: 600, category: .japanese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "오코노미야키", calories: 520, category: .japanese, servingNote: "1인분", defaultMeal: .dinner),
        CatalogFood(name: "텐동", calories: 580, category: .japanese, servingNote: "1인분", defaultMeal: .lunch),
        CatalogFood(name: "야키토리", calories: 280, category: .japanese, servingNote: "5꼬치", defaultMeal: .dinner),

        // 간식·음료
        CatalogFood(name: "아메리카노", calories: 10, category: .snack, servingNote: "1잔", defaultMeal: .snack),
        CatalogFood(name: "카페 라떼", calories: 180, category: .snack, servingNote: "1잔", defaultMeal: .snack),
        CatalogFood(name: "바나나", calories: 90, category: .snack, servingNote: "1개", defaultMeal: .snack),
        CatalogFood(name: "과자", calories: 150, category: .snack, servingNote: "1봉", defaultMeal: .snack),
        CatalogFood(name: "아이스크림", calories: 200, category: .snack, servingNote: "1개", defaultMeal: .snack),
        CatalogFood(name: "콜라", calories: 140, category: .snack, servingNote: "355ml", defaultMeal: .snack),
        CatalogFood(name: "우유", calories: 120, category: .snack, servingNote: "200ml", defaultMeal: .breakfast),
        CatalogFood(name: "요거트", calories: 100, category: .snack, servingNote: "1컵", defaultMeal: .snack),
        CatalogFood(name: "에너지바", calories: 200, category: .snack, servingNote: "1개", defaultMeal: .snack),
        CatalogFood(name: "빙수", calories: 450, category: .snack, servingNote: "1인분", defaultMeal: .snack),

        // 기타
        CatalogFood(name: "샐러드 도시락", calories: 350, category: .other, servingNote: "1개", defaultMeal: .lunch),
        CatalogFood(name: "도시락", calories: 650, category: .other, servingNote: "1개", defaultMeal: .lunch),
        CatalogFood(name: "컵라면", calories: 380, category: .other, servingNote: "1개", defaultMeal: .lunch),
        CatalogFood(name: "프로틴 쉐이크", calories: 150, category: .other, servingNote: "1잔", defaultMeal: .snack),
        CatalogFood(name: "견과류", calories: 180, category: .other, servingNote: "30g", defaultMeal: .snack),
    ]

    static func foods(in category: FoodCategory) -> [CatalogFood] {
        guard category != .myList else { return [] }
        return allFoods.filter { $0.category == category }
    }

    static func search(_ query: String) -> [CatalogFood] {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return allFoods.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed)
                || $0.category.rawValue.localizedCaseInsensitiveContains(trimmed)
        }
    }
}

enum FoodAddMode: String, CaseIterable, Identifiable {
    case catalog = "목록에서 선택"
    case custom = "직접 입력"

    var id: String { rawValue }
}

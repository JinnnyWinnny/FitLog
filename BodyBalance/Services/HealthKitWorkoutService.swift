import Foundation
import HealthKit

struct HealthWorkoutItem: Identifiable, Sendable {
    let id: UUID
    let name: String
    let caloriesBurned: Int
    let durationMinutes: Int
    let date: Date
    let sourceName: String?
}

enum HealthKitWorkoutError: LocalizedError {
    case notAvailable
    case authorizationDenied

    var errorDescription: String? {
        switch self {
        case .notAvailable:
            return "이 기기에서는 Apple Health를 사용할 수 없습니다."
        case .authorizationDenied:
            return "Apple Health 접근 권한이 필요합니다. 설정 > 건강 > \(AppInfo.displayName)에서 허용해주세요."
        }
    }
}

enum WorkoutActivityNames {
    static func koreanName(for type: HKWorkoutActivityType) -> String {
        switch type {
        case .running: return "달리기"
        case .walking: return "걷기"
        case .cycling: return "사이클"
        case .swimming: return "수영"
        case .yoga: return "요가"
        case .functionalStrengthTraining: return "근력 운동"
        case .traditionalStrengthTraining: return "웨이트 트레이닝"
        case .highIntensityIntervalTraining: return "HIIT"
        case .coreTraining: return "코어 트레이닝"
        case .elliptical: return "일립티컬"
        case .stairClimbing: return "계단 오르기"
        case .hiking: return "등산"
        case .dance: return "댄스"
        case .pilates: return "필라테스"
        case .crossTraining: return "크로스 트레이닝"
        case .mixedCardio: return "복합 유산소"
        case .flexibility: return "스트레칭"
        case .cooldown: return "쿨다운"
        case .tennis: return "테니스"
        case .golf: return "골프"
        case .basketball: return "농구"
        case .soccer: return "축구"
        case .badminton: return "배드민턴"
        case .tableTennis: return "탁구"
        case .jumpRope: return "줄넘기"
        case .rowing: return "로잉"
        case .skatingSports: return "스케이팅"
        case .snowSports: return "겨울 스포츠"
        case .waterSports: return "수상 스포츠"
        case .martialArts: return "무술"
        case .boxing: return "복싱"
        case .kickboxing: return "킥복싱"
        case .barre: return "바레"
        case .mindAndBody: return "명상·몸치유"
        case .preparationAndRecovery: return "준비·회복"
        case .other: return "기타 운동"
        default: return "운동"
        }
    }
}

@MainActor
final class HealthKitWorkoutService: ObservableObject {
    static let shared = HealthKitWorkoutService()

    private let store = HKHealthStore()

    @Published var authorizationGranted = false

    private init() {}

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func refreshAuthorizationStatus() {
        guard isAvailable else {
            authorizationGranted = false
            return
        }
        let status = store.authorizationStatus(for: HKObjectType.workoutType())
        authorizationGranted = status == .sharingAuthorized
    }

    func requestAuthorization() async throws {
        guard isAvailable else {
            throw HealthKitWorkoutError.notAvailable
        }

        let readTypes: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.activeEnergyBurned),
        ]

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.requestAuthorization(toShare: [], read: readTypes) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }

        refreshAuthorizationStatus()
    }

    func fetchWorkouts(for date: Date) async throws -> [HealthWorkoutItem] {
        guard isAvailable else {
            throw HealthKitWorkoutError.notAvailable
        }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return []
        }

        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        let workouts: [HKWorkout] = try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sort]
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
            }
            store.execute(query)
        }

        return workouts.map { workout in
            let calories = Int(workout.totalEnergyBurned?.doubleValue(for: .kilocalorie()) ?? 0)
            return HealthWorkoutItem(
                id: workout.uuid,
                name: WorkoutActivityNames.koreanName(for: workout.workoutActivityType),
                caloriesBurned: max(0, calories),
                durationMinutes: max(1, Int(round(workout.duration / 60))),
                date: workout.startDate,
                sourceName: workout.sourceRevision.source.name
            )
        }
    }
}

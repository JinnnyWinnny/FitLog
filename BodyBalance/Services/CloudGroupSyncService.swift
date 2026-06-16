import CloudKit
import Foundation

struct CloudMemberSummary: Sendable {
    let inviteCode: String
    let memberID: String
    let memberName: String
    let date: Date
    let caloriesConsumed: Int
    let caloriesBurned: Int
    let netCalories: Int
    let trend: WeightTrend
    let weightKg: Double?
    let modifiedAt: Date
}

enum CloudGroupSyncError: LocalizedError {
    case notSignedIn
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .notSignedIn:
            return "iCloud 로그인이 필요합니다. 설정 > Apple ID에서 iCloud를 켜주세요."
        case .unknown(let message):
            return message
        }
    }
}

@MainActor
final class CloudGroupSyncService: ObservableObject {
    static let shared = CloudGroupSyncService()

    private let container = CKContainer(identifier: "iCloud.com.bodybalance.app")
    private let recordType = "MemberDailySummary"

    @Published var syncMessage = ""
    @Published var lastError: String?

    private init() {}

    func upload(_ summary: CloudMemberSummary) async throws {
        let status = try await container.accountStatus()
        guard status == .available else {
            throw CloudGroupSyncError.notSignedIn
        }

        let calendar = Calendar.current
        let day = calendar.startOfDay(for: summary.date)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = calendar.timeZone
        let dayToken = formatter.string(from: day)
        let recordID = CKRecord.ID(
            recordName: "\(summary.inviteCode)-\(summary.memberID)-\(dayToken)"
        )

        let record = CKRecord(recordType: recordType, recordID: recordID)
        record["inviteCode"] = summary.inviteCode as CKRecordValue
        record["memberID"] = summary.memberID as CKRecordValue
        record["memberName"] = summary.memberName as CKRecordValue
        record["summaryDate"] = day as CKRecordValue
        record["caloriesConsumed"] = summary.caloriesConsumed as CKRecordValue
        record["caloriesBurned"] = summary.caloriesBurned as CKRecordValue
        record["netCalories"] = summary.netCalories as CKRecordValue
        record["trendRaw"] = summary.trend.rawValue as CKRecordValue
        if let weight = summary.weightKg {
            record["weightKg"] = weight as CKRecordValue
        }
        record["modifiedAt"] = summary.modifiedAt as CKRecordValue

        _ = try await save(record)
        syncMessage = "iCloud 동기화 완료"
        lastError = nil
    }

    func fetchSummaries(inviteCode: String, date: Date) async throws -> [CloudMemberSummary] {
        let status = try await container.accountStatus()
        guard status == .available else {
            throw CloudGroupSyncError.notSignedIn
        }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return []
        }

        let code = inviteCode.uppercased()
        let predicate = NSPredicate(
            format: "inviteCode == %@ AND summaryDate >= %@ AND summaryDate < %@",
            code, start as NSDate, end as NSDate
        )
        let query = CKQuery(recordType: recordType, predicate: predicate)

        let (matchResults, _) = try await publicDatabase.records(matching: query)
        return matchResults.compactMap { _, result in
            guard case .success(let record) = result else { return nil }
            return parse(record)
        }
        .sorted { $0.memberName < $1.memberName }
    }

    private var publicDatabase: CKDatabase {
        container.publicCloudDatabase
    }

    private func save(_ record: CKRecord) async throws -> CKRecord {
        try await withCheckedThrowingContinuation { continuation in
            publicDatabase.save(record) { saved, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let saved {
                    continuation.resume(returning: saved)
                } else {
                    continuation.resume(throwing: CloudGroupSyncError.unknown("저장 실패"))
                }
            }
        }
    }

    private func parse(_ record: CKRecord) -> CloudMemberSummary? {
        guard
            let inviteCode = record["inviteCode"] as? String,
            let memberID = record["memberID"] as? String,
            let memberName = record["memberName"] as? String,
            let summaryDate = record["summaryDate"] as? Date,
            let caloriesConsumed = record["caloriesConsumed"] as? Int,
            let caloriesBurned = record["caloriesBurned"] as? Int,
            let netCalories = record["netCalories"] as? Int,
            let trendRaw = record["trendRaw"] as? String
        else {
            return nil
        }

        return CloudMemberSummary(
            inviteCode: inviteCode,
            memberID: memberID,
            memberName: memberName,
            date: summaryDate,
            caloriesConsumed: caloriesConsumed,
            caloriesBurned: caloriesBurned,
            netCalories: netCalories,
            trend: WeightTrend(rawValue: trendRaw) ?? .maintaining,
            weightKg: record["weightKg"] as? Double,
            modifiedAt: (record["modifiedAt"] as? Date) ?? summaryDate
        )
    }
}

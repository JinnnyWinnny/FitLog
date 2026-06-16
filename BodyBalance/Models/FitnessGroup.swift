import Foundation
import SwiftData

@Model
final class FitnessGroup {
    var name: String
    var inviteCode: String
    var createdAt: Date
    var memberName: String
    var memberID: String
    var isOwner: Bool

    @Relationship(deleteRule: .cascade, inverse: \GroupDailySummary.group)
    var summaries: [GroupDailySummary]

    init(name: String, memberName: String, isOwner: Bool = true, memberID: String = AppIdentity.memberID) {
        self.name = name
        self.inviteCode = FitnessGroup.generateInviteCode()
        self.createdAt = Date()
        self.memberName = memberName
        self.memberID = memberID
        self.isOwner = isOwner
        self.summaries = []
    }

    static func generateInviteCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }
}

@Model
final class GroupDailySummary {
    var memberName: String
    var memberID: String
    var date: Date
    var caloriesConsumed: Int
    var caloriesBurned: Int
    var netCalories: Int
    var trendRaw: String
    var weightKg: Double?

    var group: FitnessGroup?

    var trend: WeightTrend {
        WeightTrend(rawValue: trendRaw) ?? .maintaining
    }

    init(
        memberName: String,
        date: Date,
        caloriesConsumed: Int,
        caloriesBurned: Int,
        netCalories: Int,
        trend: WeightTrend,
        weightKg: Double? = nil,
        memberID: String = AppIdentity.memberID
    ) {
        self.memberName = memberName
        self.memberID = memberID
        self.date = date
        self.caloriesConsumed = caloriesConsumed
        self.caloriesBurned = caloriesBurned
        self.netCalories = netCalories
        self.trendRaw = trend.rawValue
        self.weightKg = weightKg
    }
}

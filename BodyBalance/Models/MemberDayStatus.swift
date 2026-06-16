import Foundation

struct MemberDayStatus: Identifiable {
    let id: String
    let memberName: String
    let caloriesConsumed: Int
    let caloriesBurned: Int
    let netCalories: Int
    let trend: WeightTrend
    let weightKg: Double?
    let isMe: Bool

    init(
        memberID: String,
        memberName: String,
        caloriesConsumed: Int,
        caloriesBurned: Int,
        netCalories: Int,
        trend: WeightTrend,
        weightKg: Double?,
        isMe: Bool = false
    ) {
        self.id = memberID.isEmpty ? memberName : memberID
        self.memberName = memberName
        self.caloriesConsumed = caloriesConsumed
        self.caloriesBurned = caloriesBurned
        self.netCalories = netCalories
        self.trend = trend
        self.weightKg = weightKg
        self.isMe = isMe
    }

    init(from summary: GroupDailySummary, isMe: Bool) {
        self.init(
            memberID: summary.memberID,
            memberName: summary.memberName,
            caloriesConsumed: summary.caloriesConsumed,
            caloriesBurned: summary.caloriesBurned,
            netCalories: summary.netCalories,
            trend: summary.trend,
            weightKg: summary.weightKg,
            isMe: isMe
        )
    }
}

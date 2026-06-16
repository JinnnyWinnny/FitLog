import Foundation
import SwiftData

@MainActor
final class GroupManager {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func createGroup(name: String, memberName: String) -> FitnessGroup {
        let group = FitnessGroup(name: name, memberName: memberName)
        modelContext.insert(group)
        return group
    }

    func joinGroup(inviteCode: String, memberName: String) -> FitnessGroup? {
        let code = inviteCode.uppercased().trimmingCharacters(in: .whitespaces)
        let trimmedName = memberName.trimmingCharacters(in: .whitespaces)
        let descriptor = FetchDescriptor<FitnessGroup>(
            predicate: #Predicate { $0.inviteCode == code }
        )
        guard let existing = try? modelContext.fetch(descriptor).first else {
            return nil
        }

        let memberships = (try? modelContext.fetch(descriptor)) ?? []
        let myID = AppIdentity.memberID
        if let membership = memberships.first(where: { $0.memberID == myID }) {
            return membership
        }

        let displayName = trimmedName.isEmpty ? "나" : trimmedName
        let joined = FitnessGroup(
            name: existing.name,
            memberName: displayName,
            isOwner: false,
            memberID: myID
        )
        joined.inviteCode = existing.inviteCode
        modelContext.insert(joined)
        return joined
    }

    func groupsMatching(inviteCode: String) -> [FitnessGroup] {
        let code = inviteCode.uppercased().trimmingCharacters(in: .whitespaces)
        let descriptor = FetchDescriptor<FitnessGroup>(
            predicate: #Predicate { $0.inviteCode == code }
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func summariesForInviteCode(_ inviteCode: String, date: Date) -> [GroupDailySummary] {
        let calendar = Calendar.current
        let allSummaries = groupsMatching(inviteCode: inviteCode)
            .flatMap(\.summaries)
            .filter { calendar.isDate($0.date, inSameDayAs: date) }

        var byMember: [String: GroupDailySummary] = [:]
        for summary in allSummaries {
            let key = summary.memberID.isEmpty ? summary.memberName : summary.memberID
            byMember[key] = summary
        }
        return byMember.values.sorted { $0.memberName < $1.memberName }
    }

    func todaySummariesForInviteCode(_ inviteCode: String) -> [GroupDailySummary] {
        summariesForInviteCode(inviteCode, date: Date())
    }

    func memberStatuses(
        inviteCode: String,
        date: Date,
        cloudSummaries: [CloudMemberSummary]
    ) -> [MemberDayStatus] {
        let myID = AppIdentity.memberID
        var merged: [String: MemberDayStatus] = [:]

        for cloud in cloudSummaries {
            merged[cloud.memberID] = MemberDayStatus(
                memberID: cloud.memberID,
                memberName: cloud.memberName,
                caloriesConsumed: cloud.caloriesConsumed,
                caloriesBurned: cloud.caloriesBurned,
                netCalories: cloud.netCalories,
                trend: cloud.trend,
                weightKg: cloud.weightKg,
                isMe: cloud.memberID == myID
            )
        }

        for local in summariesForInviteCode(inviteCode, date: date) {
            let key = local.memberID.isEmpty ? local.memberName : local.memberID
            merged[key] = MemberDayStatus(from: local, isMe: local.memberID == myID)
        }

        return merged.values.sorted { $0.memberName < $1.memberName }
    }

    func syncSummary(
        for date: Date,
        group: FitnessGroup,
        profile: UserProfile,
        foodEntries: [FoodEntry],
        exerciseEntries: [ExerciseEntry],
        weightLogs: [WeightLog]
    ) async {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        let memberName = group.memberName.isEmpty ? (profile.name.isEmpty ? "나" : profile.name) : group.memberName
        let memberID = group.memberID.isEmpty ? AppIdentity.memberID : group.memberID

        let summary = CalorieCalculator.dailySummary(
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            date: day
        )
        let weight = CalorieCalculator.effectiveWeight(
            on: day,
            profile: profile,
            weightLogs: weightLogs,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries
        ).weightKg

        if let existing = group.summaries.first(where: {
            $0.memberID == memberID && calendar.isDate($0.date, inSameDayAs: day)
        }) {
            existing.memberName = memberName
            existing.caloriesConsumed = summary.caloriesConsumed
            existing.caloriesBurned = summary.caloriesBurned
            existing.netCalories = Int(summary.netBalance)
            existing.trendRaw = summary.trend.rawValue
            existing.weightKg = weight
        } else {
            let newSummary = GroupDailySummary(
                memberName: memberName,
                date: day,
                caloriesConsumed: summary.caloriesConsumed,
                caloriesBurned: summary.caloriesBurned,
                netCalories: Int(summary.netBalance),
                trend: summary.trend,
                weightKg: weight,
                memberID: memberID
            )
            newSummary.group = group
            group.summaries.append(newSummary)
            modelContext.insert(newSummary)
        }

        let cloudSummary = CloudMemberSummary(
            inviteCode: group.inviteCode,
            memberID: memberID,
            memberName: memberName,
            date: day,
            caloriesConsumed: summary.caloriesConsumed,
            caloriesBurned: summary.caloriesBurned,
            netCalories: Int(summary.netBalance),
            trend: summary.trend,
            weightKg: weight,
            modifiedAt: Date()
        )

        do {
            try await CloudGroupSyncService.shared.upload(cloudSummary)
        } catch {
            CloudGroupSyncService.shared.lastError = error.localizedDescription
        }
    }

    func syncTodaySummary(
        group: FitnessGroup,
        profile: UserProfile,
        summary: DailySummary
    ) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let memberName = group.memberName.isEmpty ? (profile.name.isEmpty ? "나" : profile.name) : group.memberName
        let memberID = group.memberID.isEmpty ? AppIdentity.memberID : group.memberID

        if let existing = group.summaries.first(where: {
            $0.memberID == memberID && calendar.isDate($0.date, inSameDayAs: today)
        }) {
            existing.caloriesConsumed = summary.caloriesConsumed
            existing.caloriesBurned = summary.caloriesBurned
            existing.netCalories = Int(summary.netBalance)
            existing.trendRaw = summary.trend.rawValue
            existing.weightKg = profile.weightKg
        } else {
            let newSummary = GroupDailySummary(
                memberName: memberName,
                date: today,
                caloriesConsumed: summary.caloriesConsumed,
                caloriesBurned: summary.caloriesBurned,
                netCalories: Int(summary.netBalance),
                trend: summary.trend,
                weightKg: profile.weightKg,
                memberID: memberID
            )
            newSummary.group = group
            group.summaries.append(newSummary)
            modelContext.insert(newSummary)
        }
    }

    func todaySummaries(for group: FitnessGroup) -> [GroupDailySummary] {
        todaySummariesForInviteCode(group.inviteCode)
    }
}

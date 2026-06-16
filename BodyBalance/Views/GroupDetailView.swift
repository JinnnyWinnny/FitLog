import SwiftUI
import SwiftData

struct GroupDetailView: View {
    let group: FitnessGroup

    @Query private var profiles: [UserProfile]
    @Query(sort: \FoodEntry.date, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: \ExerciseEntry.date, order: .reverse) private var exerciseEntries: [ExerciseEntry]
    @Query(sort: \WeightLog.date, order: .reverse) private var weightLogs: [WeightLog]
    @Environment(\.modelContext) private var modelContext

    @StateObject private var cloudSync = CloudGroupSyncService.shared
    @State private var memberStatuses: [MemberDayStatus] = []
    @State private var showShareSheet = false

    private var manager: GroupManager {
        GroupManager(modelContext: modelContext)
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("초대 코드")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(group.inviteCode)
                            .font(.title2.bold().monospaced())
                    }

                    Button {
                        showShareSheet = true
                    } label: {
                        Label("코드 공유하기", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    HStack(spacing: 8) {
                        Image(systemName: "icloud.fill")
                            .foregroundStyle(.blue)
                        Text("iCloud로 친구와 기록 공유")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("오늘의 멤버 현황 (\(memberStatuses.count)명)") {
                if memberStatuses.isEmpty {
                    Text("아직 오늘 기록이 없어요. 아래 버튼으로 내 기록을 올려주세요.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(memberStatuses) { status in
                        MemberSummaryRow(status: status)
                    }
                }
            }

            Section {
                Button("내 기록 동기화") {
                    Task { await syncMySummary() }
                }
            }
        }
        .navigationTitle(group.name)
        .refreshable { await refreshMembers() }
        .task { await refreshMembers() }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [
                "\(AppInfo.displayName) 그룹 '\(group.name)'에 참여하세요! 초대 코드: \(group.inviteCode)"
            ])
        }
    }

    private func refreshMembers() async {
        memberStatuses = manager.memberStatuses(
            inviteCode: group.inviteCode,
            date: Date(),
            cloudSummaries: []
        )
        do {
            let cloud = try await cloudSync.fetchSummaries(inviteCode: group.inviteCode, date: Date())
            memberStatuses = manager.memberStatuses(
                inviteCode: group.inviteCode,
                date: Date(),
                cloudSummaries: cloud
            )
            cloudSync.lastError = nil
        } catch {
            cloudSync.lastError = error.localizedDescription
        }
    }

    private func syncMySummary() async {
        guard let profile = profiles.first else { return }
        await manager.syncSummary(
            for: Date(),
            group: group,
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            weightLogs: weightLogs
        )
        await refreshMembers()
    }
}

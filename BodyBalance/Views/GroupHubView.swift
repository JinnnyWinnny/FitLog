import SwiftUI
import SwiftData

struct GroupHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FitnessGroup.createdAt, order: .reverse) private var groups: [FitnessGroup]
    @Query private var profiles: [UserProfile]
    @Query(sort: \FoodEntry.date, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: \ExerciseEntry.date, order: .reverse) private var exerciseEntries: [ExerciseEntry]
    @Query(sort: \WeightLog.date, order: .reverse) private var weightLogs: [WeightLog]

    @StateObject private var cloudSync = CloudGroupSyncService.shared

    @State private var selectedDate = Calendar.current.startOfDay(for: Date())
    @State private var memberStatuses: [MemberDayStatus] = []
    @State private var isRefreshing = false
    @State private var showCreateSheet = false
    @State private var showJoinSheet = false
    @State private var showProfileSheet = false
    @State private var showManageSheet = false

    private var myMembership: FitnessGroup? {
        groups.first { $0.memberID == AppIdentity.memberID } ?? groups.first
    }

    private var uniqueInviteCodes: [String] {
        var seen = Set<String>()
        return groups.compactMap { group in
            guard !seen.contains(group.inviteCode) else { return nil }
            seen.insert(group.inviteCode)
            return group.inviteCode
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let membership = myMembership {
                    groupContent(membership)
                } else {
                    emptyState
                }
            }
            .navigationTitle("그룹")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showProfileSheet = true
                    } label: {
                        Image(systemName: "person.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showCreateSheet = true
                        } label: {
                            Label("그룹 만들기", systemImage: "plus")
                        }
                        Button {
                            showJoinSheet = true
                        } label: {
                            Label("초대 코드로 참여", systemImage: "person.badge.plus")
                        }
                        if !groups.isEmpty {
                            Button {
                                showManageSheet = true
                            } label: {
                                Label("그룹 관리", systemImage: "list.bullet")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .refreshable {
                await refreshMembers()
            }
            .task(id: selectedDate) {
                await refreshMembers()
            }
            .onAppear {
                Task { await syncMyRecord() }
            }
            .sheet(isPresented: $showCreateSheet) {
                CreateGroupView(
                    memberName: profiles.first?.name ?? "나",
                    onComplete: { Task { await refreshMembers() } }
                )
            }
            .sheet(isPresented: $showJoinSheet) {
                JoinGroupView(
                    memberName: profiles.first?.name ?? "나",
                    onComplete: { Task { await refreshMembers() } }
                )
            }
            .sheet(isPresented: $showProfileSheet) {
                ProfileView()
            }
            .sheet(isPresented: $showManageSheet) {
                GroupManageSheet(groups: groups)
            }
        }
    }

    @ViewBuilder
    private func groupContent(_ membership: FitnessGroup) -> some View {
        VStack(spacing: 20) {
            VStack(spacing: 0) {
                DayPickerHeader(selectedDate: $selectedDate)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(membership.name)
                            .font(.title2.bold())
                        Text("코드: \(membership.inviteCode)")
                            .font(.subheadline.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if membership.isOwner {
                        Text("방장")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.15))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }

                ShareLink(
                    item: "\(AppInfo.displayName) '\(membership.name)' 그룹 초대 코드: \(membership.inviteCode)"
                ) {
                    Label("친구에게 코드 공유", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                HStack(spacing: 8) {
                    Image(systemName: "icloud.fill")
                        .foregroundStyle(.blue)
                    Text(cloudSync.syncMessage.isEmpty ? "iCloud로 친구와 실시간 공유" : cloudSync.syncMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let error = cloudSync.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("\(selectedDate.dayLabel) 멤버 (\(memberStatuses.count)명)")
                        .font(.headline)
                    Spacer()
                    if isRefreshing {
                        ProgressView()
                    }
                }

                if memberStatuses.isEmpty {
                    Text("아직 \(selectedDate.dayLabel) 기록이 없어요. 아래 버튼으로 내 기록을 올려보세요.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(memberStatuses) { status in
                        MemberSummaryRow(status: status)
                        if status.id != memberStatuses.last?.id {
                            Divider()
                        }
                    }
                }

                Button {
                    Task { await syncMyRecord() }
                } label: {
                    Label("내 \(selectedDate.dayLabel) 기록 올리기", systemImage: "arrow.triangle.2.circlepath")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .padding()
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            ContentUnavailableView(
                "그룹이 없어요",
                systemImage: "person.3.fill",
                description: Text("친구와 초대 코드로 그룹을 만들고 iCloud로 기록을 공유하세요")
            )

            VStack(spacing: 12) {
                Button("그룹 만들기") { showCreateSheet = true }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                Button("초대 코드로 참여") { showJoinSheet = true }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal)
        }
        .padding()
    }

    private func refreshMembers() async {
        guard let membership = myMembership else { return }
        let manager = GroupManager(modelContext: modelContext)

        memberStatuses = manager.memberStatuses(
            inviteCode: membership.inviteCode,
            date: selectedDate,
            cloudSummaries: []
        )

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let cloud = try await cloudSync.fetchSummaries(
                inviteCode: membership.inviteCode,
                date: selectedDate
            )
            memberStatuses = manager.memberStatuses(
                inviteCode: membership.inviteCode,
                date: selectedDate,
                cloudSummaries: cloud
            )
            cloudSync.lastError = nil
        } catch {
            cloudSync.lastError = error.localizedDescription
        }
    }

    private func syncMyRecord() async {
        guard let membership = myMembership, let profile = profiles.first else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        let manager = GroupManager(modelContext: modelContext)
        await manager.syncSummary(
            for: selectedDate,
            group: membership,
            profile: profile,
            foodEntries: foodEntries,
            exerciseEntries: exerciseEntries,
            weightLogs: weightLogs
        )
        await refreshMembers()
    }
}

struct GroupManageSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let groups: [FitnessGroup]

    private var uniqueGroups: [FitnessGroup] {
        var seen = Set<String>()
        return groups.filter { group in
            guard !seen.contains(group.inviteCode) else { return false }
            seen.insert(group.inviteCode)
            return true
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(uniqueGroups) { group in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name).font(.headline)
                        Text("코드: \(group.inviteCode)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .onDelete(perform: deleteGroups)
            }
            .navigationTitle("그룹 관리")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }

    private func deleteGroups(at offsets: IndexSet) {
        let manager = GroupManager(modelContext: modelContext)
        for index in offsets {
            let group = uniqueGroups[index]
            for g in manager.groupsMatching(inviteCode: group.inviteCode) {
                modelContext.delete(g)
            }
        }
    }
}

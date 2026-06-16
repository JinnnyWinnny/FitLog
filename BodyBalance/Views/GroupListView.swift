import SwiftUI
import SwiftData

struct GroupListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FitnessGroup.createdAt, order: .reverse) private var groups: [FitnessGroup]
    @Query private var profiles: [UserProfile]

    @State private var showCreateSheet = false
    @State private var showJoinSheet = false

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
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("같은 기기에서 테스트 가능", systemImage: "iphone")
                            .font(.subheadline.bold())
                        Text("초대 코드로 참여하면 iCloud를 통해 친구 기록을 볼 수 있어요. 그룹 탭에서 날짜별로 확인할 수 있습니다.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                if uniqueGroups.isEmpty {
                    ContentUnavailableView(
                        "그룹이 없어요",
                        systemImage: "person.3",
                        description: Text("친구들과 함께 체중 관리 목표를 공유해보세요")
                    )
                } else {
                    ForEach(uniqueGroups) { group in
                        NavigationLink {
                            GroupDetailView(group: group)
                        } label: {
                            GroupRowView(
                                group: group,
                                memberCount: GroupManager(modelContext: modelContext)
                                    .todaySummariesForInviteCode(group.inviteCode).count
                            )
                        }
                    }
                    .onDelete(perform: deleteGroups)
                }
            }
            .navigationTitle("그룹")
            .toolbar {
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
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showCreateSheet) {
                CreateGroupView(memberName: profiles.first?.name ?? "나")
            }
            .sheet(isPresented: $showJoinSheet) {
                JoinGroupView(memberName: profiles.first?.name ?? "나")
            }
        }
    }

    private func deleteGroups(at offsets: IndexSet) {
        let manager = GroupManager(modelContext: modelContext)
        for index in offsets {
            let group = uniqueGroups[index]
            let related = manager.groupsMatching(inviteCode: group.inviteCode)
            for g in related {
                modelContext.delete(g)
            }
        }
    }
}

struct GroupRowView: View {
    let group: FitnessGroup
    var memberCount: Int = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(group.name)
                    .font(.headline)
                if group.isOwner {
                    Text("방장")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.15))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                }
            }
            HStack {
                Text("코드: \(group.inviteCode)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if memberCount > 0 {
                    Text("· 오늘 \(memberCount)명 기록")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

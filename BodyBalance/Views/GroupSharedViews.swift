import SwiftUI
import SwiftData
import UIKit

struct MemberSummaryRow: View {
    let status: MemberDayStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Text(status.memberName)
                        .font(.headline)
                    if status.isMe {
                        Text("나")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }
                Spacer()
                TrendBadge(trend: status.trend)
                    .font(.caption)
            }

            HStack(spacing: 12) {
                statItem(icon: "fork.knife", label: "섭취", value: "\(status.caloriesConsumed)", color: .orange)
                statItem(icon: "figure.run", label: "운동", value: "\(status.caloriesBurned)", color: .green)
                statItem(
                    icon: "equal.circle",
                    label: "순",
                    value: formattedNet(status.netCalories),
                    color: Color.trendColor(status.trend)
                )
            }

            if let weight = status.weightKg {
                Label(String(format: "%.1f kg", weight), systemImage: "scalemass")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }

    private func statItem(icon: String, label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(label, systemImage: icon)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("\(value) kcal")
                .font(.subheadline.bold())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func formattedNet(_ net: Int) -> String {
        net >= 0 ? "+\(net)" : "\(net)"
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct CreateGroupView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let memberName: String
    var onComplete: (() -> Void)?

    @State private var groupName = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("그룹 정보") {
                    TextField("그룹 이름 (예: 다이어트 챌린지)", text: $groupName)
                }
                Section {
                    Text("그룹을 만들면 초대 코드가 생성됩니다. 친구에게 코드를 공유하면 iCloud로 기록이 동기화됩니다.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("그룹 만들기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("만들기") {
                        let manager = GroupManager(modelContext: modelContext)
                        _ = manager.createGroup(name: groupName, memberName: memberName)
                        onComplete?()
                        dismiss()
                    }
                    .disabled(groupName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct JoinGroupView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let memberName: String
    var onComplete: (() -> Void)?

    @State private var inviteCode = ""
    @State private var joinAsName = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("초대 코드") {
                    TextField("6자리 코드", text: $inviteCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }

                Section("참여 이름") {
                    TextField("친구에게 보이는 이름", text: $joinAsName)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                Section {
                    Text("친구가 만든 그룹 코드를 입력하세요. 같은 코드로 참여한 사람의 기록이 iCloud를 통해 표시됩니다.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("그룹 참여")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("참여") { join() }
                        .disabled(inviteCode.count < 4)
                }
            }
            .onAppear {
                if joinAsName.isEmpty {
                    joinAsName = memberName.isEmpty ? "나" : memberName
                }
            }
        }
    }

    private func join() {
        let manager = GroupManager(modelContext: modelContext)
        let name = joinAsName.trimmingCharacters(in: .whitespaces)
        if manager.joinGroup(inviteCode: inviteCode, memberName: name) != nil {
            onComplete?()
            dismiss()
        } else {
            errorMessage = "유효하지 않은 초대 코드입니다"
        }
    }
}

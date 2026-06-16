import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var appleSignIn = AppleSignInService.shared
    @Query private var profiles: [UserProfile]
    @Query(sort: \WeightLog.date, order: .reverse) private var weightLogs: [WeightLog]

    @State private var showEditSheet = false
    @State private var showWeightSheet = false

    private var profile: UserProfile? { profiles.first }

    private var effectiveWeight: EffectiveWeight? {
        guard let profile else { return nil }
        return CalorieCalculator.effectiveWeight(
            on: Date(),
            profile: profile,
            weightLogs: weightLogs,
            foodEntries: [],
            exerciseEntries: []
        )
    }

    var body: some View {
        NavigationStack {
            List {
                Section("계정") {
                    LabeledContent("Apple ID", value: appleSignIn.isSignedIn ? "연동됨" : "미연동")
                    LabeledContent("iCloud", value: appleSignIn.iCloudAvailable ? "연동됨" : "미연동")
                    if appleSignIn.isSignedIn {
                        Button("Apple ID 로그아웃", role: .destructive) {
                            appleSignIn.signOut()
                        }
                    }
                }

                if let profile {
                    Section("몸무게") {
                        if let weight = effectiveWeight {
                            LabeledContent("현재", value: "\(String(format: "%.1f", weight.weightKg)) kg")
                            LabeledContent("상태", value: weight.label)
                        }
                        Button("몸무게 기록") {
                            showWeightSheet = true
                        }
                    }

                    if !weightLogs.isEmpty {
                        Section("몸무게 기록") {
                            ForEach(weightLogs.prefix(14)) { log in
                                HStack {
                                    Text(log.date.formatted(date: .abbreviated, time: .omitted))
                                    Spacer()
                                    Text("\(String(format: "%.1f", log.weightKg)) kg")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    Section("내 정보") {
                        LabeledContent("이름", value: profile.name.isEmpty ? "미설정" : profile.name)
                        LabeledContent("나이", value: "\(profile.age)세")
                        LabeledContent("성별", value: profile.gender.rawValue)
                        LabeledContent("키", value: "\(String(format: "%.1f", profile.heightCm)) cm")
                        LabeledContent("목표 몸무게", value: "\(String(format: "%.1f", profile.targetWeightKg)) kg")
                        LabeledContent("활동 수준", value: profile.activityLevel.rawValue)
                    }

                    Section("칼로리 정보") {
                        LabeledContent("기초대사량 (BMR)", value: "\(Int(profile.bmr)) kcal")
                        LabeledContent("하루 소모 (TDEE)", value: "\(Int(profile.tdee)) kcal")
                    }

                    Section {
                        Button("프로필 수정") {
                            showEditSheet = true
                        }
                    }
                } else {
                    ContentUnavailableView(
                        "프로필 없음",
                        systemImage: "person.crop.circle",
                        description: Text("온보딩을 완료해주세요")
                    )
                }
            }
            .navigationTitle("프로필")
            .sheet(isPresented: $showEditSheet) {
                if let profile {
                    EditProfileView(profile: profile)
                }
            }
            .sheet(isPresented: $showWeightSheet) {
                if let profile, let weight = effectiveWeight {
                    LogWeightSheet(profile: profile, initialWeight: weight.weightKg)
                }
            }
        }
    }
}

struct EditProfileView: View {
    @Bindable var profile: UserProfile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("기본 정보") {
                    TextField("이름", text: $profile.name)
                    HStack {
                        Text("나이 (만)")
                        Spacer()
                        TextField("30", value: $profile.age, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("성별", selection: $profile.gender) {
                        ForEach(Gender.allCases) { g in
                            Text(g.rawValue).tag(g)
                        }
                    }
                }

                Section("체형") {
                    HStack {
                        Text("키 (cm)")
                        Spacer()
                        TextField("170", value: $profile.heightCm, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("몸무게 (kg)")
                        Spacer()
                        TextField("65", value: $profile.weightKg, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("목표 (kg)")
                        Spacer()
                        TextField("60", value: $profile.targetWeightKg, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("활동 수준") {
                    Picker("활동", selection: $profile.activityLevel) {
                        ForEach(ActivityLevel.allCases) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                }

                Section {
                    Text("몸무게는 홈 또는 몸무게 기록에서 매일 업데이트해주세요. 기록이 없으면 칼로리 데이터로 예측합니다.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("프로필 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }
}

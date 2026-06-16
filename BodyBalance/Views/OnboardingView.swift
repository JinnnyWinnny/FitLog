import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var hasProfile: Bool

    @State private var name = ""
    @State private var weight = ""
    @State private var height = ""
    @State private var age = ""
    @State private var targetWeight = ""
    @State private var gender: Gender = .female
    @State private var activityLevel: ActivityLevel = .moderate
    @State private var currentStep = 0

    private var isStep1Valid: Bool {
        guard let w = Double(weight), let h = Double(height), let a = Int(age) else { return false }
        return w > 0 && h > 0 && a > 0 && a < 120
    }

    private var isStep2Valid: Bool {
        guard let t = Double(targetWeight) else { return false }
        return t > 0
    }

    private var isFullyValid: Bool {
        isStep1Valid && isStep2Valid
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: Double(currentStep + 1), total: 3)
                    .padding()

                TabView(selection: $currentStep) {
                    step1View.tag(0)
                    step2View.tag(1)
                    step3View.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentStep)
            }
            .navigationTitle("시작하기")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if name.isEmpty, let appleName = AppleSignInService.shared.displayName {
                    name = appleName
                }
            }
        }
    }

    private var step1View: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("기본 정보")
                        .font(.title.bold())
                    Text("체중 관리를 위한 기본 정보를 입력해주세요")
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 16) {
                    TextField("이름 (선택)", text: $name)
                        .textFieldStyle(.roundedBorder)

                    Picker("성별", selection: $gender) {
                        ForEach(Gender.allCases) { g in
                            Text(g.rawValue).tag(g)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        VStack(alignment: .leading) {
                            Text("키 (cm)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("170", text: $height)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                        }
                        VStack(alignment: .leading) {
                            Text("몸무게 (kg)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            TextField("65", text: $weight)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                        }
                    }

                    VStack(alignment: .leading) {
                        Text("나이 (만)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("30", text: $age)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                Spacer(minLength: 40)

                Button("다음") {
                    currentStep = 1
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
                .disabled(!isStep1Valid)
            }
            .padding()
        }
    }

    private var step2View: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("목표 설정")
                        .font(.title.bold())
                    Text("달성하고 싶은 목표 몸무게를 설정하세요")
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("목표 몸무게 (kg)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("60", text: $targetWeight)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                }

                if let w = Double(weight), let t = Double(targetWeight), w != t {
                    let diff = t - w
                    HStack {
                        Image(systemName: diff > 0 ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                            .foregroundStyle(diff > 0 ? .orange : .green)
                        Text(diff > 0 ? "\(String(format: "%.1f", diff))kg 증량 목표" : "\(String(format: "%.1f", abs(diff)))kg 감량 목표")
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Spacer(minLength: 40)

                HStack {
                    Button("이전") { currentStep = 0 }
                        .buttonStyle(.bordered)
                    Button("다음") { currentStep = 2 }
                        .buttonStyle(.borderedProminent)
                        .disabled(!isStep2Valid)
                }
            }
            .padding()
        }
    }

    private var step3View: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("활동 수준")
                        .font(.title.bold())
                    Text("평소 활동량을 선택하면 하루 권장 칼로리를 계산해요")
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 8) {
                    ForEach(ActivityLevel.allCases) { level in
                        Button {
                            activityLevel = level
                        } label: {
                            HStack {
                                Text(level.rawValue)
                                Spacer()
                                if activityLevel == level {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                            .padding()
                            .background(activityLevel == level ? Color.blue.opacity(0.1) : Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let w = Double(weight), let h = Double(height), let a = Int(age) {
                    let bmr = CalorieCalculator.bmr(weightKg: w, heightCm: h, gender: gender, age: a)
                    let tdee = CalorieCalculator.tdee(bmr: bmr, activityLevel: activityLevel)
                    Text("예상 하루 소모: \(Int(tdee)) kcal")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Spacer(minLength: 40)

                HStack {
                    Button("이전") { currentStep = 1 }
                        .buttonStyle(.bordered)
                    Button("시작하기") { saveProfile() }
                        .buttonStyle(.borderedProminent)
                        .disabled(!isFullyValid)
                }
            }
            .padding()
        }
    }

    private func saveProfile() {
        guard let w = Double(weight), let h = Double(height), let a = Int(age), let t = Double(targetWeight) else { return }

        let profile = UserProfile(
            name: name,
            weightKg: w,
            heightCm: h,
            age: a,
            gender: gender,
            targetWeightKg: t,
            activityLevel: activityLevel
        )
        modelContext.insert(profile)
        modelContext.insert(WeightLog(date: Date(), weightKg: w))
        hasProfile = true
    }
}

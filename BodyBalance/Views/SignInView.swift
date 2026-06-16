import AuthenticationServices
import SwiftUI

struct SignInView: View {
    @ObservedObject private var appleSignIn = AppleSignInService.shared

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "figure.run.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(.green)

                Text(AppInfo.displayName)
                    .font(.largeTitle.bold())

                Text("Apple ID로 로그인하면\n기록이 안전하게 연동됩니다")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 12) {
                featureRow(icon: "person.3.fill", title: "그룹 공유", subtitle: "친구와 iCloud로 운동·식사 기록 공유")
                featureRow(icon: "icloud.fill", title: "iCloud 연동", subtitle: "기기를 바꿔도 같은 계정으로 연결")
                featureRow(icon: "heart.fill", title: "Apple Health", subtitle: "운동 기록 자동 가져오기")
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)

            VStack(spacing: 12) {
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName]
                } onCompletion: { result in
                    switch result {
                    case .success(let authorization):
                        appleSignIn.handleSignIn(authorization)
                    case .failure(let error):
                        appleSignIn.lastError = error.localizedDescription
                    }
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 12))

#if DEBUG
                Button {
                    appleSignIn.signInForDevelopment()
                } label: {
                    Label("개발용 임시 로그인 (DEBUG)", systemImage: "hammer.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .buttonStyle(.bordered)
                .tint(.orange)
#endif

                if let error = appleSignIn.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                if appleSignIn.isSignedIn && !appleSignIn.iCloudAvailable {
                    Label("iCloud 로그인이 필요합니다. 설정 > Apple ID > iCloud를 확인해주세요.", systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal)

            Spacer()

            Text("로그인해도 Apple은 이메일을 FitLog에 공유하지 않을 수 있습니다.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .padding(.bottom)
        }
        .task {
            await appleSignIn.refreshSession()
        }
    }

    private func featureRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.green)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    SignInView()
}

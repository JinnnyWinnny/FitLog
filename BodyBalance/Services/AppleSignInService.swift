import AuthenticationServices
import CloudKit
import Foundation

@MainActor
final class AppleSignInService: ObservableObject {
    static let shared = AppleSignInService()

    static let appleUserIDKey = "fitlog.appleUserID"
    static let appleDisplayNameKey = "fitlog.appleDisplayName"

    @Published private(set) var isSignedIn = false
    @Published private(set) var userIdentifier: String?
    @Published private(set) var displayName: String?
    @Published private(set) var iCloudAvailable = false
    @Published var lastError: String?

    private init() {
        userIdentifier = UserDefaults.standard.string(forKey: Self.appleUserIDKey)
        displayName = UserDefaults.standard.string(forKey: Self.appleDisplayNameKey)
        isSignedIn = userIdentifier != nil
        Task {
            await refreshSession()
        }
    }

    func refreshSession() async {
        if let userID = userIdentifier {
            await validateCredential(userID: userID)
        }
        await refreshiCloudStatus()
    }

    func handleSignIn(_ authorization: ASAuthorization) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            lastError = "Apple ID 로그인에 실패했습니다."
            return
        }

        let userID = credential.user
        userIdentifier = userID
        isSignedIn = true
        lastError = nil
        UserDefaults.standard.set(userID, forKey: Self.appleUserIDKey)

        if let fullName = credential.fullName {
            let formatted = PersonNameComponentsFormatter.localizedString(from: fullName, style: .default)
            if !formatted.isEmpty {
                displayName = formatted
                UserDefaults.standard.set(formatted, forKey: Self.appleDisplayNameKey)
            }
        }

        Task { await refreshiCloudStatus() }
    }

    func signOut() {
        userIdentifier = nil
        displayName = nil
        isSignedIn = false
        iCloudAvailable = false
        lastError = nil
        UserDefaults.standard.removeObject(forKey: Self.appleUserIDKey)
        UserDefaults.standard.removeObject(forKey: Self.appleDisplayNameKey)
    }

#if DEBUG
    /// 개발/시뮬레이터 테스트용 임시 로그인.
    /// Apple Developer 서명·Sign in with Apple 권한이 준비되기 전까지 앱 내부를 둘러보기 위한 우회입니다.
    /// DEBUG 빌드에서만 컴파일되며, 실제 출시(Release) 빌드에는 포함되지 않습니다.
    func signInForDevelopment() {
        let devUserID = "dev.local.user"
        userIdentifier = devUserID
        displayName = "개발 테스터"
        isSignedIn = true
        lastError = nil
        UserDefaults.standard.set(devUserID, forKey: Self.appleUserIDKey)
        UserDefaults.standard.set(displayName, forKey: Self.appleDisplayNameKey)
    }
#endif

    private func validateCredential(userID: String) async {
#if DEBUG
        // 개발용 임시 로그인은 Apple 서버에 존재하지 않으므로 검증을 건너뜁니다.
        if userID == "dev.local.user" {
            isSignedIn = true
            return
        }
#endif
        let provider = ASAuthorizationAppleIDProvider()
        let state: ASAuthorizationAppleIDProvider.CredentialState = await withCheckedContinuation { continuation in
            provider.getCredentialState(forUserID: userID) { state, _ in
                continuation.resume(returning: state)
            }
        }

        switch state {
        case .authorized, .transferred:
            isSignedIn = true
        case .revoked, .notFound:
            signOut()
        @unknown default:
            break
        }
    }

    func refreshiCloudStatus() async {
        do {
            let status = try await CKContainer(identifier: "iCloud.com.bodybalance.app").accountStatus()
            iCloudAvailable = status == .available
        } catch {
            iCloudAvailable = false
        }
    }
}

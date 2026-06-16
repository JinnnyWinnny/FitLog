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

    private func validateCredential(userID: String) async {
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

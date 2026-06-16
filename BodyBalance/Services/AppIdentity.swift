import Foundation

enum AppInfo {
    static let displayName = "FitLog"
}

enum AppIdentity {
    private static let memberIDKey = "bodybalance.memberID"

    static var memberID: String {
        if let appleID = UserDefaults.standard.string(forKey: AppleSignInService.appleUserIDKey) {
            return appleID
        }
        if let existing = UserDefaults.standard.string(forKey: memberIDKey) {
            return existing
        }
        let id = UUID().uuidString
        UserDefaults.standard.set(id, forKey: memberIDKey)
        return id
    }
}

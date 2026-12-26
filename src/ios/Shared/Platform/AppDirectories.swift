import Foundation

/// The app's data directories, on iOS and macOS. Use these instead of
/// `FileManager.default.urls(for:in:)` / `NSHomeDirectory()` in shared code.
///
/// iOS: the same URLs as before (the app sandbox). macOS: one root,
/// ~/Library/Application Support/<bundle id>/, laid out like the iOS sandbox
/// (Documents/, Library/, Library/Application Support/); caches in
/// ~/Library/Caches/<bundle id>/. Never the user's own ~/Documents.
/// The paths come from MinisAppDirectories.m, which Objective-C code calls
/// directly.
enum AppDirectories {
    /// iOS `.documentDirectory`.
    static var documents: URL { URL(fileURLWithPath: MinisDocumentsDirectory(), isDirectory: true) }
    /// iOS `.libraryDirectory`.
    static var library: URL { URL(fileURLWithPath: MinisLibraryDirectory(), isDirectory: true) }
    /// iOS `.applicationSupportDirectory`.
    static var applicationSupport: URL { URL(fileURLWithPath: MinisApplicationSupportDirectory(), isDirectory: true) }
    /// iOS `.cachesDirectory`.
    static var caches: URL { URL(fileURLWithPath: MinisCachesDirectory(), isDirectory: true) }
    /// iOS `NSHomeDirectory()` (the sandbox root); macOS the data root.
    static var home: String { MinisHomeDirectory() }

    /// The App Group container (`group.com.openminis.app`). iOS: the system's
    /// group container, unchanged. macOS: <root>/AppGroup - the native app has
    /// no app group, and ~/Library/Group Containers/group.com.openminis.app
    /// belongs to the iPad app installed on the same Mac, whose data must not
    /// be read or written here.
    static func appGroupContainer(_ groupID: String) -> URL? {
        #if os(iOS)
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
        #else
        let url = URL(fileURLWithPath: MinisHomeDirectory(), isDirectory: true)
            .appendingPathComponent("AppGroup", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
        #endif
    }

    /// Like `appGroupContainer`, but never nil. iOS returns nil from
    /// `containerURL(forSecurityApplicationGroupIdentifier:)` when the
    /// process has no entitlement for the group — exactly what an unsigned
    /// or free-provisioned sideload gets — and code that force-unwrapped
    /// that nil crashed at launch (EXC_BREAKPOINT in minisAppGroupRoot).
    /// Fall back to a directory inside this process's own sandbox so the
    /// app still runs: app-group-only surfaces (the Files-visible
    /// FileProvider layout, extension sharing) degrade to sandbox-local
    /// storage until the app is installed with the entitlement.
    static func appGroupContainerOrSandboxFallback(_ groupID: String) -> URL {
        if let url = appGroupContainer(groupID) { return url }
        let fallback = applicationSupport
            .appendingPathComponent("AppGroupFallback", isDirectory: true)
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        NSLog("AppDirectories: App Group %@ is not provisioned; using sandbox fallback %@", groupID, fallback.path)
        return fallback
    }
}

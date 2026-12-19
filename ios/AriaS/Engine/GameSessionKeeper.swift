import Foundation

final class GameSessionKeeper {
    static let shared = GameSessionKeeper()

    final class Entry {
        let session: AriaSEngineSession
        let releaseScope: (() -> Void)?
        init(session: AriaSEngineSession, releaseScope: (() -> Void)?) {
            self.session = session
            self.releaseScope = releaseScope
        }
    }

    private let lock = NSLock()
    private var current: Entry?
    private var currentKey: String?

    var hasLiveSession: Bool {
        lock.lock()
        defer { lock.unlock() }
        return current != nil
    }

    func keep(session: AriaSEngineSession, key: String, releaseScope: (() -> Void)?) {
        lock.lock()
        defer { lock.unlock() }
        // 已有别的会话被保活时先彻底收掉，避免同时跑两个引擎。
        if let old = current, old.session !== session {
            old.session.stop { old.releaseScope?() }
        }
        current = Entry(session: session, releaseScope: releaseScope)
        currentKey = key
        LaunchDiagnostics.log("[SessionKeeper] keep session key=\(key)")
    }

    /// [SessionKeeper] read-only lookup used when the player view is constructed
    func peek(key: String) -> AriaSEngineSession? {
        lock.lock()
        defer { lock.unlock() }
        guard currentKey == key else { return nil }
        return current?.session
    }

    func take(key: String) -> Entry? {
        lock.lock()
        defer { lock.unlock() }
        guard currentKey == key, let entry = current else { return nil }
        current = nil
        currentKey = nil
        LaunchDiagnostics.log("[SessionKeeper] resume session key=\(key)")
        return entry
    }

    func drop() {
        lock.lock()
        defer { lock.unlock() }
        guard let entry = current else { return }
        current = nil
        currentKey = nil
        entry.session.stop { entry.releaseScope?() }
    }
}

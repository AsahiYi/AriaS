import Darwin
import Foundation
import SwiftUI
import UIKit

enum LaunchDiagnostics {
    private static let lock = NSLock()
    private static let ioLock = NSLock()
    static let preference = "lilas.debug.enabled"
    private static var enabled = UserDefaults.standard.bool(forKey: preference)
    static var isEnabled: Bool { lock.withLock { enabled } }
    private static var previousActions: [Int32: sigaction] = [:]
    fileprivate static var previousExceptionHandler: (@convention(c) (NSException) -> Void)?
    private static var observersInstalled = false

    static func setEnabled(_ value: Bool) {
        var pendingToWrite: [String] = []
        lock.withLock {
            enabled = value
            if !value {
                pendingToWrite = drainLogBufferLocked()
                for (sig, var action) in previousActions { sigaction(sig, &action, nil) }
                if !previousActions.isEmpty { NSSetUncaughtExceptionHandler(previousExceptionHandler) }
                previousActions.removeAll()
                logFlushTimer?.cancel()
                logFlushTimer = nil
                memorySampleTimer?.cancel()
                memorySampleTimer = nil
            }
        }
        if !pendingToWrite.isEmpty {
            writeLinesToDisk(pendingToWrite)
        }
        if value { installCrashHandlersIfNeeded() }
    }
    private static var cLogPathBuffer: UnsafeMutablePointer<CChar>? = nil
    private static var cCrashFlagPathBuffer: UnsafeMutablePointer<CChar>? = nil
    private static var backtraceBuffer: UnsafeMutablePointer<UnsafeMutableRawPointer?>? = nil
    private static let backtraceCapacity: Int32 = 32
    fileprivate static var fatalSignalHandled: Int32 = 0

    private static let logBufferedMode: Bool =
        ProcessInfo.processInfo.environment["LILAS_LOG_BUFFERED"] != "0"
    private static var logBuffer: [String] = []
    private static var logBufferLastFlushUptime: TimeInterval = 0
    private static let logBufferMaxLines = 32
    private static let logBufferMaxDelay: TimeInterval = 2.0
    private static var logFlushTimer: DispatchSourceTimer? = nil
    /// Always-on lightweight ring buffer (last 120 lines) so fatal errors or Compatibility Doctor
    /// can still capture recent launch context even if the user had Debug mode turned off.
    private static var recentRing: [String] = []
    private static let recentRingCapacity = 120
    private static var memorySampleTimer: DispatchSourceTimer? = nil

    static var logsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Logs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var lastLaunchLogURL: URL {
        logsDirectory.appendingPathComponent("last_launch.log")
    }

    private static var crashMarkerURL: URL {
        logsDirectory.appendingPathComponent(".last_crash_marker")
    }

    static func installCrashHandlersIfNeeded() {
        lock.lock()
        defer { lock.unlock() }
        guard enabled, previousActions.isEmpty else { return }

        _ = logsDirectory
        // Auto-trim any oversized legacy log file (e.g. from an earlier signal loop) so UI stays instant.
        trimOversizedLogIfNeededLocked()

        if cLogPathBuffer == nil {
            cLogPathBuffer = strdup(lastLaunchLogURL.path)
            cCrashFlagPathBuffer = strdup(crashMarkerURL.path)
            let btBuf = UnsafeMutablePointer<UnsafeMutableRawPointer?>.allocate(capacity: Int(backtraceCapacity))
            btBuf.initialize(repeating: nil, count: Int(backtraceCapacity))
            backtraceBuffer = btBuf

        }
        previousExceptionHandler = NSGetUncaughtExceptionHandler()
        NSSetUncaughtExceptionHandler { exception in
            let reason = exception.reason ?? "(no reason)"
            let stack = exception.callStackSymbols.prefix(24).joined(separator: "\n  ")
            let text = "[CRASH][NSException] \(exception.name.rawValue): \(reason)\n  \(stack)\n"
            if let logPath = LaunchDiagnostics.cLogPathBuffer {
                let fd = Darwin.open(logPath, O_WRONLY | O_CREAT | O_APPEND, mode_t(0o644))
                if fd >= 0 {
                    text.withCString { ptr in _ = Darwin.write(fd, ptr, strlen(ptr)) }
                    Darwin.fsync(fd)
                    Darwin.close(fd)
                }
            }
            LaunchDiagnostics.writeCrashMarkerFileSync(label: "NSException: \(exception.name.rawValue)")
            LaunchDiagnostics.previousExceptionHandler?(exception)
        }

        let signals: [Int32] = [SIGABRT, SIGSEGV, SIGBUS, SIGILL, SIGTRAP, SIGFPE]
        for sig in signals {
            var action = sigaction()
            action.__sigaction_u.__sa_handler = lilasSignalCrashHandler
            action.sa_mask = 0
            action.sa_flags = SA_RESETHAND
            var old = sigaction()
            if sigaction(sig, &action, &old) == 0 { previousActions[sig] = old }
        }

        if !observersInstalled {
            observersInstalled = true
            NotificationCenter.default.addObserver(
                forName: UIApplication.didReceiveMemoryWarningNotification,
                object: nil,
                queue: .main
            ) { _ in
                let mb = LaunchDiagnostics.currentMemoryFootprintMB()
                LaunchDiagnostics.log(String(format: "[WARN][MEM] iOS MemoryWarning received! physFootprint=%.1f MB", mb))
            }

            NotificationCenter.default.addObserver(
                forName: UIApplication.willTerminateNotification,
                object: nil,
                queue: .main
            ) { _ in
                LaunchDiagnostics.flushLog()
            }
            NotificationCenter.default.addObserver(
                forName: UIApplication.didEnterBackgroundNotification,
                object: nil,
                queue: .main
            ) { _ in
                LaunchDiagnostics.flushLog()
            }

        }
        if logBufferedMode && logFlushTimer == nil {
            let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .utility))
            timer.schedule(deadline: .now() + logBufferMaxDelay, repeating: logBufferMaxDelay)
            timer.setEventHandler { LaunchDiagnostics.flushLog() }
            timer.resume()
            logFlushTimer = timer
        }
        if memorySampleTimer == nil {
            let memTimer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .utility))
            memTimer.schedule(deadline: .now() + 15.0, repeating: 15.0)
            memTimer.setEventHandler {
                guard LaunchDiagnostics.isEnabled else { return }
                let mb = LaunchDiagnostics.currentMemoryFootprintMB()
                if mb > 0 {
                    LaunchDiagnostics.log(String(format: "[MEM] physFootprint=%.1f MB", mb))
                }
            }
            memTimer.resume()
            memorySampleTimer = memTimer
        }
    }

    static func currentMemoryFootprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size) / 4
        let kr: kern_return_t = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return -1.0 }
        return Double(info.phys_footprint) / (1024.0 * 1024.0)
    }

    static func beginLaunchSession(gameTitle: String, engineId: String, frameworkName: String, gamePath: String) {
        let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let appBuild = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        let entriesSummary = summarizeGameDirectory(atPath: gamePath)
        let memMB = String(format: "%.1f MB", max(0, currentMemoryFootprintMB()))
        let header = """
        === AriaS Engine Launch Diagnostics ===
        AppVersion: \(appVersion) (\(appBuild))
        Time: \(ISO8601DateFormatter().string(from: Date()))
        Device: \(UIDevice.current.model) | iOS \(UIDevice.current.systemVersion) | RAM=\(memMB)
        AppBundle: \(Bundle.main.bundlePath)
        FrameworksDir: \(Bundle.main.privateFrameworksURL?.path ?? "(nil)")
        GameTitle: \(gameTitle)
        EngineId: \(engineId) | Framework: \(frameworkName)
        GamePath: \(gamePath)
        GameEntries: \(entriesSummary)
        ------------------------------------------
        """

        lock.lock()
        recentRing.removeAll(keepingCapacity: true)
        recentRing.append("[SESSION] \(gameTitle) | engine=\(engineId) | fw=\(frameworkName) | iOS \(UIDevice.current.systemVersion) | RAM=\(memMB)")
        recentRing.append("[ENTRIES] \(entriesSummary)")
        let debugOn = enabled
        lock.unlock()

        guard debugOn else { return }
        installCrashHandlersIfNeeded()
        clearCrashMarker()
        flushLog()

        lock.lock()
        guard enabled else { lock.unlock(); return }
        let prevTail = readPreviousTailLocked(maxTailBytes: 4096, maxLines: 18)
        var initialContent = header + "\n"
        if !prevTail.isEmpty {
            initialContent += "--- Previous Session Tail ---\n"
            initialContent += prevTail + "\n"
            initialContent += "--- Current Session ---\n"
        }
        try? initialContent.write(to: lastLaunchLogURL, atomically: true, encoding: .utf8)
        lock.unlock()
    }

    static func log(_ makeMessage: @autoclosure () -> String) {
        let debugOn = isEnabled
        let message = makeMessage()
        let ts = String(format: "%.3f", ProcessInfo.processInfo.systemUptime)
        let trimmedLine = "[\(ts)] \(message)"
        let line = trimmedLine + "\n"

        var toWrite: [String] = []
        lock.lock()
        if recentRing.count >= recentRingCapacity {
            recentRing.removeFirst(recentRing.count - recentRingCapacity + 1)
        }
        recentRing.append(trimmedLine)

        guard debugOn && enabled else {
            lock.unlock()
            return
        }
        if logBufferedMode {
            if message.contains("[CRASH]") || message.contains("[ERR]") || message.contains("FAILED") {
                toWrite = drainLogBufferLocked()
                toWrite.append(line)
            } else {
                let wasEmpty = logBuffer.isEmpty
                let now = ProcessInfo.processInfo.systemUptime
                if wasEmpty {
                    logBufferLastFlushUptime = now
                }
                logBuffer.append(line)
                if logBuffer.count >= logBufferMaxLines
                    || (!wasEmpty && now - logBufferLastFlushUptime >= logBufferMaxDelay) {
                    toWrite = drainLogBufferLocked()
                }
            }
        } else {
            toWrite = [line]
        }
        lock.unlock()

        if !toWrite.isEmpty {
            writeLinesToDisk(toWrite)
        }
    }

    /// Returns the most recent in-memory diagnostic lines (falls back to disk log tail when Debug mode is enabled).
    static func recentMemoryTail(maxLines: Int = 40) -> String {
        lock.lock()
        let memLines = Array(recentRing.suffix(maxLines))
        let debugOn = enabled
        lock.unlock()
        if !memLines.isEmpty {
            return memLines.joined(separator: "\n")
        }
        if debugOn {
            let full = readLastLaunchLog(maxBytes: 16 * 1024)
            let lines = full.components(separatedBy: .newlines).filter { !$0.isEmpty }
            return lines.suffix(maxLines).joined(separator: "\n")
        }
        return ""
    }

    static func flushLog() {
        lock.lock()
        let pending = drainLogBufferLocked()
        lock.unlock()
        if !pending.isEmpty {
            writeLinesToDisk(pending)
        }
    }

    private static func drainLogBufferLocked() -> [String] {
        guard !logBuffer.isEmpty else { return [] }
        let drained = logBuffer
        logBuffer.removeAll(keepingCapacity: true)
        logBufferLastFlushUptime = ProcessInfo.processInfo.systemUptime
        return drained
    }

    private static func writeLinesToDisk(_ lines: [String]) {
        guard !lines.isEmpty else { return }
        ioLock.lock()
        defer { ioLock.unlock() }
        let path = lastLaunchLogURL.path
        let fd = Darwin.open(path, O_WRONLY | O_CREAT | O_APPEND, mode_t(0o644))
        if fd >= 0 {
            for pending in lines {
                pending.withCString { ptr in
                    let len = strlen(ptr)
                    if len > 0 {
                        _ = Darwin.write(fd, ptr, len)
                    }
                }
            }
            Darwin.fsync(fd)
            Darwin.close(fd)
        }
    }

    static func logFileSignature() -> (size: Int64, mtime: TimeInterval) {
        flushLog()
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: lastLaunchLogURL.path) else {
            return (0, 0)
        }
        let sz = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        let mt = (attrs[.modificationDate] as? Date)?.timeIntervalSinceReferenceDate ?? 0
        return (sz, mt)
    }

    /// Reads at most the head (8 KB) + tail (56 KB) of `last_launch.log` so displaying logs in SwiftUI
    /// is always instantaneous and never freezes the main thread even if a log file is large.
    static func readLastLaunchLog(maxBytes: Int = 64 * 1024) -> String {
        flushLog()
        lock.lock()
        defer { lock.unlock() }

        guard let attrs = try? FileManager.default.attributesOfItem(atPath: lastLaunchLogURL.path),
              let fileSize = (attrs[.size] as? NSNumber)?.intValue,
              fileSize > 0 else {
            return "暂无启动诊断记录。点击启动任意游戏后，系统会自动记录完整加载步骤与引擎输出。"
        }

        guard let fh = try? FileHandle(forReadingFrom: lastLaunchLogURL) else {
            return "无法读取诊断日志文件。"
        }
        defer { try? fh.close() }

        if fileSize <= maxBytes {
            let data = (try? fh.readToEnd()) ?? Data()
            let text = String(decoding: data, as: UTF8.self)
            return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "暂无启动诊断记录。"
                : text
        }

        let headLimit = 8192
        let tailLimit = max(8192, maxBytes - headLimit)
        let headData = (try? fh.read(upToCount: headLimit)) ?? Data()
        let tailOffset = UInt64(max(0, fileSize - tailLimit))
        try? fh.seek(toOffset: tailOffset)
        let tailData = (try? fh.readToEnd()) ?? Data()

        let headText = String(decoding: headData, as: UTF8.self)
        let tailText = String(decoding: tailData, as: UTF8.self)
        return """
        \(headText)
        ... [中间已省略 \(fileSize - headLimit - tailLimit) 字节，完整文件可点击右上角导出] ...
        \(tailText)
        """
    }

    private static func readPreviousTailLocked(maxTailBytes: Int, maxLines: Int) -> String {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: lastLaunchLogURL.path),
              let fileSize = (attrs[.size] as? NSNumber)?.intValue,
              fileSize > 0,
              let fh = try? FileHandle(forReadingFrom: lastLaunchLogURL) else {
            return ""
        }
        defer { try? fh.close() }
        if fileSize > maxTailBytes {
            try? fh.seek(toOffset: UInt64(fileSize - maxTailBytes))
        }
        let data = (try? fh.readToEnd()) ?? Data()
        let raw = String(decoding: data, as: UTF8.self)
        let lines = raw
            .components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !lines.isEmpty else { return "" }
        return lines.suffix(maxLines).joined(separator: "\n")
    }

    static func clearLog() {
        lock.lock()
        logBuffer.removeAll(keepingCapacity: true)
        lock.unlock()
        ioLock.lock()
        defer { ioLock.unlock() }
        try? FileManager.default.removeItem(at: lastLaunchLogURL)
        try? FileManager.default.removeItem(at: crashMarkerURL)
    }

    static func consumePreviousCrashSummary() -> String? {
        lock.lock()
        defer { lock.unlock() }
        guard let text = try? String(contentsOf: crashMarkerURL, encoding: .utf8) else {
            return nil
        }
        try? FileManager.default.removeItem(at: crashMarkerURL)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "上次引擎启动异常中断" : trimmed
    }

    private static func trimOversizedLogIfNeededLocked() {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: lastLaunchLogURL.path),
              let fileSize = (attrs[.size] as? NSNumber)?.intValue,
              fileSize > 256 * 1024,
              let fh = try? FileHandle(forReadingFrom: lastLaunchLogURL) else {
            return
        }
        defer { try? fh.close() }
        let headLimit = 4096
        let tailLimit = 56 * 1024
        let headData = (try? fh.read(upToCount: headLimit)) ?? Data()
        let tailOffset = max(0, fileSize - tailLimit)
        try? fh.seek(toOffset: UInt64(tailOffset))
        let tailData = (try? fh.readToEnd()) ?? Data()
        let notice = "\n[已自动截断旧版超大日志（原大小 \(fileSize) bytes，保留头部 \(headData.count) bytes + 尾部 \(tailData.count) bytes）]\n"
        var trimmed = headData
        trimmed.append(Data(notice.utf8))
        trimmed.append(tailData)
        try? trimmed.write(to: lastLaunchLogURL, options: .atomic)
    }

    private static func summarizeGameDirectory(atPath path: String) -> String {
        let url = URL(fileURLWithPath: path, isDirectory: true)
        guard let items = try? FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return "(目录不可读)"
        }
        let sorted = items.sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
        let preview = sorted.prefix(24).map { entry -> String in
            let isDir = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
            return isDir ? "\(entry.lastPathComponent)/" : entry.lastPathComponent
        }
        let suffix = sorted.count > 24 ? " …(共 \(sorted.count) 项)" : " (共 \(sorted.count) 项)"
        return preview.joined(separator: ", ") + suffix
    }

    private static func clearCrashMarker() {
        lock.lock()
        defer { lock.unlock() }
        try? FileManager.default.removeItem(at: crashMarkerURL)
    }

    private static func writeCrashMarkerFileSync(label: String) {
        guard let pathPtr = cCrashFlagPathBuffer else { return }
        let fd = Darwin.open(pathPtr, O_WRONLY | O_CREAT | O_TRUNC, mode_t(0o644))
        guard fd >= 0 else { return }
        label.withCString { ptr in
            _ = Darwin.write(fd, ptr, strlen(ptr))
        }
        Darwin.fsync(fd)
        Darwin.close(fd)
    }

    /// One-shot async-signal-safe fatal signal & native backtrace writer.
    fileprivate static func writeFatalSignalAndBacktraceAsyncSafe(_ sig: Int32) {
        let msg: StaticString
        switch sig {
        case SIGSEGV: msg = "[CRASH][POSIX] Fatal signal SIGSEGV (segmentation fault / stack overflow)\n"
        case SIGABRT: msg = "[CRASH][POSIX] Fatal signal SIGABRT (abort / uncaught C++ exception)\n"
        case SIGBUS:  msg = "[CRASH][POSIX] Fatal signal SIGBUS (bus error / invalid memory mapping)\n"
        case SIGILL:  msg = "[CRASH][POSIX] Fatal signal SIGILL (illegal instruction)\n"
        case SIGTRAP: msg = "[CRASH][POSIX] Fatal signal SIGTRAP (trap / UIKit main-thread or fatal assertion)\n"
        case SIGFPE:  msg = "[CRASH][POSIX] Fatal signal SIGFPE (arithmetic exception)\n"
        default:      msg = "[CRASH][POSIX] Fatal signal received\n"
        }

        if let logPath = cLogPathBuffer {
            let fd = Darwin.open(logPath, O_WRONLY | O_CREAT | O_APPEND, mode_t(0o644))
            if fd >= 0 {
                _ = Darwin.write(fd, msg.utf8Start, msg.utf8CodeUnitCount)
                if let btBuf = backtraceBuffer {
                    let count = backtrace(btBuf, backtraceCapacity)
                    if count > 0 {
                        backtrace_symbols_fd(btBuf, count, fd)
                    }
                }
                Darwin.fsync(fd)
                Darwin.close(fd)
            }
        }
        if let flagPath = cCrashFlagPathBuffer {
            let fd = Darwin.open(flagPath, O_WRONLY | O_CREAT | O_TRUNC, mode_t(0o644))
            if fd >= 0 {
                _ = Darwin.write(fd, msg.utf8Start, msg.utf8CodeUnitCount)
                Darwin.fsync(fd)
                Darwin.close(fd)
            }
        }
    }
}

private func lilasSignalCrashHandler(_ sig: Int32) {
    if !OSAtomicCompareAndSwap32Barrier(0, 1, &LaunchDiagnostics.fatalSignalHandled) {
        Darwin._exit(128 + sig)
    }
    LaunchDiagnostics.writeFatalSignalAndBacktraceAsyncSafe(sig)
    Darwin.signal(sig, nil)
    Darwin._exit(128 + sig)
}

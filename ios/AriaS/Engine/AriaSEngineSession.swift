import Darwin
import Foundation
import os
import SwiftUI

// MARK: - Modal Dialog & Dynamic Core Menu Models

struct EngineModalButton: Identifiable {
    let id: UInt32
    let label: String
}

struct EngineModalPrompt: Identifiable {
    let id: UInt64
    let title: String
    let message: String
    let buttons: [EngineModalButton]

    #if targetEnvironment(simulator)
    var isInformational: Bool {
        let lowerTitle = title.lowercased()
        let lowerMessage = message.lowercased()
        let infoHints = ["information", "提示", "情報", "情报"]
        let errorHints = ["exception", "失败", "error", "错误", "err:"]
        let titleHit = infoHints.contains { lowerTitle.contains($0) }
        let errorHit = errorHints.contains { lowerMessage.contains($0) }
        return titleHit && !errorHit
    }
    #endif
}

struct EngineSessionMenuItem: Identifiable, Hashable {
    let control: UInt32
    let icon: UInt32
    let label: String

    var id: UInt32 { control }

    var systemImageName: String {
        switch Int32(icon) {
        case AriaSEngineMENU_ICON_QUICK_SAVE: return "bolt.badge.a"
        case AriaSEngineMENU_ICON_QUICK_LOAD: return "arrow.counterclockwise.circle"
        case AriaSEngineMENU_ICON_SAVE: return "square.and.arrow.down"
        case AriaSEngineMENU_ICON_LOAD: return "folder"
        case AriaSEngineMENU_ICON_AUTO: return "play.circle"
        case AriaSEngineMENU_ICON_SKIP: return "forward.fill"
        case AriaSEngineMENU_ICON_BACKLOG: return "text.justify.left"
        case AriaSEngineMENU_ICON_SETTINGS: return "gearshape"
        default: return "sparkles"
        }
    }
}

enum FramePollOutcome {
    case ready
    case unchanged
    case pending
}

// MARK: - Core Declared Configuration Schema (Parsed from CoreApi.describe)

private struct DeclaredConfigField {
    let id: String
    let valueKind: UInt32
    let flags: UInt32
    let choices: [String]
}

// MARK: - Loaded Dynamic Framework Cache (Process-Resident)

private final class LoadedAriaSCore {
    let frameworkName: String
    let dlHandle: UnsafeMutableRawPointer
    let api: UnsafePointer<AriaSEngineCoreApi>
    var moduleOwner: AriaSEngineModuleOwner?
    var moduleOwnerApi: AriaSEngineModuleOwnerApi?
    var refCount: Int = 0
    var configFields: [DeclaredConfigField] = []
    var menuItems: [EngineSessionMenuItem] = []

    init(frameworkName: String, dlHandle: UnsafeMutableRawPointer, api: UnsafePointer<AriaSEngineCoreApi>) {
        self.frameworkName = frameworkName
        self.dlHandle = dlHandle
        self.api = api
    }
}

private enum AriaSCoreLoader {
    private static let lock = NSLock()
    private static let logLock = NSLock()
    private static var loaded: [String: LoadedAriaSCore] = [:]
    private static let logger = Logger(subsystem: "com.lilasgal.app", category: "AriaSCore")
    private static var logCounter: Int = 0

    private static let diagEmit: @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<AriaSEngineLogRecord>?) -> Void = { _, recordPtr in
        // Always capture ERROR/WARN into LaunchDiagnostics' always-on 120-line in-memory ring
        // (zero disk I/O when Debug is off) so Compatibility Doctor has real failure context.
        guard let record = recordPtr?.pointee else { return }
        let debugOn = LaunchDiagnostics.isEnabled
        let isErrOrWarn = (record.level == UInt32(AriaSEngineLOG_ERROR) || record.level == UInt32(AriaSEngineLOG_WARN))
        guard debugOn || isErrOrWarn else { return }
        let msg = AriaSCoreLoader.decodeBytes(record.message)
        if msg.isEmpty { return }
        let target = AriaSCoreLoader.decodeBytes(record.target)
        let prefix = target.isEmpty ? "core" : target
        switch record.level {
        case UInt32(AriaSEngineLOG_ERROR):
            if debugOn { AriaSCoreLoader.logger.error("[\(prefix, privacy: .public)] \(msg, privacy: .public)") }
            LaunchDiagnostics.log("[ERR][\(prefix)] \(msg)")
        case UInt32(AriaSEngineLOG_WARN):
            if debugOn { AriaSCoreLoader.logger.warning("[\(prefix, privacy: .public)] \(msg, privacy: .public)") }
            LaunchDiagnostics.log("[WARN][\(prefix)] \(msg)")
        default:
            AriaSCoreLoader.logger.info("[\(prefix, privacy: .public)] \(msg, privacy: .public)")
            let isImportant = msg.contains("ARIAS_ENGINE_")
                || msg.contains("EMU_")
                || msg.contains("KRKR_")
                || msg.contains("UNIFIED_")
                || msg.contains("LEAF_")
                || msg.contains("CMVS_")
                || msg.contains("ARTEMIS_")
                || msg.contains("SIGLUS_")
                || msg.contains("ETHORNELL_")
                || msg.contains("RFVP_")
                || msg.contains("SENA_")
            let isShaderOrPathNoise = prefix.hasPrefix("naga")
                || prefix.hasPrefix("wgpu")
                || msg.contains("Rebuilding Auto Path Table")
                || msg.contains("file(s) activated.")
            if isShaderOrPathNoise && !isImportant {
                return
            }
            var shouldRecord = isImportant
            if !shouldRecord {
                AriaSCoreLoader.logLock.lock()
                if AriaSCoreLoader.logCounter < 2400 {
                    AriaSCoreLoader.logCounter += 1
                    shouldRecord = true
                }
                AriaSCoreLoader.logLock.unlock()
            }
            if shouldRecord {
                LaunchDiagnostics.log("[INFO][\(prefix)] \(msg)")
            }
        }
    }

    private static let diagFlush: @convention(c) (UnsafeMutableRawPointer?) -> Void = { _ in }

    /// Process-lifetime diagnostics sink storage, strictly satisfying AriaS Engine ABI v3
    /// ("sink storage lives until process exit").
    private static let persistentDiagnosticsPtr: UnsafePointer<AriaSEngineDiagnostics> = {
        let ptr = UnsafeMutablePointer<AriaSEngineDiagnostics>.allocate(capacity: 1)
        ptr.initialize(to: AriaSEngineDiagnostics(
            header: AriaSEngineHeader(
                size: UInt32(MemoryLayout<AriaSEngineDiagnostics>.size),
                version: UInt32(AriaSEngineABI_VERSION)
            ),
            context: nil,
            emit: diagEmit,
            flush: diagFlush
        ))
        return UnsafePointer(ptr)
    }()

    static func decodeBytes(_ b: AriaSEngineBytes) -> String {
        guard let ptr = b.data, b.len > 0 else { return "" }
        let buf = UnsafeBufferPointer(start: ptr, count: b.len)
        return String(decoding: buf, as: UTF8.self)
    }

    static func release(frameworkName: String) {
        lock.lock(); defer { lock.unlock() }
        guard let core = loaded[frameworkName] else { return }
        core.refCount = max(0, core.refCount - 1)
        if core.refCount > 0 {
            LaunchDiagnostics.log("[CoreLoader] release resident core: \(frameworkName) refCount=\(core.refCount) (still in use)")
            return
        }
        if ProcessInfo.processInfo.environment["LILAS_NO_EVICT"] == "1" {
            LaunchDiagnostics.log("[CoreLoader] keep resident core (LILAS_NO_EVICT=1)")
            return
        }
        evictLocked(name: frameworkName, core: core)
        loaded.removeValue(forKey: frameworkName)
    }

    /// 调用方必须已持有 lock；先 destroy moduleOwner 再 dlclose。
    private static func evictLocked(name: String, core: LoadedAriaSCore) {
        if let owner = core.moduleOwner, let ownerApi = core.moduleOwnerApi {
            var err = AriaSEngineError()
            let destroyStatus = ownerApi.destroy?(owner, &err) ?? AriaSEngineOK
            LaunchDiagnostics.log("[CoreLoader] destroy moduleOwner: \(name) status=\(destroyStatus) msg=\(formatEngineError(err, status: destroyStatus))")
            core.moduleOwner = nil
            core.moduleOwnerApi = nil
        }
        let rc = dlclose(core.dlHandle)
        LaunchDiagnostics.log("[CoreLoader] evict resident core: \(name) dlclose_rc=\(rc)")
    }

    static func load(frameworkName: String, binaryURL: URL) throws -> LoadedAriaSCore {
        lock.lock()
        defer { lock.unlock() }
        logLock.lock()
        logCounter = 0
        logLock.unlock()

        if let existing = loaded[frameworkName] {
            existing.refCount += 1
            LaunchDiagnostics.log("Reuse resident core: \(frameworkName) refCount=\(existing.refCount)")
            return existing
        }

        let exists = FileManager.default.fileExists(atPath: binaryURL.path)
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: binaryURL.path)[.size] as? NSNumber)?.int64Value ?? -1
        LaunchDiagnostics.log("Step 1/5 dlopen path=\(binaryURL.path) exists=\(exists) bytes=\(fileSize)")

        var openedHandle = dlopen(binaryURL.path, RTLD_NOW | RTLD_LOCAL)
        var firstError: String?
        if openedHandle == nil {
            firstError = dlerror().map { String(cString: $0) } ?? "unknown dlopen failure"
            let rpathCandidate = "@rpath/\(frameworkName).framework/\(frameworkName)"
            LaunchDiagnostics.log("Primary dlopen failed (\(firstError ?? "")), trying \(rpathCandidate)")
            openedHandle = dlopen(rpathCandidate, RTLD_NOW | RTLD_LOCAL)
        }

        guard let handle = openedHandle else {
            let secondError = dlerror().map { String(cString: $0) } ?? firstError ?? "unknown dlopen failure"
            LaunchDiagnostics.log("dlopen FAILED: \(secondError)")
            throw NSError(
                domain: "AriaS.Engine",
                code: -100,
                userInfo: [NSLocalizedDescriptionKey: "无法加载引擎框架 \(frameworkName).framework：\(secondError)"]
            )
        }
        LaunchDiagnostics.log("Step 2/5 dlopen OK -> resolve ABI v3 query entry")
        KrKrIOSCompatibilityShim.applyAfterDlopen(frameworkName: frameworkName)

        guard let sym = dlsym(handle, "arias_engine_query") ?? dlsym(handle, "shinki_emu_query") else {
            let reason = dlerror().map { String(cString: $0) } ?? "missing ABI v3 query entry"
            LaunchDiagnostics.log("dlsym FAILED: \(reason)")
            dlclose(handle)
            throw NSError(
                domain: "AriaS.Engine",
                code: -101,
                userInfo: [NSLocalizedDescriptionKey: "引擎框架缺少 ABI v3 查询入口：\(reason)"]
            )
        }

        typealias QueryFn = @convention(c) (UInt32, UnsafeMutablePointer<UnsafePointer<AriaSEngineCoreApi>?>?) -> AriaSEngineStatus
        let queryFn = unsafeBitCast(sym, to: QueryFn.self)

        var apiPtr: UnsafePointer<AriaSEngineCoreApi>?
        let status = queryFn(UInt32(AriaSEngineABI_VERSION), &apiPtr)
        guard status == AriaSEngineOK, let api = apiPtr else {
            LaunchDiagnostics.log("ABI query FAILED status=\(status)")
            dlclose(handle)
            throw NSError(
                domain: "AriaS.Engine",
                code: Int(status),
                userInfo: [NSLocalizedDescriptionKey: "引擎 ABI v\(AriaSEngineABI_VERSION) 协商失败（状态码 \(status)）"]
            )
        }
        LaunchDiagnostics.log("Step 3/5 query OK -> initialize")

        let core = LoadedAriaSCore(frameworkName: frameworkName, dlHandle: handle, api: api)
        if let initFn = api.pointee.initialize {
            var err = AriaSEngineError()
            let initStatus = initFn(persistentDiagnosticsPtr, &err)
            if initStatus != AriaSEngineOK && initStatus != AriaSEngineINVALID_STATE {
                let errText = formatEngineError(err, status: initStatus)
                LaunchDiagnostics.log("initialize FAILED: \(errText)")
                dlclose(handle)
                throw NSError(
                    domain: "AriaS.Engine",
                    code: Int(initStatus),
                    userInfo: [NSLocalizedDescriptionKey: "引擎初始化失败：\(errText)"]
                )
            }
        }
        LaunchDiagnostics.log("Step 4/5 initialize OK -> describe & extensions")

        // Inspect optional CoreApi.describe schema so we only pass supported configuration fields.
        if let describeFn = api.pointee.describe {
            var desc = AriaSEngineDescriptor()
            desc.header = AriaSEngineHeader(
                size: UInt32(MemoryLayout<AriaSEngineDescriptor>.size),
                version: UInt32(AriaSEngineABI_VERSION)
            )
            var err = AriaSEngineError()
            if describeFn(&desc, &err) == AriaSEngineOK,
               let cfgPtr = desc.configuration,
               desc.configuration_count > 0 {
                let count = min(desc.configuration_count, Int(AriaSEngineMAX_CONFIG_FIELDS))
                var parsed: [DeclaredConfigField] = []
                for i in 0..<count {
                    let f = cfgPtr[i]
                    let fieldId = decodeBytes(f.id)
                    var choiceList: [String] = []
                    if let cPtr = f.choices, f.choice_count > 0 {
                        let cCount = min(f.choice_count, 64)
                        for j in 0..<cCount {
                            choiceList.append(decodeBytes(cPtr[j]))
                        }
                    }
                    parsed.append(DeclaredConfigField(
                        id: fieldId,
                        valueKind: f.default_value.kind,
                        flags: f.flags,
                        choices: choiceList
                    ))
                }
                core.configFields = parsed
            }
        }

        // Discover optional cross-session module owner extension (v1).
        if let extFn = api.pointee.extension {
            var rawOwnerTable: UnsafeRawPointer?
            var ownerStatus: AriaSEngineStatus = AriaSEngineUNSUPPORTED
            for extName in ["arias.engine.module_owner", "shinki.emu.module_owner"] {
                let bytes = Array(extName.utf8)
                ownerStatus = bytes.withUnsafeBufferPointer { buf in
                    extFn(AriaSEngineBytes(data: buf.baseAddress, len: buf.count), UInt32(AriaSEngineMODULE_OWNER_VERSION), &rawOwnerTable)
                }
                if ownerStatus == AriaSEngineOK, rawOwnerTable != nil { break }
            }
            if ownerStatus == AriaSEngineOK, let tablePtr = rawOwnerTable {
                let ownerApi = tablePtr.assumingMemoryBound(to: AriaSEngineModuleOwnerApi.self).pointee
                if let createOwner = ownerApi.create {
                    var ownerHandle: AriaSEngineModuleOwner?
                    var ownerErr = AriaSEngineError()
                    if createOwner(&ownerHandle, &ownerErr) == AriaSEngineOK, let validOwner = ownerHandle {
                        core.moduleOwner = validOwner
                        core.moduleOwnerApi = ownerApi
                    }
                }
            }

            // Discover optional core-defined in-game menu extension (v1).
            var rawMenuTable: UnsafeRawPointer?
            var menuStatus: AriaSEngineStatus = AriaSEngineUNSUPPORTED
            for extName in ["arias.engine.session_menu", "shinki.emu.session_menu"] {
                let bytes = Array(extName.utf8)
                menuStatus = bytes.withUnsafeBufferPointer { buf in
                    extFn(AriaSEngineBytes(data: buf.baseAddress, len: buf.count), UInt32(AriaSEngineSESSION_MENU_VERSION), &rawMenuTable)
                }
                if menuStatus == AriaSEngineOK, rawMenuTable != nil { break }
            }
            if menuStatus == AriaSEngineOK, let tablePtr = rawMenuTable {
                let menuApi = tablePtr.assumingMemoryBound(to: AriaSEngineSessionMenuApi.self).pointee
                if let itemsPtr = menuApi.items, menuApi.count > 0 {
                    let count = min(menuApi.count, Int(AriaSEngineSESSION_MENU_MAX_ITEMS))
                    var items: [EngineSessionMenuItem] = []
                    for i in 0..<count {
                        let rawItem = itemsPtr[i]
                        let label = decodeBytes(rawItem.label)
                        if !label.isEmpty {
                            items.append(EngineSessionMenuItem(
                                control: rawItem.control,
                                icon: rawItem.icon,
                                label: label
                            ))
                        }
                    }
                    core.menuItems = items
                }
            }
        }

        core.refCount = 1
        loaded[frameworkName] = core
        return core
    }
}

func formatEngineError(_ err: AriaSEngineError, status: AriaSEngineStatus) -> String {
    func decodeInline<T>(_ tuple: T, len: UInt32) -> String {
        withUnsafeBytes(of: tuple) { raw in
            let count = min(Int(len), raw.count)
            guard count > 0, let base = raw.baseAddress else { return "" }
            let bytes = UnsafeBufferPointer(start: base.assumingMemoryBound(to: UInt8.self), count: count)
            return String(decoding: bytes, as: UTF8.self)
        }
    }
    let codeStr = decodeInline(err.code, len: err.code_len)
    let msgStr = decodeInline(err.message, len: err.message_len)
    if !msgStr.isEmpty && !codeStr.isEmpty { return "[\(codeStr)] \(msgStr)" }
    if !msgStr.isEmpty { return msgStr }
    if !codeStr.isEmpty { return codeStr }
    return "status=\(status)"
}

// MARK: - Thread-Safe Callback Bridge Box

private final class SessionCallbackBox {
    private let stateLock = NSLock()
    private var cancelled: Bool = false
    private var activeModalSem: DispatchSemaphore?
    private var activeModalChoice: UInt32?
    private var activeModalCancelled: Bool = false
    private var drawableWidth: UInt32 = 1280
    private var drawableHeight: UInt32 = 720

    var onTitleChanged: ((String) -> Void)?
    var onModalRequested: ((EngineModalPrompt) -> Void)?
    var onModalDismissed: (() -> Void)?

    func updateViewport(width: UInt32, height: UInt32) {
        stateLock.lock()
        drawableWidth = max(1, width)
        drawableHeight = max(1, height)
        stateLock.unlock()
    }

    var isCancelled: Bool {
        stateLock.lock()
        defer { stateLock.unlock() }
        return cancelled
    }

    func markCancelled() {
        stateLock.lock()
        cancelled = true
        activeModalCancelled = true
        let sem = activeModalSem
        stateLock.unlock()
        sem?.signal()
    }

    func invalidateModals() {
        stateLock.lock()
        activeModalCancelled = true
        let sem = activeModalSem
        stateLock.unlock()
        sem?.signal()
        onModalDismissed?()
    }

    func resolveModal(buttonId: UInt32) {
        stateLock.lock()
        activeModalChoice = buttonId
        let sem = activeModalSem
        stateLock.unlock()
        sem?.signal()
    }

    func handleWindowRequest(
        _ req: AriaSEngineWindowRequest,
        result: UnsafeMutablePointer<AriaSEngineWindowResult>?
    ) -> AriaSEngineStatus {
        stateLock.lock()
        let curW = drawableWidth
        let curH = drawableHeight
        stateLock.unlock()

        switch Int32(req.kind) {
        case AriaSEngineWINDOW_TITLE:
            let title = AriaSCoreLoader.decodeBytes(req.text)
            if !title.isEmpty {
                onTitleChanged?(title)
            }
            return AriaSEngineOK

        case AriaSEngineWINDOW_FULLSCREEN:
            result?.pointee.fullscreen = UInt32(AriaSEngineFULLSCREEN_BORDERLESS)
            result?.pointee.valid_fields = UInt32(AriaSEngineWINDOW_RESULT_MODE)
            return AriaSEngineOK

        case AriaSEngineWINDOW_QUERY_STATE:
            result?.pointee.width = curW
            result?.pointee.height = curH
            result?.pointee.fullscreen = UInt32(AriaSEngineFULLSCREEN_BORDERLESS)
            result?.pointee.visible = 1
            result?.pointee.minimized = 0
            result?.pointee.valid_fields = UInt32(
                AriaSEngineWINDOW_RESULT_SIZE
                    | AriaSEngineWINDOW_RESULT_MODE
                    | AriaSEngineWINDOW_RESULT_VISIBILITY
                    | AriaSEngineWINDOW_RESULT_MINIMIZED
            )
            return AriaSEngineOK

        case AriaSEngineWINDOW_SIZE:
            result?.pointee.width = curW
            result?.pointee.height = curH
            result?.pointee.valid_fields = UInt32(AriaSEngineWINDOW_RESULT_SIZE)
            return AriaSEngineOK

        case AriaSEngineWINDOW_VISIBILITY:
            result?.pointee.visible = 1
            result?.pointee.valid_fields = UInt32(AriaSEngineWINDOW_RESULT_VISIBILITY)
            return AriaSEngineOK

        case AriaSEngineWINDOW_MINIMIZED:
            result?.pointee.minimized = 0
            result?.pointee.valid_fields = UInt32(AriaSEngineWINDOW_RESULT_MINIMIZED)
            return AriaSEngineOK

        case AriaSEngineWINDOW_POSITION, AriaSEngineWINDOW_POINTER, AriaSEngineWINDOW_ICON:
            result?.pointee.valid_fields = 0
            return AriaSEngineOK

        case AriaSEngineWINDOW_MODAL:
            if isCancelled { return AriaSEngineCANCELLED }
            let caption = AriaSCoreLoader.decodeBytes(req.caption)
            let message = AriaSCoreLoader.decodeBytes(req.text)
            var buttons: [EngineModalButton] = []
            if let btnPtr = req.buttons, req.button_count > 0 {
                let count = min(req.button_count, Int(AriaSEngineMAX_MODAL_BUTTONS))
                for i in 0..<count {
                    let b = btnPtr[i]
                    let label = AriaSCoreLoader.decodeBytes(b.label)
                    buttons.append(EngineModalButton(id: b.id, label: label.isEmpty ? "确定" : label))
                }
            }
            if buttons.isEmpty {
                buttons.append(EngineModalButton(id: 0, label: "确定"))
            }

            let sem = DispatchSemaphore(value: 0)
            stateLock.lock()
            if cancelled {
                stateLock.unlock()
                return AriaSEngineCANCELLED
            }
            activeModalSem = sem
            activeModalChoice = nil
            activeModalCancelled = false
            stateLock.unlock()

            let prompt = EngineModalPrompt(
                id: req.request_id,
                title: caption.isEmpty ? "游戏提示" : caption,
                message: message,
                buttons: buttons
            )
            onModalRequested?(prompt)
            sem.wait()

            stateLock.lock()
            let wasCancelled = cancelled || activeModalCancelled
            let chosen = activeModalChoice
            activeModalSem = nil
            stateLock.unlock()

            onModalDismissed?()
            if wasCancelled || chosen == nil {
                return AriaSEngineCANCELLED
            }
            result?.pointee.selected_button = chosen!
            result?.pointee.valid_fields = UInt32(AriaSEngineWINDOW_RESULT_MODAL)
            return AriaSEngineOK

        default:
            return AriaSEngineUNSUPPORTED
        }
    }
}

private func ariasIsCancelledCallback(_ ctx: UnsafeMutableRawPointer?, _ epoch: UInt64) -> UInt32 {
    guard let ctx else { return 1 }
    let box = Unmanaged<SessionCallbackBox>.fromOpaque(ctx).takeUnretainedValue()
    return box.isCancelled ? 1 : 0
}

private func ariasWindowRequestCallback(
    _ ctx: UnsafeMutableRawPointer?,
    _ req: UnsafePointer<AriaSEngineWindowRequest>?,
    _ result: UnsafeMutablePointer<AriaSEngineWindowResult>?,
    _ err: UnsafeMutablePointer<AriaSEngineError>?
) -> AriaSEngineStatus {
    guard let ctx, let req else { return AriaSEngineINVALID_ARGUMENT }
    let box = Unmanaged<SessionCallbackBox>.fromOpaque(ctx).takeUnretainedValue()
    return box.handleWindowRequest(req.pointee, result: result)
}

private func ariasWindowInvalidateCallback(_ ctx: UnsafeMutableRawPointer?, _ sessionEpoch: UInt64, _ contextEpoch: UInt64) {
    guard let ctx else { return }
    let box = Unmanaged<SessionCallbackBox>.fromOpaque(ctx).takeUnretainedValue()
    box.invalidateModals()
}

// MARK: - Live Playable Native Engine Session Controller

enum EngineSessionPhase: Equatable {
    case idle
    case loading(String)
    case running
    case paused
    case finished
    case failed(String)
}

final class AriaSEngineSession: ObservableObject {
    @Published var phase: EngineSessionPhase = .idle
    @Published var windowTitle: String = ""
    @Published var activeModal: EngineModalPrompt? = nil
    @Published var rasterSize: CGSize = .zero
    @Published var coreMenuItems: [EngineSessionMenuItem] = []

    private let engineQueue = DispatchQueue(label: "com.lilasgal.arias.engine", qos: .userInteractive)
    private let stateLock = NSLock()
    /// Serializes all ordinary `AriaSEngineCoreApi` calls (`frame`, `input`, `control`, `close`)
    /// per ABI v3 contract without ever blocking the main thread during `draw(in:)`.
    private let apiCallLock = NSLock()

    private var api: UnsafePointer<AriaSEngineCoreApi>?
    private var sessionHandle: AriaSEngineSessionHandle?
    private var sessionEpoch: UInt64 = 1
    private var bootEpoch: UInt64? = nil
    private var loadedFrameworkName: String? = nil
    private static let bootGate = NSLock()
    private var lastFrameIdentity = AriaSEngineFrameIdentity(session_epoch: 0, output_epoch: 0, generation: 0)
    private var currentWindowState = AriaSEngineWindowState(
        drawable_width: 1280,
        drawable_height: 720,
        scale_factor: 3.0,
        focused: 1,
        suspended: 0
    )
    private var callbackBox: SessionCallbackBox?
    private var retainedBoxPtr: UnsafeMutableRawPointer?
    private var retainedBoxEpoch: UInt64 = 0
    private var isClosing: Bool = false
    private var closeInFlight: Bool = false
    private var pendingCloseHandlers: [() -> Void] = []
    private var uploadedFrameCount: UInt64 = 0
    private var hasLoggedNonBlackFrame: Bool = false
    private var inputErrorLogCount: Int = 0
    private var lastReportedTerminalState: UInt32 = 0

    private static let epochLock = NSLock()
    private static var nextEpochCounter: UInt64 = 1

    private static func nextEpoch() -> UInt64 {
        epochLock.lock()
        defer { epochLock.unlock() }
        nextEpochCounter += 1
        return nextEpochCounter
    }

    func start(
        gameTitle: String = "",
        engineId: String = "",
        frameworkName: String,
        binaryURL: URL,
        gameRootURL: URL,
        gameID: UUID? = nil,
        drawableSize: CGSize,
        scaleFactor: CGFloat,
        encoding: TextEncodingOption = .gbk,
        customFontPath: String? = nil
    ) {
        let initialWidth = UInt32(max(320, Int(drawableSize.width)))
        let initialHeight = UInt32(max(240, Int(drawableSize.height)))
        let scale = max(1.0, Double(scaleFactor))

        LaunchDiagnostics.beginLaunchSession(
            gameTitle: gameTitle.isEmpty ? gameRootURL.lastPathComponent : gameTitle,
            engineId: engineId,
            frameworkName: frameworkName,
            gamePath: gameRootURL.path
        )

        DispatchQueue.main.async {
            self.phase = .loading(gameTitle)
        }

        let box = SessionCallbackBox()
        box.updateViewport(width: initialWidth, height: initialHeight)
        box.onTitleChanged = { [weak self] newTitle in
            DispatchQueue.main.async {
                self?.windowTitle = newTitle
            }
        }
        box.onModalRequested = { [weak self] prompt in
            DispatchQueue.main.async {
                self?.activeModal = prompt
            }
        }
        box.onModalDismissed = { [weak self] in
            DispatchQueue.main.async {
                self?.activeModal = nil
            }
        }

        stateLock.lock()
        let epoch = AriaSEngineSession.nextEpoch()
        self.sessionEpoch = epoch
        self.bootEpoch = epoch
        self.isClosing = false
        self.closeInFlight = false
        let orphanedCloseHandlers = self.pendingCloseHandlers
        self.pendingCloseHandlers.removeAll()
        let orphanedBoxPtr = self.retainedBoxPtr
        self.uploadedFrameCount = 0
        self.hasLoggedNonBlackFrame = false
        self.inputErrorLogCount = 0
        self.lastReportedTerminalState = 0
        self.callbackBox = box
        let rawCtx = Unmanaged.passRetained(box).toOpaque()
        self.retainedBoxPtr = rawCtx
        self.retainedBoxEpoch = epoch
        let initialWindowSnapshot = AriaSEngineWindowState(
            drawable_width: initialWidth,
            drawable_height: initialHeight,
            scale_factor: scale,
            focused: 1,
            suspended: 0
        )
        self.currentWindowState = initialWindowSnapshot
        stateLock.unlock()

        if let orphanedBoxPtr {
            Unmanaged<SessionCallbackBox>.fromOpaque(orphanedBoxPtr).release()
        }
        if !orphanedCloseHandlers.isEmpty {
            DispatchQueue.main.async {
                for cb in orphanedCloseHandlers { cb() }
            }
        }

        // Run core loading & open() on a dedicated 8 MB stack thread rather than GCD's 512 KB stack.
        let bootThread = Thread { [weak self] in
            guard let self else { return }
            let drainGroup = DispatchGroup()
            drainGroup.enter()
            self.engineQueue.async { drainGroup.leave() }
            if drainGroup.wait(timeout: .now() + 5) == .timedOut {
                LaunchDiagnostics.log("[AriaSEngineSession] start() barrier timed out after 5s: previous stop() may still be closing; proceeding")
            }
            AriaSEngineSession.bootGate.lock()
            defer { AriaSEngineSession.bootGate.unlock() }
            do {
                let loadedCore = try AriaSCoreLoader.load(frameworkName: frameworkName, binaryURL: binaryURL)
                self.stateLock.lock()
                let bootStaleBeforeOpen = (self.sessionEpoch != epoch) || self.isClosing
                if !bootStaleBeforeOpen {
                    self.loadedFrameworkName = frameworkName
                }
                self.stateLock.unlock()
                if bootStaleBeforeOpen {
                    AriaSCoreLoader.release(frameworkName: frameworkName)
                    self.releaseRetainedBoxIfUnopened(forEpoch: epoch)
                    self.stateLock.lock()
                    if self.bootEpoch == epoch { self.bootEpoch = nil }
                    self.stateLock.unlock()
                    return
                }
                let loadedApi = loadedCore.api
                guard let openFn = loadedApi.pointee.open else {
                    throw NSError(domain: "AriaS.Engine", code: -102, userInfo: [NSLocalizedDescriptionKey: "引擎未实现 open 接口"])
                }

                // Match user encoding, resource_language & font ONLY against fields declared by CoreApi.describe().
                let effectiveFontPath: String? = {
                    if let customFontPath, !customFontPath.isEmpty {
                        return customFontPath
                    }
                    let bundledNoto = binaryURL
                        .deletingLastPathComponent()
                        .appendingPathComponent("Noto.otf")
                    return FileManager.default.fileExists(atPath: bundledNoto.path) ? bundledNoto.path : nil
                }()
                var matchedConfigPairs = self.buildMatchedConfigPairs(
                    schema: loadedCore.configFields,
                    encoding: encoding,
                    customFontPath: effectiveFontPath,
                    gameRootURL: gameRootURL
                )
                if frameworkName == "AriaSCMVS", let gameID,
                   loadedCore.configFields.contains(where: { $0.id == "game_uuid" && $0.valueKind == UInt32(AriaSEngineVALUE_STRING) }) {
                    matchedConfigPairs.append(("game_uuid", UInt32(AriaSEngineVALUE_STRING), gameID.uuidString))
                }
                let cfgSummary = matchedConfigPairs.map { pair -> String in
                    let val = pair.0.lowercased().contains("font")
                        ? URL(fileURLWithPath: pair.2).lastPathComponent
                        : pair.2
                    return "\(pair.0)=\(val)"
                }.joined(separator: ", ")
                LaunchDiagnostics.log("Step 5/5 open() start configCount=\(matchedConfigPairs.count) [\(cfgSummary)] drawable=\(initialWidth)x\(initialHeight)@\(scale)")

                let pathUTF8 = Array(gameRootURL.path.utf8)
                var openResult = AriaSEngineOpenResult()
                var err = AriaSEngineError()

                let status: AriaSEngineStatus = self.withConfigEntries(matchedConfigPairs) { cfgPtr, cfgCount in
                    pathUTF8.withUnsafeBufferPointer { pathBuf in
                        var req = AriaSEngineOpenRequest()
                        req.header = AriaSEngineHeader(
                            size: UInt32(MemoryLayout<AriaSEngineOpenRequest>.size),
                            version: UInt32(AriaSEngineABI_VERSION)
                        )
                        req.game_path = AriaSEngineBytes(data: pathBuf.baseAddress, len: pathBuf.count)
                        req.session_epoch = epoch
                        req.configuration = cfgPtr
                        req.configuration_count = cfgCount
                        req.window = AriaSEngineWindowState(
                            drawable_width: initialWidth,
                            drawable_height: initialHeight,
                            scale_factor: scale,
                            focused: 1,
                            suspended: 0
                        )
                        req.host.header = AriaSEngineHeader(
                            size: UInt32(MemoryLayout<AriaSEngineHostServices>.size),
                            version: UInt32(AriaSEngineABI_VERSION)
                        )
                        req.host.cancellation = AriaSEngineCancellationService(
                            context: rawCtx,
                            is_cancelled: ariasIsCancelledCallback
                        )
                        req.host.window = AriaSEngineWindowService(
                            context: rawCtx,
                            request: ariasWindowRequestCallback,
                            invalidate: ariasWindowInvalidateCallback
                        )
                        req.module_owner = loadedCore.moduleOwner
                        req.render_extent = AriaSEngineExtent(width: 0, height: 0)
                        return openFn(&req, &openResult, &err)
                    }
                }

                if status != AriaSEngineOK || openResult.session == nil {
                    let msg = formatEngineError(err, status: status)
                    LaunchDiagnostics.log("open() FAILED status=\(status) msg=\(msg)")
                    self.releaseRetainedBoxIfUnopened(forEpoch: epoch)
                    self.stateLock.lock()
                    let ownedName = self.loadedFrameworkName
                    self.loadedFrameworkName = nil
                    if self.bootEpoch == epoch { self.bootEpoch = nil }
                    self.stateLock.unlock()
                    if let ownedName { AriaSCoreLoader.release(frameworkName: ownedName) }
                    DispatchQueue.main.async {
                        self.stateLock.lock()
                        let stale = (self.sessionEpoch != epoch)
                        self.stateLock.unlock()
                        guard !stale else { return }
                        if box.isCancelled {
                            self.phase = .finished
                        } else {
                            self.phase = .failed("启动失败：\(msg)")
                        }
                    }
                    return
                }

                LaunchDiagnostics.log("open() OK raster=\(openResult.surface.raster.width)x\(openResult.surface.raster.height) stride=\(openResult.surface.stride) fmt=\(openResult.surface.pixel_format)")

                self.stateLock.lock()
                let cancelledDuringOpen = self.isClosing || box.isCancelled || self.sessionEpoch != epoch
                var ownedName: String? = nil
                var latestWinStateAfterOpen: AriaSEngineWindowState? = nil
                if !cancelledDuringOpen {
                    self.api = loadedApi
                    self.sessionHandle = openResult.session
                    self.lastFrameIdentity = AriaSEngineFrameIdentity(
                        session_epoch: epoch,
                        output_epoch: openResult.output_epoch,
                        generation: 0
                    )
                    let curWin = self.currentWindowState
                    if curWin.drawable_width != initialWindowSnapshot.drawable_width
                        || curWin.drawable_height != initialWindowSnapshot.drawable_height
                        || curWin.scale_factor != initialWindowSnapshot.scale_factor
                        || curWin.focused != initialWindowSnapshot.focused
                        || curWin.suspended != initialWindowSnapshot.suspended {
                        latestWinStateAfterOpen = curWin
                    }
                } else {
                    ownedName = self.loadedFrameworkName
                    self.loadedFrameworkName = nil
                }
                if self.bootEpoch == epoch { self.bootEpoch = nil }
                self.stateLock.unlock()

                if cancelledDuringOpen {
                    loadedApi.pointee.cancel?(openResult.session)
                    var closeErr = AriaSEngineError()
                    _ = loadedApi.pointee.close?(openResult.session, &closeErr)
                    if let ownedName { AriaSCoreLoader.release(frameworkName: ownedName) }
                    self.releaseRetainedBoxIfUnopened(forEpoch: epoch)
                    return
                }

                if let syncedWin = latestWinStateAfterOpen {
                    self.sendInputEvent { ev in
                        ev.kind = UInt32(AriaSEngineINPUT_WINDOW)
                        ev.window = syncedWin
                    }
                }

                let initialRaster = CGSize(
                    width: CGFloat(openResult.surface.raster.width),
                    height: CGFloat(openResult.surface.raster.height)
                )
                let menuItems = loadedCore.menuItems
                DispatchQueue.main.async {
                    self.stateLock.lock()
                    let stale = (self.sessionEpoch != epoch)
                    self.stateLock.unlock()
                    guard !stale else { return }
                    self.rasterSize = initialRaster
                    self.coreMenuItems = menuItems
                    self.phase = .running
                }
            } catch {
                LaunchDiagnostics.log("Boot exception: \(error.localizedDescription)")
                self.releaseRetainedBoxIfUnopened(forEpoch: epoch)
                self.stateLock.lock()
                let ownedName = self.loadedFrameworkName
                self.loadedFrameworkName = nil
                if self.bootEpoch == epoch { self.bootEpoch = nil }
                self.stateLock.unlock()
                if let ownedName { AriaSCoreLoader.release(frameworkName: ownedName) }
                DispatchQueue.main.async {
                    self.stateLock.lock()
                    let stale = (self.sessionEpoch != epoch)
                    self.stateLock.unlock()
                    guard !stale else { return }
                    self.phase = .failed(error.localizedDescription)
                }
            }
        }
        bootThread.name = "com.lilasgal.arias.boot"
        bootThread.qualityOfService = .userInteractive
        bootThread.stackSize = 8 * 1024 * 1024
        bootThread.start()
    }

    /// Called on every MTKView frame to pull the latest immutable CPU frame lease
    /// and upload it into the Metal GPU texture, releasing the lease immediately afterward.
    @discardableResult
    func pollAndUploadFrame(into renderer: MetalFrameRenderer) -> FramePollOutcome {
        guard apiCallLock.try() else { return .pending }
        defer { apiCallLock.unlock() }

        stateLock.lock()
        guard !isClosing, let api = self.api, let handle = self.sessionHandle else {
            stateLock.unlock()
            return .pending
        }
        let knownIdentity = self.lastFrameIdentity
        stateLock.unlock()

        // Poll session lifecycle state so runtime failures or in-game exits surface promptly.
        if let stateFn = api.pointee.state {
            var sessionState = AriaSEngineSessionState()
            var stateErr = AriaSEngineError()
            if stateFn(handle, &sessionState, &stateErr) == AriaSEngineOK {
                if sessionState.state == UInt32(AriaSEngineSESSION_FAILED) {
                    var shouldReport = false
                    stateLock.lock()
                    if self.lastReportedTerminalState != UInt32(AriaSEngineSESSION_FAILED) {
                        self.lastReportedTerminalState = UInt32(AriaSEngineSESSION_FAILED)
                        shouldReport = true
                    }
                    stateLock.unlock()
                    if shouldReport {
                        let errMsg = formatEngineError(sessionState.error, status: AriaSEngineCORE_ERROR)
                        LaunchDiagnostics.log("Session state -> FAILED: \(errMsg)")
                        DispatchQueue.main.async {
                            self.phase = .failed("引擎运行异常：\(errMsg)")
                        }
                    }
                    return .pending
                } else if sessionState.state == UInt32(AriaSEngineSESSION_FINISHED) {
                    var shouldReport = false
                    stateLock.lock()
                    if self.lastReportedTerminalState != UInt32(AriaSEngineSESSION_FINISHED) {
                        self.lastReportedTerminalState = UInt32(AriaSEngineSESSION_FINISHED)
                        shouldReport = true
                    }
                    stateLock.unlock()
                    if shouldReport {
                        LaunchDiagnostics.log("Session state -> FINISHED")
                        DispatchQueue.main.async {
                            self.phase = .finished
                        }
                    }
                    return .pending
                }
            }
        }

        guard let frameFn = api.pointee.frame else { return .pending }
        var surface = AriaSEngineFrameSurface()
        var err = AriaSEngineError()
        let status = frameFn(handle, knownIdentity, &surface, &err)

        guard status == AriaSEngineOK else { return .pending }
        if surface.state == UInt32(AriaSEngineFRAME_UNCHANGED) {
            return .unchanged
        }
        guard surface.state == UInt32(AriaSEngineFRAME_READY),
              let pixelPtr = surface.cpu.pixels.data,
              surface.info.raster.width > 0,
              surface.info.raster.height > 0 else {
            if let releaseFn = surface.cpu.release {
                releaseFn(surface.cpu.owner)
            }
            return .pending
        }

        defer {
            if let releaseFn = surface.cpu.release {
                releaseFn(surface.cpu.owner)
            }
        }

        let width = Int(surface.info.raster.width)
        let height = Int(surface.info.raster.height)
        let stride = max(Int(surface.info.stride), width * 4)
        let requiredBytes = stride * height
        guard width > 0, height > 0, width <= 8192, height <= 8192,
              surface.cpu.pixels.len >= requiredBytes else {
            return .pending
        }

        let isBGRA = (surface.info.pixel_format == UInt32(AriaSEnginePIXEL_BGRA8))
        let forceOpaque = (surface.info.alpha == UInt32(AriaSEngineALPHA_IGNORED) || surface.info.alpha == UInt32(AriaSEngineALPHA_OPAQUE))
        let flipY = (surface.info.rows == UInt32(AriaSEngineROWS_BOTTOM_UP))

        renderer.uploadFrame(
            pixels: pixelPtr,
            width: width,
            height: height,
            strideBytes: stride,
            isBGRA: isBGRA,
            forceOpaque: forceOpaque,
            flipY: flipY
        )

        var frameIndex: UInt64 = 0
        var needNonBlackProbe = false
        stateLock.lock()
        self.lastFrameIdentity = surface.identity
        self.uploadedFrameCount += 1
        frameIndex = self.uploadedFrameCount
        needNonBlackProbe = !self.hasLoggedNonBlackFrame
        stateLock.unlock()
        let isScheduledSample = (frameIndex <= 10 || frameIndex == 30 || frameIndex == 60)
        if LaunchDiagnostics.isEnabled && (isScheduledSample || needNonBlackProbe) {
            let stats = Self.sampleFramePixels(
                pixels: pixelPtr,
                width: width,
                height: height,
                strideBytes: stride,
                totalBytes: surface.cpu.pixels.len
            )
            var isFirstNonBlack = false
            if stats.nonBlack > 0 && needNonBlackProbe {
                stateLock.lock()
                if !self.hasLoggedNonBlackFrame {
                    self.hasLoggedNonBlackFrame = true
                    isFirstNonBlack = true
                }
                stateLock.unlock()
            }
            if isFirstNonBlack {
                LaunchDiagnostics.log(
                    "Metal FIRST NON-BLACK frame #\(frameIndex) gen=\(surface.identity.generation): \(width)x\(height) stride=\(stride) bgra=\(isBGRA) flipY=\(flipY) nonBlack=\(stats.nonBlack)/\(stats.total) center=\(stats.centerRGBA)"
                )
            } else if isScheduledSample {
                LaunchDiagnostics.log(
                    "Metal frame #\(frameIndex) gen=\(surface.identity.generation): \(width)x\(height) stride=\(stride) bgra=\(isBGRA) flipY=\(flipY) nonBlack=\(stats.nonBlack)/\(stats.total) center=\(stats.centerRGBA)"
                )
            }
        }
        return .ready
    }

    private static func sampleFramePixels(
        pixels: UnsafePointer<UInt8>,
        width: Int,
        height: Int,
        strideBytes: Int,
        totalBytes: Int
    ) -> (nonBlack: Int, total: Int, centerRGBA: String) {
        let cols = min(32, max(1, width))
        let rows = min(18, max(1, height))
        var nonBlack = 0
        var total = 0
        for r in 0..<rows {
            let y = (r * height) / rows
            let rowOff = y * strideBytes
            for c in 0..<cols {
                let x = (c * width) / cols
                let off = rowOff + x * 4
                if off + 3 < totalBytes {
                    total += 1
                    let b0 = pixels[off]
                    let b1 = pixels[off + 1]
                    let b2 = pixels[off + 2]
                    if b0 != 0 || b1 != 0 || b2 != 0 {
                        nonBlack += 1
                    }
                }
            }
        }
        let cy = height / 2
        let cx = width / 2
        let coff = cy * strideBytes + cx * 4
        let centerRGBA: String
        if coff + 3 < totalBytes {
            centerRGBA = "(\(pixels[coff]),\(pixels[coff + 1]),\(pixels[coff + 2]),\(pixels[coff + 3]))"
        } else {
            centerRGBA = "oob"
        }
        return (nonBlack, total, centerRGBA)
    }

    func sendPointerMove(framePixel: CGPoint) {
        sendInputEvent { ev in
            ev.kind = UInt32(AriaSEngineINPUT_POINTER_MOVE)
            ev.x = Double(framePixel.x)
            ev.y = Double(framePixel.y)
        }
    }

    func sendPointerButton(framePixel: CGPoint, secondary: Bool, pressed: Bool) {
        sendInputEvent { ev in
            ev.kind = UInt32(AriaSEngineINPUT_POINTER_BUTTON)
            ev.pressed = pressed ? 1 : 0
            ev.button = UInt32(secondary ? AriaSEngineBUTTON_SECONDARY : AriaSEngineBUTTON_PRIMARY)
            ev.x = Double(framePixel.x)
            ev.y = Double(framePixel.y)
        }
    }

    func sendPointerCancel(secondary: Bool = false) {
        sendInputEvent { ev in
            ev.kind = UInt32(AriaSEngineINPUT_POINTER_CANCEL)
            ev.button = UInt32(secondary ? AriaSEngineBUTTON_SECONDARY : AriaSEngineBUTTON_PRIMARY)
        }
    }

    func sendWheel(deltaLines: Double, framePixel: CGPoint) {
        sendInputEvent { ev in
            ev.kind = UInt32(AriaSEngineINPUT_WHEEL)
            ev.x = 0
            ev.y = deltaLines
        }
    }

    func sendKey(physicalKey: String, pressed: Bool) {
        sendInputEvent(physicalKey: physicalKey) { ev in
            ev.kind = UInt32(AriaSEngineINPUT_KEY)
            ev.pressed = pressed ? 1 : 0
        }
    }

    func invokeMenuControl(_ control: UInt32) {
        stateLock.lock()
        let api = self.api
        let handle = self.sessionHandle
        let closing = self.isClosing
        stateLock.unlock()

        guard !closing, let api, let handle, let controlFn = api.pointee.control else { return }
        engineQueue.async { [weak self] in
            guard let self else { return }
            self.apiCallLock.lock()
            defer { self.apiCallLock.unlock() }
            self.stateLock.lock()
            let stillOpen = !self.isClosing && self.sessionHandle != nil
            self.stateLock.unlock()
            guard stillOpen else { return }
            var err = AriaSEngineError()
            let ctrlStatus = controlFn(handle, control, &err)
            if ctrlStatus != AriaSEngineOK {
                LaunchDiagnostics.log("control(\(control)) FAILED status=\(ctrlStatus) msg=\(formatEngineError(err, status: ctrlStatus))")
            }
        }
    }

    func updateDrawableSize(_ size: CGSize, scaleFactor: CGFloat) {
        let w = UInt32(max(1, Int(size.width)))
        let h = UInt32(max(1, Int(size.height)))
        let s = max(1.0, Double(scaleFactor))

        stateLock.lock()
        currentWindowState.drawable_width = w
        currentWindowState.drawable_height = h
        currentWindowState.scale_factor = s
        let winState = currentWindowState
        let box = self.callbackBox
        stateLock.unlock()
        box?.updateViewport(width: w, height: h)

        sendInputEvent { ev in
            ev.kind = UInt32(AriaSEngineINPUT_WINDOW)
            ev.window = winState
        }
    }

    func setPaused(_ paused: Bool) {
        stateLock.lock()
        currentWindowState.focused = paused ? 0 : 1
        currentWindowState.suspended = paused ? 1 : 0
        let api = self.api
        let handle = self.sessionHandle
        let closing = self.isClosing
        stateLock.unlock()

        guard !closing, let api, let handle, let controlFn = api.pointee.control else { return }
        engineQueue.async { [weak self] in
            guard let self else { return }
            self.apiCallLock.lock()
            defer { self.apiCallLock.unlock() }
            self.stateLock.lock()
            let stillOpen = !self.isClosing && self.sessionHandle != nil
            self.stateLock.unlock()
            guard stillOpen else { return }
            var err = AriaSEngineError()
            let cmd = UInt32(paused ? AriaSEngineCONTROL_PAUSE : AriaSEngineCONTROL_RESUME)
            let ctrlStatus = controlFn(handle, cmd, &err)
            if ctrlStatus != AriaSEngineOK {
                LaunchDiagnostics.log("control(pause=\(paused)) FAILED status=\(ctrlStatus) msg=\(formatEngineError(err, status: ctrlStatus))")
            }
        }
        DispatchQueue.main.async {
            if case .running = self.phase, paused {
                self.phase = .paused
            } else if case .paused = self.phase, !paused {
                self.phase = .running
            }
        }
    }

    func answerModal(buttonId: UInt32) {
        stateLock.lock()
        let box = self.callbackBox
        stateLock.unlock()
        box?.resolveModal(buttonId: buttonId)
    }

    func stop(onClosed: (() -> Void)? = nil) {
        stateLock.lock()
        if isClosing {
            if closeInFlight {
                if let onClosed { pendingCloseHandlers.append(onClosed) }
                stateLock.unlock()
                return
            }
            stateLock.unlock()
            if let onClosed {
                DispatchQueue.main.async { onClosed() }
            }
            return
        }
        isClosing = true
        closeInFlight = true
        if let onClosed {
            pendingCloseHandlers.append(onClosed)
        }
        let api = self.api
        let handle = self.sessionHandle
        let box = self.callbackBox
        let rawPtr = self.retainedBoxPtr
        let stopEpoch = self.sessionEpoch
        self.sessionHandle = nil
        self.api = nil
        self.retainedBoxPtr = nil
        self.retainedBoxEpoch = 0
        stateLock.unlock()

        box?.markCancelled()

        let callLock = self.apiCallLock
        LaunchDiagnostics.log("stop() requested hasSession=\(handle != nil)")
        engineQueue.async { [weak self] in
            if let api, let handle {
                api.pointee.cancel?(handle)
                callLock.lock()
                var err = AriaSEngineError()
                let closeStatus = api.pointee.close?(handle, &err) ?? AriaSEngineOK
                callLock.unlock()
                if closeStatus == AriaSEngineOK {
                    LaunchDiagnostics.log("close() OK")
                } else {
                    let closeMsg = formatEngineError(err, status: closeStatus)
                    LaunchDiagnostics.log("close() FAILED status=\(closeStatus) msg=\(closeMsg)")
                }
            }
            var frameworkToRelease: String? = nil
            var callbacksToRun: [() -> Void] = []
            if let self {
                self.stateLock.lock()
                if self.bootEpoch != stopEpoch, let owned = self.loadedFrameworkName {
                    self.loadedFrameworkName = nil
                    frameworkToRelease = owned
                }
                if self.sessionEpoch == stopEpoch {
                    self.closeInFlight = false
                    callbacksToRun = self.pendingCloseHandlers
                    self.pendingCloseHandlers.removeAll()
                }
                self.stateLock.unlock()
            } else if let onClosed {
                callbacksToRun = [onClosed]
            }
            if let frameworkToRelease {
                AriaSCoreLoader.release(frameworkName: frameworkToRelease)
            }
            if let rawPtr {
                Unmanaged<SessionCallbackBox>.fromOpaque(rawPtr).release()
            }
            DispatchQueue.main.async {
                for cb in callbacksToRun { cb() }
                guard let self else { return }
                self.stateLock.lock()
                let stale = (self.sessionEpoch != stopEpoch)
                self.stateLock.unlock()
                guard !stale else { return }
                self.activeModal = nil
                self.coreMenuItems = []
                self.phase = .finished
            }
        }
    }

    // MARK: - Schema-Validated Config Builder

    private func buildMatchedConfigPairs(
        schema: [DeclaredConfigField],
        encoding: TextEncodingOption,
        customFontPath: String?,
        gameRootURL: URL
    ) -> [(id: String, kind: UInt32, value: String)] {
        guard !schema.isEmpty else { return [] }
        var pairs: [(String, UInt32, String)] = []

        let encodingCandidates: [String] = {
            switch encoding {
            case .gbk: return ["gbk", "cp936", "zh_cn", "zh-cn", "zh"]
            case .sjis: return ["sjis", "shift-jis", "shift_jis", "cp932", "ja", "jp"]
            case .big5: return ["big5", "cp950", "zh_tw", "zh-tw"]
            case .utf8: return ["utf8", "utf-8"]
            case .auto: return ["auto"]
            }
        }()

        for field in schema {
            let lowerId = field.id.lowercased()
            if lowerId == "resource_language", field.valueKind == UInt32(AriaSEngineVALUE_ENUM) {
                let wantsChs = (encoding == .gbk || encoding == .big5 || encoding == .auto)
                    && Self.hasSiglusChinesePack(in: gameRootURL)
                let desired = wantsChs ? "chs" : "original"
                if let matched = field.choices.first(where: { $0.caseInsensitiveCompare(desired) == .orderedSame }) {
                    pairs.append((field.id, UInt32(AriaSEngineVALUE_ENUM), matched))
                }
            } else if (lowerId.contains("nls") || lowerId.contains("encoding") || lowerId.contains("charset") || lowerId.contains("codepage")),
               field.valueKind == UInt32(AriaSEngineVALUE_ENUM) {
                if let matchedChoice = field.choices.first(where: { choice in
                    encodingCandidates.contains(choice.lowercased())
                }) {
                    pairs.append((field.id, UInt32(AriaSEngineVALUE_ENUM), matchedChoice))
                }
            } else if let fontPath = customFontPath,
                      !fontPath.isEmpty,
                      lowerId.contains("font"),
                      field.valueKind == UInt32(AriaSEngineVALUE_STRING),
                      (field.flags & UInt32(AriaSEngineCONFIG_FLAG_FILE_PATH)) != 0 {
                pairs.append((field.id, UInt32(AriaSEngineVALUE_STRING), fontPath))
            }
        }
        return pairs
    }

    private static func hasSiglusChinesePack(in gameRootURL: URL) -> Bool {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(atPath: gameRootURL.path) else {
            return false
        }
        let chsNames: Set<String> = [
            "scene.chs", "scene.gbk", "scene_chs.pck", "scenechs.pck", "scenezh.pck", "scenecn.pck",
            "gameexe.chs", "gameexe.gbk", "gameexe_chs.dat", "gameexechs.dat", "gameexezh.dat", "gameexecn.dat",
        ]
        var steamConfigName: String?
        for entry in entries {
            let lower = entry.lowercased()
            if chsNames.contains(lower) {
                return true
            }
            if lower == "steamconfig.ini" {
                steamConfigName = entry
            }
        }
        if let steamConfigName {
            let iniURL = gameRootURL.appendingPathComponent(steamConfigName)
            if let raw = try? Data(contentsOf: iniURL),
               let text = String(data: raw.prefix(4096), encoding: .utf8)?.lowercased(),
               text.contains("schinese") || text.contains("tchinese") {
                return true
            }
        }
        return false
    }

    private func withConfigEntries<R>(
        _ pairs: [(id: String, kind: UInt32, value: String)],
        body: (UnsafePointer<AriaSEngineConfigEntry>?, Int) -> R
    ) -> R {
        if pairs.isEmpty {
            return body(nil, 0)
        }
        var buffers: [UnsafeMutableBufferPointer<UInt8>] = []
        defer {
            for buf in buffers {
                buf.deallocate()
            }
        }
        func allocBytes(_ s: String) -> AriaSEngineBytes {
            let arr = Array(s.utf8)
            if arr.isEmpty { return AriaSEngineBytes(data: nil, len: 0) }
            let buf = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: arr.count)
            _ = buf.initialize(from: arr)
            buffers.append(buf)
            return AriaSEngineBytes(data: UnsafePointer(buf.baseAddress), len: arr.count)
        }

        let entries: [AriaSEngineConfigEntry] = pairs.map { pair in
            var entry = AriaSEngineConfigEntry()
            entry.id = allocBytes(pair.id)
            entry.value.kind = pair.kind
            entry.value.text = allocBytes(pair.value)
            return entry
        }
        return entries.withUnsafeBufferPointer { buf in
            body(buf.baseAddress, buf.count)
        }
    }

    private func releaseRetainedBoxIfUnopened(forEpoch epoch: UInt64) {
        stateLock.lock()
        guard self.retainedBoxEpoch == epoch else {
            stateLock.unlock()
            return
        }
        let rawPtr = self.retainedBoxPtr
        self.retainedBoxPtr = nil
        self.retainedBoxEpoch = 0
        self.callbackBox = nil
        stateLock.unlock()
        if let rawPtr {
            Unmanaged<SessionCallbackBox>.fromOpaque(rawPtr).release()
        }
    }

    private func sendInputEvent(
        physicalKey: String? = nil,
        _ configure: @escaping (inout AriaSEngineInputEvent) -> Void
    ) {
        engineQueue.async { [weak self] in
            guard let self else { return }
            self.apiCallLock.lock()
            defer { self.apiCallLock.unlock() }
            self.stateLock.lock()
            guard !self.isClosing, let api = self.api, let handle = self.sessionHandle else {
                self.stateLock.unlock()
                return
            }
            let displayed = self.lastFrameIdentity
            let winState = self.currentWindowState
            self.stateLock.unlock()

            guard let inputFn = api.pointee.input else { return }
            var ev = AriaSEngineInputEvent()
            ev.displayed = displayed
            ev.window = winState
            configure(&ev)
            var err = AriaSEngineError()
            let status: AriaSEngineStatus
            if let physicalKey {
                let keyBytes = Array(physicalKey.utf8)
                status = keyBytes.withUnsafeBufferPointer { buf in
                    if let base = buf.baseAddress, !buf.isEmpty {
                        ev.physical_key = AriaSEngineBytes(data: base, len: buf.count)
                    }
                    return inputFn(handle, &ev, 1, &err)
                }
            } else {
                status = inputFn(handle, &ev, 1, &err)
            }
            if status != AriaSEngineOK {
                var shouldLog = false
                self.stateLock.lock()
                if self.inputErrorLogCount < 8 {
                    self.inputErrorLogCount += 1
                    shouldLog = true
                }
                self.stateLock.unlock()
                if shouldLog {
                    LaunchDiagnostics.log("input() FAILED kind=\(ev.kind) status=\(status) msg=\(formatEngineError(err, status: status))")
                }
            }
        }
    }

    deinit {
        stateLock.lock()
        isClosing = true
        let box = callbackBox
        stateLock.unlock()
        box?.markCancelled()
    }
}


extension AriaSEngineSession {
    #if targetEnvironment(simulator)
    static func runBundledEngineSelfTest() {
        for descriptor in EngineRegistry.allDescriptors {
            guard let url = descriptor.binaryURL else {
                LaunchDiagnostics.log("[SelfTest] \(descriptor.engineId) framework-missing")
                continue
            }
            if let handle = dlopen(url.path, RTLD_NOW | RTLD_LOCAL) {
                let hasABI = (dlsym(handle, "arias_engine_query") ?? dlsym(handle, "shinki_emu_query")).map { symbol in
                    let query = unsafeBitCast(symbol, to: AriaSEngineQuery.self)
                    var table: UnsafePointer<AriaSEngineCoreApi>?
                    let version = UInt32(AriaSEngineABI_VERSION)
                    guard query(version, &table) == AriaSEngineOK, let api = table,
                          api.pointee.header.version == version,
                          api.pointee.header.size >= MemoryLayout<AriaSEngineCoreApi>.size else { return false }
                    return api.pointee.open != nil && api.pointee.frame != nil && api.pointee.close != nil
                } ?? false
                LaunchDiagnostics.log("[SelfTest] \(descriptor.engineId) dlopen=ok abi=\(hasABI) path=\(url.lastPathComponent)")
                dlclose(handle)
            } else {
                let reason = dlerror().map { String(cString: $0) } ?? "unknown"
                LaunchDiagnostics.log("[SelfTest] \(descriptor.engineId) dlopen=FAILED \(reason)")
            }
        }
        LaunchDiagnostics.flushLog()
    }
    #endif
}

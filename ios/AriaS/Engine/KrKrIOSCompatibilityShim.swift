import Foundation
import ObjectiveC.runtime
import UIKit

/// iOS runtime compatibility shim for embedded `AriaSKrKr.framework`.
///
/// The KiriKiri2 runtime drives its director loop from a background worker thread,
/// while legacy Cocos2d-x helpers access `UIApplication.shared.applicationState`,
/// `setIdleTimerDisabled:`, and `CADisplayLink` off the main thread. Under modern
/// iOS SDKs, off-main-thread UIKit access triggers a `SIGTRAP`.
///
/// Neutralizing `CCDirectorCaller` and trampolining UIApplication state and idle-timer
/// calls to the main thread resolves this cleanly.
enum KrKrIOSCompatibilityShim {
    private static let lock = NSLock()
    private static var uiKitShimInstalled = false
    private static var cocosShimInstalled = false

    private static let stateLock = NSLock()
    private static var cachedAppStateRaw: Int = UIApplication.State.active.rawValue

    static func applyAfterDlopen(frameworkName: String) {
        guard frameworkName == "AriaSKrKr" else { return }
        lock.lock()
        defer { lock.unlock() }

        if !uiKitShimInstalled {
            uiKitShimInstalled = true
            installUIApplicationThreadSafety()
        }
        if !cocosShimInstalled {
            if neutralizeCocosDirectorCaller() {
                cocosShimInstalled = true
            }
        }
    }

    private static func installUIApplicationThreadSafety() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            setCachedAppState(.active)
        }
        nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { _ in
            setCachedAppState(.inactive)
        }
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            setCachedAppState(.background)
        }
        if Thread.isMainThread {
            setCachedAppState(UIApplication.shared.applicationState)
        } else {
            DispatchQueue.main.async {
                setCachedAppState(UIApplication.shared.applicationState)
            }
        }

        let idleSel = #selector(setter: UIApplication.isIdleTimerDisabled)
        if let idleMethod = class_getInstanceMethod(UIApplication.self, idleSel) {
            let origIMP = method_getImplementation(idleMethod)
            typealias OrigIdleFn = @convention(c) (AnyObject, Selector, Bool) -> Void
            let origFn = unsafeBitCast(origIMP, to: OrigIdleFn.self)

            let replacement: @convention(block) (AnyObject, Bool) -> Void = { app, disabled in
                if Thread.isMainThread {
                    origFn(app, idleSel, disabled)
                } else {
                    DispatchQueue.main.async {
                        origFn(app, idleSel, disabled)
                    }
                }
            }
            method_setImplementation(idleMethod, imp_implementationWithBlock(replacement as Any))
        }

        let stateSel = #selector(getter: UIApplication.applicationState)
        if let stateMethod = class_getInstanceMethod(UIApplication.self, stateSel) {
            let origIMP = method_getImplementation(stateMethod)
            typealias OrigStateFn = @convention(c) (AnyObject, Selector) -> Int
            let origFn = unsafeBitCast(origIMP, to: OrigStateFn.self)

            let replacement: @convention(block) (AnyObject) -> Int = { app in
                if Thread.isMainThread {
                    let live = origFn(app, stateSel)
                    stateLock.lock()
                    cachedAppStateRaw = live
                    stateLock.unlock()
                    return live
                }
                stateLock.lock()
                let snapshot = cachedAppStateRaw
                stateLock.unlock()
                return snapshot
            }
            method_setImplementation(stateMethod, imp_implementationWithBlock(replacement as Any))
        }

        LaunchDiagnostics.log("[Shim] UIApplication main-thread guards installed (idleTimer + applicationState)")
    }

    private static func setCachedAppState(_ state: UIApplication.State) {
        stateLock.lock()
        cachedAppStateRaw = state.rawValue
        stateLock.unlock()
    }

    @discardableResult
    private static func neutralizeCocosDirectorCaller() -> Bool {
        guard let callerClass: AnyClass = NSClassFromString("CCDirectorCaller") else {
            LaunchDiagnostics.log("[Shim] CCDirectorCaller class not found in image")
            return false
        }

        let initSel = NSSelectorFromString("init")
        if let initMethod = class_getInstanceMethod(callerClass, initSel),
           let nsInitIMP = class_getMethodImplementation(NSObject.self, initSel) {
            method_setImplementation(initMethod, nsInitIMP)
        }

        let voidNoArgBlock: @convention(block) (AnyObject) -> Void = { _ in }
        let voidNoArgIMP = imp_implementationWithBlock(voidNoArgBlock as Any)
        for name in ["startMainLoop", "stopMainLoop", "appDidBecomeActive", "appDidBecomeInactive"] {
            let sel = NSSelectorFromString(name)
            if let method = class_getInstanceMethod(callerClass, sel) {
                method_setImplementation(method, voidNoArgIMP)
            }
        }

        let intervalBlock: @convention(block) (AnyObject, Double) -> Void = { _, _ in }
        if let method = class_getInstanceMethod(callerClass, NSSelectorFromString("setAnimationInterval:")) {
            method_setImplementation(method, imp_implementationWithBlock(intervalBlock as Any))
        }

        let doCallerBlock: @convention(block) (AnyObject, AnyObject?) -> Void = { _, _ in }
        if let method = class_getInstanceMethod(callerClass, NSSelectorFromString("doCaller:")) {
            method_setImplementation(method, imp_implementationWithBlock(doCallerBlock as Any))
        }

        LaunchDiagnostics.log("[Shim] CCDirectorCaller neutralized")
        return true
    }
}

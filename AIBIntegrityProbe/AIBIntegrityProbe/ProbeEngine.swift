import CFNetwork
import CryptoKit
import Darwin
import DeviceCheck
import Foundation
import MachO
import PingOneSDK
import UIKit

struct CheckResult: Identifiable, Codable {
    let id: String
    let group: String
    let name: String
    /// true = this check looks like a jailbreak/security trip, false = clean, nil = informational
    let tripped: Bool?
    let detail: String
}

@MainActor
enum ProbeEngine {
    static func run() async -> [CheckResult] {
        var results: [CheckResult] = []
        results.append(contentsOf: deviceFacts())
        results.append(contentsOf: expoJailbreakChecks())
        results.append(contentsOf: environmentChecks())
        results.append(contentsOf: await appAttestChecks())
        results.append(contentsOf: await pingOneChecks())
        results.append(contentsOf: unreplicableNotes())
        persist(results)
        return results
    }

    static func reportText(_ results: [CheckResult]) -> String {
        var lines = ["AIB Integrity Probe", "generated: \(ISO8601DateFormatter().string(from: Date()))", ""]
        var current = ""
        for item in results {
            if item.group != current {
                current = item.group
                lines.append("## \(current)")
            }
            let flag: String
            switch item.tripped {
            case .some(true): flag = "TRIP"
            case .some(false): flag = "ok"
            case .none: flag = "info"
            }
            lines.append("[\(flag)] \(item.name): \(item.detail)")
        }
        return lines.joined(separator: "\n")
    }

    private static func persist(_ results: [CheckResult]) {
        let text = reportText(results)
        NSLog("AIBIntegrityProbe report:\n%@", text)
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        try? text.write(to: docs.appendingPathComponent("probe-report.txt"), atomically: true, encoding: .utf8)
        if let data = try? JSONEncoder().encode(results) {
            try? data.write(to: docs.appendingPathComponent("probe-report.json"))
        }
    }

    private static func deviceFacts() -> [CheckResult] {
        let device = UIDevice.current
        return [
            CheckResult(id: "device.model", group: "Device", name: "Model", tripped: nil, detail: device.model),
            CheckResult(id: "device.system", group: "Device", name: "iOS", tripped: nil, detail: "\(device.systemName) \(device.systemVersion)"),
            CheckResult(id: "device.name", group: "Device", name: "Name", tripped: nil, detail: device.name),
            CheckResult(id: "device.bundle", group: "Device", name: "Probe bundle", tripped: nil, detail: Bundle.main.bundleIdentifier ?? "unknown"),
            CheckResult(id: "device.simulator", group: "Device", name: "Simulator", tripped: isSimulator, detail: isSimulator ? "running on simulator" : "physical device")
        ]
    }

    private static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    /// Public Expo Device SDK 54 jailbreak checks, reported one by one.
    /// Source: expo/expo packages/expo-device/ios/UIDevice.swift
    private static func expoJailbreakChecks() -> [CheckResult] {
        var results: [CheckResult] = []
        let group = "Expo isRootedExperimentalAsync"

        if isSimulator {
            results.append(CheckResult(id: "expo.simulator", group: group, name: "Simulator short-circuit", tripped: false, detail: "Expo returns not rooted on simulator"))
            return results
        }

        let cydiaURL = URL(string: "cydia://")!
        let canOpenCydia = UIApplication.shared.canOpenURL(cydiaURL)
        results.append(CheckResult(
            id: "expo.cydia",
            group: group,
            name: "canOpenURL cydia://",
            tripped: canOpenCydia,
            detail: canOpenCydia
                ? "true in this probe because cydia is listed in LSApplicationQueriesSchemes"
                : "false. AIB Info.plist has no LSApplicationQueriesSchemes, so AIB would also get false here"
        ))

        let appPaths = [
            "/Applications/Cydia.app",
            "/Applications/blackra1n.app",
            "/Applications/FakeCarrier.app",
            "/Applications/Icy.app",
            "/Applications/IntelliScreen.app",
            "/Applications/MxTube.app",
            "/Applications/RockApp.app",
            "/Applications/SBSettings.app",
            "/Applications/WinterBoard.app"
        ]
        results.append(contentsOf: pathChecks(group: group, prefix: "expo.app", paths: appPaths))

        let systemPaths = [
            "/Library/MobileSubstrate/DynamicLibraries/LiveClock.plist",
            "/Library/MobileSubstrate/DynamicLibraries/Veency.plist",
            "/private/var/lib/apt",
            "/private/var/lib/apt/",
            "/private/var/lib/cydia",
            "/private/var/mobile/Library/SBSettings/Themes",
            "/private/var/stash",
            "/private/var/tmp/cydia.log",
            "/System/Library/LaunchDaemons/com.ikey.bbot.plist",
            "/System/Library/LaunchDaemons/com.saurik.Cydia.Startup.plist",
            "/usr/bin/sshd",
            "/usr/libexec/sftp-server",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/bin/bash",
            "/Library/MobileSubstrate/MobileSubstrate.dylib"
        ]
        results.append(contentsOf: pathChecks(group: group, prefix: "expo.sys", paths: systemPaths))

        let cwd = FileManager.default.currentDirectoryPath
        let expoWriteName = "Developer Insider"
        var expoWriteSucceeded = false
        var expoWriteError = ""
        do {
            try "Developer Insider".write(toFile: expoWriteName, atomically: true, encoding: .utf8)
            expoWriteSucceeded = true
            try? FileManager.default.removeItem(atPath: expoWriteName)
            let absolute = (cwd as NSString).appendingPathComponent(expoWriteName)
            try? FileManager.default.removeItem(atPath: absolute)
        } catch {
            expoWriteError = error.localizedDescription
        }
        results.append(CheckResult(
            id: "expo.write",
            group: group,
            name: "canEditSystemFiles write",
            tripped: expoWriteSucceeded,
            detail: expoWriteSucceeded
                ? "write of '\(expoWriteName)' succeeded; cwd=\(cwd)"
                : "write failed as expected on a stock device; cwd=\(cwd); error=\(expoWriteError)"
        ))

        let anyApp = appPaths.contains { FileManager.default.fileExists(atPath: $0) }
        let anySys = systemPaths.contains { FileManager.default.fileExists(atPath: $0) }
        let expoRooted = canOpenCydia || anyApp || anySys || expoWriteSucceeded
        results.append(CheckResult(
            id: "expo.combined",
            group: group,
            name: "Expo combined isJailbroken",
            tripped: expoRooted,
            detail: expoRooted ? "at least one Expo check tripped" : "all Expo checks clean"
        ))
        return results
    }

    private static func pathChecks(group: String, prefix: String, paths: [String]) -> [CheckResult] {
        paths.map { path in
            let exists = FileManager.default.fileExists(atPath: path)
            return CheckResult(
                id: "\(prefix).\(path)",
                group: group,
                name: path,
                tripped: exists,
                detail: exists ? "exists" : "absent"
            )
        }
    }

    private static func environmentChecks() -> [CheckResult] {
        var results: [CheckResult] = []
        let group = "Environment"

        let debugger = isDebuggerAttached()
        results.append(CheckResult(id: "env.debugger", group: group, name: "Debugger attached", tripped: debugger, detail: debugger ? "P_TRACED" : "not traced"))

        let developerMode = developerModeStatus()
        results.append(CheckResult(
            id: "env.devmode",
            group: group,
            name: "Developer Mode sysctl",
            tripped: developerMode.tripped,
            detail: developerMode.detail
        ))

        let proxy = proxyStatus()
        results.append(CheckResult(id: "env.proxy", group: group, name: "HTTP/HTTPS/SOCKS proxy", tripped: proxy.tripped, detail: proxy.detail))

        let vpn = vpnInterfaces()
        results.append(CheckResult(id: "env.vpn", group: group, name: "utun/ipsec interfaces", tripped: nil, detail: vpn.detail + ". Stock iOS commonly has these even with no active VPN"))

        let inserted = ProcessInfo.processInfo.environment["DYLD_INSERT_LIBRARIES"]
        results.append(CheckResult(
            id: "env.dyld",
            group: group,
            name: "DYLD_INSERT_LIBRARIES",
            tripped: inserted != nil,
            detail: inserted ?? "unset"
        ))

        results.append(CheckResult(
            id: "env.images",
            group: group,
            name: "Loaded image count",
            tripped: nil,
            detail: "\(_dyld_image_count()) dyld images"
        ))
        return results
    }

    private static func isDebuggerAttached() -> Bool {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        let result = sysctl(&mib, u_int(mib.count), &info, &size, nil, 0)
        guard result == 0 else { return false }
        return (info.kp_proc.p_flag & P_TRACED) != 0
    }

    private static func developerModeStatus() -> (tripped: Bool?, detail: String) {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        let rc = sysctlbyname("security.mac.amfi.developer_mode_status", &value, &size, nil, 0)
        if rc == 0 {
            return (value != 0, value != 0 ? "enabled (\(value))" : "disabled (\(value))")
        }
        return (nil, "sysctl unavailable, errno \(errno)")
    }

    private static func proxyStatus() -> (tripped: Bool, detail: String) {
        guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] else {
            return (false, "no proxy settings")
        }
        let http = settings[kCFNetworkProxiesHTTPEnable as String] as? Int ?? 0
        let https = settings["HTTPSEnable"] as? Int ?? 0
        let socks = settings["SOCKSEnable"] as? Int ?? 0
        let pac = settings[kCFNetworkProxiesProxyAutoConfigEnable as String] as? Int ?? 0
        let tripped = http == 1 || https == 1 || socks == 1 || pac == 1
        let host = settings[kCFNetworkProxiesHTTPProxy as String] as? String ?? "-"
        return (tripped, "HTTP=\(http) HTTPS=\(https) SOCKS=\(socks) PAC=\(pac) host=\(host)")
    }

    private static func vpnInterfaces() -> (tripped: Bool?, detail: String) {
        var names: [String] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else {
            return (nil, "getifaddrs failed")
        }
        defer { freeifaddrs(first) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let current = ptr {
            let name = String(cString: current.pointee.ifa_name)
            if name.hasPrefix("utun") || name.hasPrefix("ipsec") || name.hasPrefix("ppp") || name.hasPrefix("tap") {
                if !names.contains(name) { names.append(name) }
            }
            ptr = current.pointee.ifa_next
        }
        if names.isEmpty {
            return (nil, "no utun/ipsec/ppp/tap interfaces")
        }
        return (nil, names.joined(separator: ", "))
    }

    private static func appAttestChecks() async -> [CheckResult] {
        let group = "Apple App Attest"
        let service = DCAppAttestService.shared
        var results: [CheckResult] = [
            CheckResult(
                id: "attest.supported",
                group: group,
                name: "isSupported",
                tripped: !service.isSupported,
                detail: service.isSupported ? "supported" : "not supported on this device"
            )
        ]
        guard service.isSupported else { return results }

        do {
            let keyId = try await service.generateKey()
            results.append(CheckResult(id: "attest.key", group: group, name: "generateKey", tripped: false, detail: "key generated (\(keyId.prefix(12))…)"))
            let challenge = Data("aib-integrity-probe".utf8)
            let hash = Data(SHA256.hash(data: challenge))
            do {
                let attestation = try await service.attestKey(keyId, clientDataHash: hash)
                results.append(CheckResult(
                    id: "attest.attest",
                    group: group,
                    name: "attestKey",
                    tripped: false,
                    detail: "attestation \(attestation.count) bytes. Development-signed probe uses Apple's development App Attest environment; AIB uses production"
                ))
            } catch {
                results.append(CheckResult(
                    id: "attest.attest",
                    group: group,
                    name: "attestKey",
                    tripped: true,
                    detail: error.localizedDescription
                ))
            }
        } catch {
            results.append(CheckResult(id: "attest.key", group: group, name: "generateKey", tripped: true, detail: error.localizedDescription))
        }
        return results
    }

    private static func pingOneChecks() async -> [CheckResult] {
        let group = "PingOne SDK 2.4.2"
        var results: [CheckResult] = [
            CheckResult(id: "p1.version", group: group, name: "SDK", tripped: nil, detail: "Official PingOneSDK 2.4.2, same version as AIB")
        ]

        do {
            try await PingOne.configure(geo: .Europe)
            results.append(CheckResult(id: "p1.configure", group: group, name: "configure(Europe)", tripped: false, detail: "configured"))
        } catch {
            results.append(CheckResult(id: "p1.configure", group: group, name: "configure(Europe)", tripped: true, detail: describe(error)))
        }

        let info = await PingOne.getInfo()
        if let errors = info.errors, !errors.isEmpty {
            results.append(CheckResult(
                id: "p1.getInfo.errors",
                group: group,
                name: "getInfo errors",
                tripped: errors.contains { $0.code == 10012 || $0.code == 10024 || $0.code == 10017 },
                detail: errors.map(describe).joined(separator: " | ")
            ))
        } else {
            results.append(CheckResult(id: "p1.getInfo.errors", group: group, name: "getInfo errors", tripped: false, detail: "none"))
        }

        if let deviceInfo = info.deviceInfo {
            let rendered = stringify(deviceInfo)
            let integrityHit = rendered.localizedCaseInsensitiveContains("FAIL")
                || rendered.localizedCaseInsensitiveContains("integrity")
                || rendered.localizedCaseInsensitiveContains("rooted")
                || rendered.localizedCaseInsensitiveContains("jail")
            results.append(CheckResult(
                id: "p1.getInfo",
                group: group,
                name: "getInfo payload",
                tripped: integrityHit ? true : nil,
                detail: rendered.isEmpty ? "empty dictionary" : rendered
            ))
        } else {
            results.append(CheckResult(
                id: "p1.getInfo",
                group: group,
                name: "getInfo payload",
                tripped: nil,
                detail: "no deviceInfo. Pairing with AIB's PingOne tenant is required before deviceRequirementsEvaluation is returned"
            ))
        }

        results.append(pingOneRootedFromLog())

        do {
            let payload = try await PingOne.generateMobilePayload()
            results.append(CheckResult(
                id: "p1.payload",
                group: group,
                name: "generateMobilePayload",
                tripped: nil,
                detail: inspectPayload(payload)
            ))
        } catch {
            results.append(CheckResult(id: "p1.payload", group: group, name: "generateMobilePayload", tripped: true, detail: describe(error)))
        }

        results.append(CheckResult(
            id: "p1.pair",
            group: group,
            name: "pair / DEVICE_INTEGRITY_FAILED",
            tripped: nil,
            detail: "Not executed. Pairing needs an AIB PingOne pairing key and tenant. Local getInfo does not expose AIB's server integrity verdict"
        ))
        return results
    }


    private static func pingOneRootedFromLog() -> CheckResult {
        let group = "PingOne SDK 2.4.2"
        guard let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return CheckResult(id: "p1.rooted", group: group, name: "local rooted flag", tripped: nil, detail: "documents directory unavailable")
        }
        let logURL = docs.appendingPathComponent("pingonev3.log")
        guard let log = try? String(contentsOf: logURL, encoding: .utf8) else {
            return CheckResult(id: "p1.rooted", group: group, name: "local rooted flag", tripped: nil, detail: "PingOne log not written yet")
        }
        if log.contains("\"rooted\":true") {
            return CheckResult(id: "p1.rooted", group: group, name: "local rooted flag", tripped: true, detail: "PingOne deviceRequirementsData.rooted = true")
        }
        if log.contains("\"rooted\":false") {
            return CheckResult(id: "p1.rooted", group: group, name: "local rooted flag", tripped: false, detail: "PingOne deviceRequirementsData.rooted = false")
        }
        return CheckResult(id: "p1.rooted", group: group, name: "local rooted flag", tripped: nil, detail: "PingOne log did not include a rooted flag")
    }

    private static func unreplicableNotes() -> [CheckResult] {
        [
            CheckResult(
                id: "limit.aib",
                group: "Not replicated",
                name: "AIB SecurityChecksModule",
                tripped: nil,
                detail: "Custom native module in the encrypted IPA. Methods include isDeveloperModeEnabled, isDebugModeEnabled, isUSBDebuggingEnabled, isTampered, isHookDetected, isProxyEnabled"
            ),
            CheckResult(
                id: "limit.daon",
                group: "Not replicated",
                name: "Daon Trust SDK 1.8.11",
                tripped: nil,
                detail: "Public SDK exists, but device integrity needs a TrustX server URL and FingerprintPro. Those credentials are not available here"
            )
        ]
    }

    private static func describe(_ error: Error) -> String {
        let ns = error as NSError
        return "\(ns.domain) code=\(ns.code) \(ns.localizedDescription)"
    }

    private static func stringify(_ value: Any) -> String {
        if JSONSerialization.isValidJSONObject(value),
           let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]),
           let text = String(data: data, encoding: .utf8) {
            return text
        }
        return String(describing: value)
    }

    private static func inspectPayload(_ payload: String) -> String {
        let prefix = "length \(payload.count); "
        if let data = payload.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) {
            return prefix + stringify(obj)
        }
        let parts = payload.split(separator: ".")
        if parts.count >= 2, let decoded = decodeJWTPart(String(parts[1])) {
            return prefix + "JWT payload: " + decoded
        }
        if let decoded = decodeJWTPart(payload) {
            return prefix + "base64: " + decoded
        }
        let clipped = payload.count > 180 ? String(payload.prefix(180)) + "…" : payload
        return prefix + "opaque: " + clipped
    }

    private static func decodeJWTPart(_ part: String) -> String? {
        var base64 = part.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        let pad = (4 - base64.count % 4) % 4
        base64 += String(repeating: "=", count: pad)
        guard let data = Data(base64Encoded: base64), let text = String(data: data, encoding: .utf8), !text.isEmpty else {
            return nil
        }
        return text
    }
}


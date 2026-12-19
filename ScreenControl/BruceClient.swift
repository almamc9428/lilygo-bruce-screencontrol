import SwiftUI
import UIKit

/// Talks to Bruce's WiFi WebUI: logs in, downloads the screen, sends button presses.
@MainActor
final class BruceClient: ObservableObject {
    enum State: Equatable { case idle, connecting, connected, failed(String) }

    @Published var state: State = .idle
    @Published var screen: UIImage?
    @Published var refreshMs: Int = 400

    private var host = ""
    private var user = ""
    private var password = ""
    private var pollTask: Task<Void, Never>?
    private var screenSize = CGSize(width: 320, height: 170)
    private var fetching = false
    private var failures = 0

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpCookieAcceptPolicy = .always
        cfg.httpShouldSetCookies = true
        cfg.httpCookieStorage = HTTPCookieStorage()
        cfg.timeoutIntervalForRequest = 4
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: cfg)
    }()

    private var base: String {
        var h = host.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.isEmpty { h = "bruce.local" }
        if !h.hasPrefix("http://") && !h.hasPrefix("https://") { h = "http://" + h }
        while h.hasSuffix("/") { h.removeLast() }
        return h
    }

    // MARK: connect

    func connect(host: String, user: String, password: String) {
        self.host = host; self.user = user; self.password = password
        stop()
        state = .connecting
        pollTask = Task { [weak self] in
            guard let self else { return }
            do {
                try await self.login()
                self.state = .connected
                await self.pollLoop()
            } catch {
                self.state = .failed(Self.describe(error))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    func pause() { stop() }
    func resume() {
        guard pollTask == nil, !host.isEmpty || !user.isEmpty else { return }
        connect(host: host, user: user, password: password)
    }

    private func login() async throws {
        guard let url = URL(string: base + "/login") else { throw ClientError.badAddress }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Self.form(["username": user, "password": password]).data(using: .utf8)
        let (_, resp) = try await session.data(for: req)
        // Bruce redirects to "/?failed" on a wrong password
        if let final = resp.url?.absoluteString, final.contains("failed") { throw ClientError.wrongPassword }
        guard let http = resp as? HTTPURLResponse, http.statusCode < 400 else { throw ClientError.unreachable }
    }

    // MARK: screen

    private func pollLoop() async {
        while !Task.isCancelled {
            if refreshMs > 0 { await fetchScreen() }
            let wait = refreshMs > 0 ? refreshMs : 500
            try? await Task.sleep(nanoseconds: UInt64(wait) * 1_000_000)
        }
    }

    func fetchScreen() async {
        guard !fetching, let url = URL(string: base + "/getscreen") else { return }
        fetching = true
        defer { fetching = false }
        do {
            let (data, resp) = try await session.data(from: url)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401 { try await login(); return }
            guard code == 200 else { throw ClientError.unreachable }
            let bytes = [UInt8](data)
            let size = screenSize
            let image = await Task.detached(priority: .userInitiated) { () -> (UIImage, CGSize) in
                let cmds = BruceProtocol.parse(bytes)
                let img = ScreenRenderer.render(cmds, fallbackSize: size)
                return (img, img.size)
            }.value
            screen = image.0
            screenSize = image.1
            failures = 0
            if state != .connected { state = .connected }
        } catch {
            failures += 1
            if failures >= 3 { state = .failed(Self.describe(error)) }
        }
    }

    // MARK: buttons

    enum Nav: String { case up, down, prev, next, sel, esc }

    func press(_ nav: Nav, holdMs: Int? = nil) {
        let cmd = holdMs.map { "nav \(nav.rawValue) \($0)" } ?? "nav \(nav.rawValue)"
        Task {
            await send(cmd)
            try? await Task.sleep(nanoseconds: 220_000_000)
            await fetchScreen()
        }
    }

    private func send(_ command: String) async {
        guard let url = URL(string: base + "/cm") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Self.form(["cmnd": command]).data(using: .utf8)
        if let result = try? await session.data(for: req),
           (result.1 as? HTTPURLResponse)?.statusCode == 401 {
            try? await login()
            _ = try? await session.data(for: req)
        }
    }

    // MARK: helpers

    enum ClientError: Error { case badAddress, wrongPassword, unreachable }

    static func describe(_ e: Error) -> String {
        switch e {
        case ClientError.wrongPassword: return "Wrong username or password."
        case ClientError.badAddress: return "That address doesn't look right."
        default: return "Can't reach Bruce. Same WiFi? Is the WebUI running on the device?"
        }
    }

    private static func form(_ dict: [String: String]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._*")
        return dict.map { k, v in
            let ev = v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
            return "\(k)=\(ev)"
        }.joined(separator: "&").replacingOccurrences(of: "%20", with: "+")
    }
}

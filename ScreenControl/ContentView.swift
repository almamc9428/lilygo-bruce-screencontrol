import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var client = BruceClient()
    @AppStorage("host") private var host = "bruce.local"
    @AppStorage("user") private var user = "admin"
    @AppStorage("refreshMs") private var refreshMs = 400
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack {
                background
                if landscape {
                    HStack(spacing: 20) {
                        screenArea.frame(maxWidth: .infinity)
                        controls.frame(width: min(320, geo.size.width * 0.4))
                    }
                    .padding(.horizontal, 20)
                } else {
                    VStack(spacing: 14) {
                        header
                        screenArea
                        Spacer(minLength: 4)
                        controls
                        Spacer(minLength: 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(host: $host, user: $user, refreshMs: $refreshMs) { password in
                client.refreshMs = refreshMs
                client.connect(host: host, user: user, password: password)
            }
        }
        .onAppear {
            client.refreshMs = refreshMs
            let pw = Keychain.load()
            if pw.isEmpty { showSettings = true }
            else { client.connect(host: host, user: user, password: pw) }
        }
        .onChange(of: refreshMs) { client.refreshMs = $0 }
        .onChange(of: scenePhase) { phase in
            if phase == .active { client.resume() } else { client.pause() }
        }
    }

    // MARK: pieces

    private var background: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Color(red: 0.11, green: 0.06, blue: 0.2), .clear], center: .topTrailing, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color(red: 0.03, green: 0.12, blue: 0.16), .clear], center: .bottomLeading, startRadius: 0, endRadius: 380)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack {
            (Text("Screen").foregroundColor(.white) +
             Text("Control").foregroundColor(Theme.purple))
                .font(.system(size: 22, weight: .heavy))
            Spacer()
            statusPill
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill").font(.system(size: 17)).foregroundColor(Theme.dim)
                    .frame(width: 36, height: 36).background(Theme.panel).clipShape(Circle())
            }
        }
    }

    private var statusPill: some View {
        let (txt, col): (String, Color) = {
            switch client.state {
            case .connected: return ("Connected", Theme.ok)
            case .connecting: return ("Connecting…", .orange)
            case .failed: return ("Offline", Theme.bad)
            case .idle: return ("Not set up", Theme.dim)
            }
        }()
        return HStack(spacing: 6) {
            Circle().fill(col).frame(width: 8, height: 8).shadow(color: col, radius: 4)
            Text(txt).font(.caption).foregroundColor(Theme.dim)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Capsule().fill(Theme.panel))
        .overlay(Capsule().stroke(Theme.line))
    }

    private var screenArea: some View {
        VStack(spacing: 8) {
            ZStack {
                Rectangle().fill(Color.black)
                if let img = client.screen {
                    Image(uiImage: img)
                        .interpolation(.none)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                }
                if case .failed(let msg) = client.state {
                    messageOverlay(icon: "wifi.exclamationmark", text: msg, button: "Retry") {
                        client.connect(host: host, user: user, password: Keychain.load())
                    }
                } else if client.screen == nil {
                    messageOverlay(icon: "antenna.radiowaves.left.and.right", text: "Connecting to Bruce…", button: nil, action: {})
                }
            }
            .aspectRatio(client.screen.map { $0.size.width / max(1, $0.size.height) } ?? 320.0 / 170.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .shadow(color: Theme.purple.opacity(0.25), radius: 18)
            .contentShape(Rectangle())
            .gesture(screenGesture)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(LinearGradient(colors: [Color(red: 0.10, green: 0.12, blue: 0.16), Color(red: 0.05, green: 0.06, blue: 0.08)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color(red: 0.15, green: 0.19, blue: 0.26)))
                    .shadow(color: .black.opacity(0.6), radius: 20, y: 12)
            )
            Text("Tap = OK · swipe ← → = turn · swipe ↑ ↓ = up/down · hold = long press")
                .font(.caption2).foregroundColor(Theme.dim).multilineTextAlignment(.center)
        }
    }

    private func messageOverlay(icon: String, text: String, button: String?, action: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 26)).foregroundColor(Theme.dim)
            Text(text).font(.footnote).foregroundColor(Theme.dim).multilineTextAlignment(.center)
            if let button {
                Button(button, action: action)
                    .font(.footnote.bold()).padding(.horizontal, 16).padding(.vertical, 7)
                    .background(Capsule().fill(Theme.purple)).foregroundColor(.white)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.75))
    }

    @State private var dragStart: Date?
    private var screenGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in if dragStart == nil { dragStart = Date() } }
            .onEnded { v in
                let held = Date().timeIntervalSince(dragStart ?? Date())
                dragStart = nil
                let dx = v.translation.width, dy = v.translation.height
                if abs(dx) < 15 && abs(dy) < 15 {
                    if held > 0.55 { tap(.sel, hold: 800) } else { tap(.sel) }
                } else if abs(dx) > abs(dy) {
                    tap(dx < 0 ? .next : .prev)
                } else {
                    tap(dy < 0 ? .down : .up)
                }
            }
    }

    private var controls: some View {
        VStack(spacing: 16) {
            DPad { tap($0) }
                .frame(width: 230, height: 230)
            HStack(spacing: 10) {
                PillButton(title: "Back", icon: "arrow.uturn.backward", tint: Color(red: 1, green: 0.7, blue: 0.74),
                           fill: Color(red: 0.11, green: 0.08, blue: 0.09)) { tap(.esc) }
                PillButton(title: "Hold OK", icon: "hand.tap.fill", tint: .white, fill: Theme.panel) { tap(.sel, hold: 800) }
            }
            Picker("Refresh", selection: $refreshMs) {
                Text("Fast").tag(200)
                Text("Normal").tag(400)
                Text("Slow").tag(1000)
                Text("Off").tag(0)
            }
            .pickerStyle(.segmented)
        }
        .frame(maxWidth: 420)
    }

    private func tap(_ nav: BruceClient.Nav, hold: Int? = nil) {
        UIImpactFeedbackGenerator(style: hold == nil ? .light : .heavy).impactOccurred()
        client.press(nav, holdMs: hold)
    }
}

// MARK: - D-pad

struct DPad: View {
    let action: (BruceClient.Nav) -> Void

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle()
                    .fill(AngularGradient(colors: [Color(red: 0.09, green: 0.11, blue: 0.15), Color(red: 0.05, green: 0.07, blue: 0.10),
                                                   Color(red: 0.09, green: 0.11, blue: 0.15), Color(red: 0.05, green: 0.07, blue: 0.10),
                                                   Color(red: 0.09, green: 0.11, blue: 0.15)], center: .center))
                    .overlay(Circle().stroke(Color(red: 0.15, green: 0.19, blue: 0.26)))
                    .shadow(color: .black.opacity(0.6), radius: 16, y: 10)
                arrow("arrowtriangle.up.fill", .up).offset(y: -s * 0.36)
                arrow("arrowtriangle.down.fill", .down).offset(y: s * 0.36)
                arrow("arrowtriangle.left.fill", .prev).offset(x: -s * 0.36)
                arrow("arrowtriangle.right.fill", .next).offset(x: s * 0.36)
                Button { action(.sel) } label: {
                    Text("OK").font(.system(size: 20, weight: .heavy)).foregroundColor(.white)
                        .frame(width: s * 0.42, height: s * 0.42)
                        .background(Circle().fill(RadialGradient(colors: [Color(red: 0.72, green: 0.49, blue: 1), Theme.purpleDeep],
                                                                 center: UnitPoint(x: 0.35, y: 0.3), startRadius: 2, endRadius: s * 0.3)))
                        .shadow(color: Theme.purple.opacity(0.5), radius: 12, y: 6)
                }
                .buttonStyle(PressStyle())
            }
            .frame(width: s, height: s)
        }
    }

    private func arrow(_ icon: String, _ nav: BruceClient.Nav) -> some View {
        Button { action(nav) } label: {
            Image(systemName: icon).font(.system(size: 22)).foregroundColor(Color(red: 0.71, green: 0.75, blue: 0.82))
                .frame(width: 64, height: 64).contentShape(Circle())
        }
        .buttonStyle(PressStyle())
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .brightness(configuration.isPressed ? 0.15 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct PillButton: View {
    let title: String, icon: String, tint: Color, fill: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(tint)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 14).fill(fill))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
        }
        .buttonStyle(PressStyle())
    }
}

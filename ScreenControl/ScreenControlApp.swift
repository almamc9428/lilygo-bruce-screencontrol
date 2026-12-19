import SwiftUI

@main
struct ScreenControlApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

enum Theme {
    static let bg = Color(red: 0.027, green: 0.035, blue: 0.051)
    static let panel = Color(red: 0.067, green: 0.086, blue: 0.118)
    static let line = Color(red: 0.133, green: 0.169, blue: 0.220)
    static let dim = Color(red: 0.49, green: 0.54, blue: 0.61)
    static let purple = Color(red: 0.64, green: 0.36, blue: 1.0)
    static let purpleDeep = Color(red: 0.42, green: 0.23, blue: 1.0)
    static let cyan = Color(red: 0.36, green: 0.85, blue: 1.0)
    static let ok = Color(red: 0.24, green: 0.88, blue: 0.56)
    static let bad = Color(red: 1.0, green: 0.36, blue: 0.42)
}

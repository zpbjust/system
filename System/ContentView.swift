import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "app.fill")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("System")
                .font(.largeTitle.bold())
            Text("Hello, world!")
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "video")
                .font(.system(size: 42))
                .foregroundStyle(.secondary)
            Text("Cover your keyboard while you type.")
                .font(.title2.weight(.medium))
            Text("Camera processing stays on this Mac.")
                .foregroundStyle(.secondary)
            Button("Start Camera", systemImage: "video.fill") {}
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }
}

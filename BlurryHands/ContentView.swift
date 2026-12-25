import SwiftUI

struct ContentView: View {
    @State private var camera = CameraModel()
    @State private var mirrored = true

    var body: some View {
        VStack(spacing: 14) {
            controls
            ZStack {
                Color.black
                if let frame = camera.frame {
                    CameraPreview(frame: frame, coverage: camera.coverage,
                                  mirrored: mirrored, region: $camera.settings.region)
                } else if camera.running {
                    ProgressView()
                        .controlSize(.large)
                        .environment(\.colorScheme, .dark)
                } else {
                    VStack(spacing: 14) {
                        Image(systemName: "video")
                            .font(.system(size: 40, weight: .light))
                        Text("Hide your hands while you type")
                            .font(.title2.weight(.medium))
                        Text("Your camera feed stays on this Mac.")
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .foregroundStyle(.white)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 6) {
                if let message = camera.errorMessage {
                    Text(message).foregroundStyle(.red)
                } else {
                    Text(instruction)
                        .fontWeight(.medium)
                }
                Text("Automatic detection can miss hands. Always Hide covers the selected area continuously. Audio is unprotected.")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .onDisappear { camera.stop() }
    }

    private var controls: some View {
        HStack(spacing: 18) {
            HStack(spacing: 7) {
                Circle()
                    .fill(status.color)
                    .frame(width: 8, height: 8)
                Text(status.title)
                    .fontWeight(.medium)
            }
            Spacer()
            Toggle("Mirror", isOn: $mirrored)
                .disabled(camera.frame == nil)
            Toggle("Always Hide", isOn: $camera.settings.alwaysHide)
                .disabled(camera.settings.region == nil)
            if camera.running {
                Button("Stop Camera", systemImage: "stop.fill", action: camera.stop)
                    .keyboardShortcut(.cancelAction)
            } else {
                Button("Start Camera", systemImage: "video.fill", action: camera.start)
                    .buttonStyle(.borderedProminent)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.regular)
    }

    private var status: (title: String, color: Color) {
        if !camera.running { return ("Camera off", .secondary) }
        if camera.frame == nil { return ("Starting camera…", .orange) }
        if camera.settings.region == nil { return ("Select an area", .orange) }
        if camera.coverage == .clear { return ("Area clear", .green) }
        return ("Area covered", .blue)
    }

    private var instruction: String {
        if camera.settings.region != nil {
            return "Drag a new rectangle to adjust the covered area."
        }
        return "Drag around your keyboard and typing space. If the keyboard is out of frame, tilt the camera down or move it back."
    }
}

import SwiftUI

struct CameraPreview: View {
    let frame: PreviewFrame
    let coverage: Coverage
    let mirrored: Bool
    @Binding var region: CGRect?
    @GestureState private var draft: CGRect?

    var body: some View {
        GeometryReader { proxy in
            let size = CGSize(width: frame.image.width, height: frame.image.height)
            let layout = PreviewGeometry(imageSize: size, viewport: proxy.size, mirrored: mirrored)
            let bounds = layout.imageBounds

            ZStack(alignment: .topLeading) {
                Image(decorative: frame.image, scale: 1, orientation: .up)
                    .resizable()
                    .frame(width: bounds.width, height: bounds.height)
                    .scaleEffect(x: mirrored ? -1 : 1, y: 1)
                    .position(x: bounds.midX, y: bounds.midY)

                if let region {
                    let rect = layout.displayRect(for: region)
                    Rectangle()
                        .fill(coverage == .opaque ? Color.black : Color.clear)
                        .overlay {
                            Rectangle().strokeBorder(.white.opacity(0.85), lineWidth: 1.5)
                        }
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                }

                if let draft, !draft.isEmpty {
                    let rect = layout.displayRect(for: draft)
                    Rectangle()
                        .fill(.blue.opacity(0.18))
                        .overlay {
                            Rectangle().strokeBorder(.white, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        }
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(selectionGesture(in: layout))
            .transaction { $0.animation = nil }
        }
    }

    private func selectionGesture(in layout: PreviewGeometry) -> some Gesture {
        DragGesture(minimumDistance: 3)
            .updating($draft) { value, draft, _ in
                draft = layout.selection(from: value.startLocation, to: value.location)
            }
            .onEnded { value in
                let selection = layout.selection(from: value.startLocation, to: value.location)
                let rect = layout.displayRect(for: selection)
                if rect.width >= 12, rect.height >= 12 {
                    region = selection
                }
            }
    }
}

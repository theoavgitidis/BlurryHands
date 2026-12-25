# BlurryHands

BlurryHands is a local webcam preview for Apple silicon Macs running macOS 15 or later. It uses AVFoundation, Vision hand poses and Core Image to cover a fixed keyboard area. The effect applies only to this window. Virtual camera support is planned for a later version.

## Launch

Open `BlurryHands.app` if you have a local build. From source, open `BlurryHands.xcodeproj` in Xcode 16.2 or later, select **BlurryHands** and **My Mac**, then press **⌘R**. The project uses local ad hoc signing.

Click **Start Camera** and allow camera access. If you previously denied it, enable BlurryHands under **System Settings → Privacy & Security → Camera**. The app processes video on your Mac without recording, saving, uploading or logging frames. It requests only camera access.

## Try a fake PIN

1. Keep your face and keyboard in view. If the keyboard is out of frame, tilt the camera down or move it farther back.
2. Drag a rectangle around the keyboard and the space your hands move through while typing. Drag again to replace it.
3. In a blank text editor, type **4826** with one hand, then both. Check that the entire rectangle blurs as either hand enters it. Keep one hand near the keys while lifting the other.
4. Move both hands away. The area should clear after at least **0.75 seconds**. Wave near your face and check that the gesture remains visible.
5. Turn on **Always Hide**. The rectangle should stay black. Resize the window and toggle **Mirror** to check alignment. Click **Stop Camera** to end the preview.

Automatic detection can miss hands. Use **Always Hide** for continuous coverage of the selected area. Audio is unprotected. Use only a fake PIN for testing.

## Automated checks

Press **⌘U** in Xcode or run `xcodebuild -scheme BlurryHands -destination 'platform=macOS,arch=arm64' test`. Tests use simulated hand positions and synthetic images. They cover edge contact, missed detections, stale results, the release delay and mask alignment. Live tracking depends on camera angle, lighting and hand visibility.

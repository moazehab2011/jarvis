import SwiftUI
import MediaPlayer

/// Apple Music mini-player shown on the Record screen.
struct MusicBar: View {
    @Environment(MusicController.self) private var music
    @State private var showPicker = false

    var body: some View {
        HStack(spacing: 12) {
            artwork

            VStack(alignment: .leading, spacing: 2) {
                Text(music.title ?? (music.isAuthorized ? "Not Playing" : "Apple Music"))
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(music.artist ?? (music.isAuthorized ? "Pick something to ride to" : "Connect to control your music"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if music.isAuthorized {
                HStack(spacing: 18) {
                    Button(action: music.previous) { Image(systemName: "backward.fill") }
                    Button(action: music.togglePlayPause) {
                        Image(systemName: music.isPlaying ? "pause.fill" : "play.fill")
                            .font(.title2)
                            .frame(width: 28)
                    }
                    Button(action: music.next) { Image(systemName: "forward.fill") }
                    Menu {
                        Button { showPicker = true } label: { Label("Choose Songs…", systemImage: "music.note.list") }
                        Button(action: music.shuffleLibrary) { Label("Shuffle My Library", systemImage: "shuffle") }
                        Button(action: music.openMusicApp) { Label("Open Apple Music", systemImage: "arrow.up.forward.app") }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                .foregroundStyle(.primary)
                .font(.title3)
            } else {
                Button("Connect", action: music.requestAccess)
                    .buttonStyle(.borderedProminent)
                    .tint(.pink)
            }
        }
        .padding(10)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
        .sheet(isPresented: $showPicker) {
            MediaPicker(isPresented: $showPicker) { music.play($0) }
                .ignoresSafeArea()
        }
    }

    private var artwork: some View {
        Group {
            if let image = music.artwork {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [.pink, .red], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "music.note").foregroundStyle(.white).font(.title3)
                }
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// The system Apple Music song picker.
struct MediaPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onPick: (MPMediaItemCollection) -> Void

    func makeUIViewController(context: Context) -> MPMediaPickerController {
        let picker = MPMediaPickerController(mediaTypes: .music)
        picker.allowsPickingMultipleItems = true
        picker.showsCloudItems = true
        picker.prompt = "Pick songs for your ride"
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: MPMediaPickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, MPMediaPickerControllerDelegate {
        let parent: MediaPicker
        init(_ parent: MediaPicker) { self.parent = parent }

        func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection) {
            parent.onPick(mediaItemCollection)
            parent.isPresented = false
        }

        func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController) {
            parent.isPresented = false
        }
    }
}

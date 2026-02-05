import SwiftUI
import PhotosUI
import AVKit

struct ContentView: View {
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedVideoURL: URL?
    @State private var videoThumbnail: UIImage?
    @State private var originalFileSize: Int = 0
    @State private var videoDuration: TimeInterval = 0
    @State private var selectedQuality: VideoCompressor.Quality = .medium
    @State private var showResult = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                headerView

                videoPreviewArea

                if selectedVideoURL != nil {
                    videoInfoView
                    qualitySelector
                    compressButton
                }

                Spacer()

                videoPickerButton
            }
            .padding()
            .navigationDestination(isPresented: $showResult) {
                if let url = selectedVideoURL {
                    ResultView(
                        originalVideoURL: url,
                        originalFileSize: originalFileSize,
                        quality: selectedQuality
                    )
                }
            }
        }
    }

    private var headerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "video.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)
                .foregroundStyle(.blue)

            Text("LiteVideo")
                .font(.title)
                .fontWeight(.bold)

            Text("動画を軽量化")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var videoPreviewArea: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
                .frame(height: 200)

            if let thumbnail = videoThumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topTrailing) {
                        Button {
                            clearSelection()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .shadow(radius: 2)
                        }
                        .padding(8)
                    }
                    .overlay {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.white.opacity(0.8))
                    }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "video.badge.plus")
                        .font(.system(size: 40))
                        .foregroundStyle(.gray)
                    Text("タップして動画を選択")
                        .foregroundStyle(.gray)
                }
            }
        }
    }

    private var videoInfoView: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text("サイズ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(VideoCompressor.formatFileSize(originalFileSize))
                    .font(.headline)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("長さ")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(VideoCompressor.formatDuration(videoDuration))
                    .font(.headline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var qualitySelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("圧縮品質")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Picker("品質", selection: $selectedQuality) {
                ForEach(VideoCompressor.Quality.allCases, id: \.self) { quality in
                    Text(quality.rawValue).tag(quality)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var compressButton: some View {
        Button {
            showResult = true
        } label: {
            Text("圧縮する")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.blue)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var videoPickerButton: some View {
        PhotosPicker(
            selection: $selectedItem,
            matching: .videos
        ) {
            Text("動画を選択")
                .font(.headline)
                .foregroundStyle(.blue)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.blue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .onChange(of: selectedItem) { _, newItem in
            Task {
                await loadVideo(from: newItem)
            }
        }
    }

    private func loadVideo(from item: PhotosPickerItem?) async {
        guard let item = item else { return }

        do {
            if let movie = try await item.loadTransferable(type: VideoTransferable.self) {
                await MainActor.run {
                    selectedVideoURL = movie.url
                    originalFileSize = VideoCompressor.getFileSize(at: movie.url)
                    videoDuration = VideoCompressor.getVideoDuration(from: movie.url)
                    videoThumbnail = VideoCompressor.generateThumbnail(from: movie.url)
                }
            }
        } catch {
            print("動画の読み込みに失敗しました: \(error)")
        }
    }

    private func clearSelection() {
        selectedItem = nil
        selectedVideoURL = nil
        videoThumbnail = nil
        originalFileSize = 0
        videoDuration = 0
    }
}

struct VideoTransferable: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("mov")
            try FileManager.default.copyItem(at: received.file, to: tempURL)
            return Self(url: tempURL)
        }
    }
}

#Preview {
    ContentView()
}

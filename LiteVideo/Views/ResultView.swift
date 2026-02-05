import SwiftUI
import Photos

struct ResultView: View {
    let originalVideoURL: URL
    let originalFileSize: Int
    let quality: VideoCompressor.Quality

    @Environment(\.dismiss) private var dismiss

    @State private var compressedVideoURL: URL?
    @State private var compressedFileSize: Int = 0
    @State private var compressedThumbnail: UIImage?
    @State private var isCompressing = true
    @State private var progress: Double = 0.0
    @State private var errorMessage: String?
    @State private var showSaveAlert = false
    @State private var saveAlertMessage = ""
    @State private var showShareSheet = false

    var body: some View {
        VStack(spacing: 24) {
            if isCompressing {
                compressingView
            } else if let error = errorMessage {
                errorView(message: error)
            } else {
                resultView
            }
        }
        .padding()
        .navigationTitle("圧縮結果")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            compressVideo()
        }
        .alert("保存", isPresented: $showSaveAlert) {
            Button("OK") {}
        } message: {
            Text(saveAlertMessage)
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = compressedVideoURL {
                ShareSheet(items: [url])
            }
        }
    }

    private var compressingView: some View {
        VStack(spacing: 24) {
            Spacer()

            ProgressView(value: progress) {
                Text("圧縮中...")
                    .font(.headline)
            } currentValueLabel: {
                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .progressViewStyle(.linear)
            .padding(.horizontal, 40)

            Spacer()
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.red)

            Text("エラーが発生しました")
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("戻る") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
    }

    private var resultView: some View {
        VStack(spacing: 24) {
            if let thumbnail = compressedThumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.white.opacity(0.8))
                    }
            }

            statsView

            actionButtons

            Spacer()
        }
    }

    private var statsView: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("元のサイズ")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(VideoCompressor.formatFileSize(originalFileSize))
                        .font(.headline)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text("圧縮後")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(VideoCompressor.formatFileSize(compressedFileSize))
                        .font(.headline)
                        .foregroundStyle(.green)
                }
            }

            let ratio = VideoCompressor.compressionRatio(original: originalFileSize, compressed: compressedFileSize)
            Text("\(String(format: "%.1f", ratio))% 削減")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.blue)
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                saveToPhotoLibrary()
            } label: {
                Label("カメラロールに保存", systemImage: "square.and.arrow.down")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Button {
                showShareSheet = true
            } label: {
                Label("共有", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.green)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func compressVideo() {
        VideoCompressor.compress(
            url: originalVideoURL,
            quality: quality,
            progressHandler: { prog in
                progress = prog
            },
            completion: { url, error in
                isCompressing = false

                if let error = error {
                    errorMessage = error.localizedDescription
                    return
                }

                if let url = url {
                    compressedVideoURL = url
                    compressedFileSize = VideoCompressor.getFileSize(at: url)
                    compressedThumbnail = VideoCompressor.generateThumbnail(from: url)
                }
            }
        )
    }

    private func saveToPhotoLibrary() {
        guard let url = compressedVideoURL else { return }

        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized else {
                DispatchQueue.main.async {
                    saveAlertMessage = "写真ライブラリへのアクセスが許可されていません"
                    showSaveAlert = true
                }
                return
            }

            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
            } completionHandler: { success, error in
                DispatchQueue.main.async {
                    if success {
                        saveAlertMessage = "カメラロールに保存しました"
                    } else {
                        saveAlertMessage = "保存に失敗しました: \(error?.localizedDescription ?? "不明なエラー")"
                    }
                    showSaveAlert = true
                }
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    NavigationStack {
        ResultView(
            originalVideoURL: URL(fileURLWithPath: "/tmp/test.mov"),
            originalFileSize: 10_000_000,
            quality: .medium
        )
    }
}

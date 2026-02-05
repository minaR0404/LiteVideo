import Foundation
import AVFoundation
import UIKit

class VideoCompressor {

    enum Quality: String, CaseIterable {
        case low = "低"
        case medium = "中"
        case high = "高"
        case highest = "最高"

        var preset: String {
            switch self {
            case .low:
                return AVAssetExportPresetLowQuality
            case .medium:
                return AVAssetExportPresetMediumQuality
            case .high:
                return AVAssetExportPreset1280x720
            case .highest:
                return AVAssetExportPreset1920x1080
            }
        }
    }

    static func compress(
        url: URL,
        quality: Quality,
        progressHandler: @escaping (Double) -> Void,
        completion: @escaping (URL?, Error?) -> Void
    ) {
        let asset = AVAsset(url: url)

        guard let exportSession = AVAssetExportSession(asset: asset, presetName: quality.preset) else {
            completion(nil, NSError(domain: "VideoCompressor", code: -1, userInfo: [NSLocalizedDescriptionKey: "エクスポートセッションを作成できませんでした"]))
            return
        }

        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("mp4")

        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true

        let timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            progressHandler(Double(exportSession.progress))
        }

        exportSession.exportAsynchronously {
            timer.invalidate()

            DispatchQueue.main.async {
                switch exportSession.status {
                case .completed:
                    progressHandler(1.0)
                    completion(outputURL, nil)
                case .failed:
                    completion(nil, exportSession.error)
                case .cancelled:
                    completion(nil, NSError(domain: "VideoCompressor", code: -2, userInfo: [NSLocalizedDescriptionKey: "エクスポートがキャンセルされました"]))
                default:
                    completion(nil, NSError(domain: "VideoCompressor", code: -3, userInfo: [NSLocalizedDescriptionKey: "不明なエラーが発生しました"]))
                }
            }
        }
    }

    static func generateThumbnail(from url: URL) -> UIImage? {
        let asset = AVAsset(url: url)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true

        let time = CMTime(seconds: 0, preferredTimescale: 600)

        do {
            let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
            return UIImage(cgImage: cgImage)
        } catch {
            return nil
        }
    }

    static func getVideoDuration(from url: URL) -> TimeInterval {
        let asset = AVAsset(url: url)
        return CMTimeGetSeconds(asset.duration)
    }

    static func formatDuration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", minutes, secs)
    }

    static func formatFileSize(_ bytes: Int) -> String {
        let kb = Double(bytes) / 1024
        if kb < 1024 {
            return String(format: "%.1f KB", kb)
        } else {
            let mb = kb / 1024
            return String(format: "%.2f MB", mb)
        }
    }

    static func compressionRatio(original: Int, compressed: Int) -> Double {
        guard original > 0 else { return 0 }
        return (1.0 - Double(compressed) / Double(original)) * 100
    }

    static func getFileSize(at url: URL) -> Int {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return attributes[.size] as? Int ?? 0
        } catch {
            return 0
        }
    }
}

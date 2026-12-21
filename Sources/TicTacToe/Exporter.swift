import Foundation
import Photos

enum Exporter {
    enum SaveError: LocalizedError {
        case notAllowed

        var errorDescription: String? {
            "Photos access is off. Turn it on in Settings > Apps > Tic Tac Toe, then try again."
        }
    }

    static func saveToPhotos(_ png: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw SaveError.notAllowed }
        // Photos runs this block on its own queue, so it only touches the PNG data.
        try await PHPhotoLibrary.shared().performChanges { @Sendable in
            PHAssetCreationRequest.forAsset().addResource(with: .photo, data: png, options: nil)
        }
    }

    static func writeFile(_ png: Data) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Tic Tac Toe.png")
        try png.write(to: url, options: .atomic)
        return url
    }
}

//
//  TestMediaPreloader.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 15/10/26.
//

import Foundation
import UIKit

/// One remote image or audio file a test needs, plus the key the question views
/// use to find it in `PhotoModelFileManager` / `AudioModelFileManager`.
struct TestMediaItem: Hashable {
    enum Kind { case image, audio }
    let kind: Kind
    let url: String
    let key: String
}

/// Downloads every image/audio a generated `Test` uses before it starts, so the
/// test then runs fully offline from the on-disk caches.
@MainActor
final class TestMediaPreloader: ObservableObject {
    @Published private(set) var isDownloading = false
    @Published private(set) var completed = 0
    @Published private(set) var total = 0

    var progress: Double { total == 0 ? 0 : Double(completed) / Double(total) }

    private let photoManager = PhotoModelFileManager.instance
    private let audioManager = AudioModelFileManager.instance
    private let maxConcurrentDownloads = 6

    // MARK: - Collecting media

    /// Every remote file `test` will show or play. Keys must match exactly what each
    /// question view looks up, otherwise the views won't find the cached file.
    static func mediaItems(for test: Test) -> [TestMediaItem] {
        var items: [TestMediaItem] = []

        func add(_ kind: TestMediaItem.Kind, url: String?, key: String?) {
            // Some JSON entries hold text (e.g. "The bed is old.") instead of a link; skip those.
            guard let url, let scheme = URL(string: url)?.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  let key, !key.isEmpty else { return }
            items.append(TestMediaItem(kind: kind, url: url, key: key.filter { !$0.isWhitespace }))
        }

        for question in test.questions {
            switch question {
            case .choosePhoto(let scene):
                // Matches ChoosePhotoDetailView.loadSingleImage / audioName.
                for imageUrl in scene.imageUrls {
                    add(.image, url: imageUrl, key: imageUrl.fileNameWithoutExtension)
                }
                add(.audio, url: scene.audioUrl, key: scene.audioUrl.fileNameWithoutExtension)
            case .completeSentence(let sentence):
                add(.image, url: sentence.imageUrl, key: sentence.imageUrl?.fileNameWithoutExtension)
                add(.audio, url: sentence.audioUrl, key: sentence.audioUrl?.fileNameWithoutExtension)
            case .multiChoice(let multiChoice):
                add(.image, url: multiChoice.questionImageUrl, key: multiChoice.questionImageUrl?.fileNameWithoutExtension)
                add(.audio, url: multiChoice.questionAudioUrl, key: multiChoice.questionAudioUrl?.fileNameWithoutExtension)
            case .grammar(let grammar):
                // Matches GrammarDetailView's `audioKey: "grammar-\(grammar.id)"`.
                add(.audio, url: grammar.audioUrl, key: "grammar-\(grammar.id)")
            case .pairingGame:
                // Text only — no remote media.
                break
            }
        }

        // Dedupe by key: the caches are keyed by key, so one download serves every use.
        var seenKeys = Set<String>()
        return items.filter { seenKeys.insert("\($0.kind)-\($0.key)").inserted }
    }

    // MARK: - Cache checks

    func missingItems(for test: Test) -> [TestMediaItem] {
        Self.mediaItems(for: test).filter { !isCached($0) }
    }

    private func isCached(_ item: TestMediaItem) -> Bool {
        let path: URL?
        let minimumSize: Int64
        switch item.kind {
        case .image:
            path = photoManager.getImagePath(key: item.key)
            minimumSize = 1
        case .audio:
            path = audioManager.getAudioPath(key: item.key)
            // Same rule as the detail views: anything under 1KB is a broken leftover.
            minimumSize = 1024
        }
        guard let path,
              let size = try? FileManager.default.attributesOfItem(atPath: path.path)[.size] as? Int64
        else { return false }
        return size >= minimumSize
    }

    // MARK: - Downloading

    private enum FetchResult {
        case success(Data)
        /// The server answered but the file isn't there (e.g. a 404 from a typo in the JSON).
        /// Retrying won't help, so this doesn't count as a download failure.
        case brokenLink(statusCode: Int)
        /// No connection, timeout, etc. — worth retrying.
        case networkError
    }

    /// Downloads `items`, updating `completed`/`total` as each one finishes.
    /// Returns the items that failed because of the network (empty means the test is
    /// ready). Broken links are only logged, since retrying can't fix them.
    func download(_ items: [TestMediaItem]) async -> [TestMediaItem] {
        guard !items.isEmpty else { return [] }
        isDownloading = true
        completed = 0
        total = items.count
        defer { isDownloading = false }

        var failed: [TestMediaItem] = []
        await withTaskGroup(of: (TestMediaItem, FetchResult).self) { group in
            // Keep at most `maxConcurrentDownloads` in flight; start the next as each finishes.
            var nextIndex = 0
            while nextIndex < min(maxConcurrentDownloads, items.count) {
                let item = items[nextIndex]
                group.addTask { (item, await Self.fetch(item.url)) }
                nextIndex += 1
            }

            for await (item, result) in group {
                switch result {
                case .success(let data):
                    if !save(data, for: item) {
                        print("⚠️ Preload: invalid file content, skipped: \(item.url)")
                    }
                case .brokenLink(let statusCode):
                    print("⚠️ Preload: broken link (HTTP \(statusCode)), skipped: \(item.url)")
                case .networkError:
                    failed.append(item)
                }
                completed += 1

                if nextIndex < items.count {
                    let next = items[nextIndex]
                    group.addTask { (next, await Self.fetch(next.url)) }
                    nextIndex += 1
                }
            }
        }
        return failed
    }

    private nonisolated static func fetch(_ urlString: String) async -> FetchResult {
        guard let url = URL(string: urlString) else { return .brokenLink(statusCode: 0) }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse else { return .networkError }
            switch http.statusCode {
            case 200...299: return .success(data)
            case 400...499: return .brokenLink(statusCode: http.statusCode)
            default: return .networkError // 5xx: server hiccup, may work on retry
            }
        } catch {
            print("❌ Preload failed: \(urlString) — \(error.localizedDescription)")
            return .networkError
        }
    }

    private func save(_ data: Data, for item: TestMediaItem) -> Bool {
        switch item.kind {
        case .image:
            // PhotoModelFileManager stores PNG-encoded UIImages; go through it to keep that format.
            guard let image = UIImage(data: data) else { return false }
            photoManager.add(key: item.key, value: image)
        case .audio:
            guard data.count > 1024, let destination = audioManager.getAudioPath(key: item.key) else { return false }
            // Write to a temp file then move, so a half-written mp3 never looks cached.
            let tempURL = destination.appendingPathExtension("tmp-\(UUID().uuidString)")
            do {
                try data.write(to: tempURL, options: .atomic)
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.moveItem(at: tempURL, to: destination)
            } catch {
                try? FileManager.default.removeItem(at: tempURL)
                return false
            }
        }
        return isCached(item)
    }
}

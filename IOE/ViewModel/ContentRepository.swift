//
//  ContentRepository.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 23/3/25.
//

import Foundation

/// Loads one grade's question JSON from `Content/grade<N>/` in the bundle, preferring a
/// fresher copy downloaded from the URLs in that grade's `manifest.json`.
final class ContentRepository {
    let grade: Grade
    let manifest: GradeManifest

    private let bundle: Bundle
    private let remoteCacheDirectory: URL
    private let remoteSession: URLSession

    /// - Parameters:
    ///   - cacheRoot: Folder for downloaded JSON. Grade 3 uses it directly — that's where
    ///     v2.2 cached its files — and other grades get a `g<N>` subfolder inside it.
    init(
        grade: Grade,
        bundle: Bundle = .main,
        cacheRoot: URL = URL.cachesDirectory.appending(path: "RemoteJson", directoryHint: .isDirectory),
        session: URLSession = ContentRepository.makeRemoteSession()
    ) {
        self.grade = grade
        self.bundle = bundle
        self.remoteSession = session

        let cacheDirectory = grade == .legacy
            ? cacheRoot
            : cacheRoot.appending(path: "g\(grade.number)", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        self.remoteCacheDirectory = cacheDirectory

        do {
            manifest = try Self.loadManifest(for: grade, bundle: bundle)
        } catch {
            print("❌ Error loading manifest for \(grade.displayName): \(error)")
            manifest = .empty(for: grade)
        }
    }

    static func makeRemoteSession() -> URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 6
        config.timeoutIntervalForResource = 6
        return URLSession(configuration: config)
    }

    /// Bundle folder holding this grade's JSON files and manifest.
    static func contentSubdirectory(for grade: Grade) -> String {
        "Content/grade\(grade.number)"
    }

    /// Whether this build ships `grade`'s content (its manifest is in the bundle).
    static func hasContent(for grade: Grade, bundle: Bundle = .main) -> Bool {
        bundle.url(forResource: "manifest", withExtension: "json",
                   subdirectory: contentSubdirectory(for: grade)) != nil
    }

    static func loadManifest(for grade: Grade, bundle: Bundle = .main) throws -> GradeManifest {
        guard let url = bundle.url(forResource: "manifest", withExtension: "json",
                                   subdirectory: contentSubdirectory(for: grade)) else {
            throw NSError(domain: "FileError", code: 404,
                          userInfo: [NSLocalizedDescriptionKey: "manifest.json not found for \(grade.displayName)"])
        }
        return try JSONDecoder().decode(GradeManifest.self, from: Data(contentsOf: url))
    }

    func cachedFileURL(for file: ContentFile) -> URL {
        remoteCacheDirectory.appending(path: "\(file.rawValue).json")
    }

    // MARK: - Remote update

    /// Downloads the latest topic JSON files listed in the manifest and caches each one
    /// locally when it's reachable and parses as JSON. `load(_:)` then prefers the cached
    /// copy, falling back to the bundled file whenever a download failed, was invalid, or
    /// doesn't match the shape the caller expects.
    func updateTopicsFromServer() async {
        await withTaskGroup(of: Void.self) { group in
            for (file, url) in manifest.remoteURLs {
                group.addTask { [weak self] in
                    await self?.refreshCachedFile(file, from: url)
                }
            }
        }
    }

    private func refreshCachedFile(_ file: ContentFile, from url: URL) async {
        do {
            let (data, response) = try await remoteSession.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                print("⚠️ Remote update skipped for \(file.rawValue).json: bad response")
                return
            }
            guard (try? JSONSerialization.jsonObject(with: data)) != nil else {
                print("⚠️ Remote update skipped for \(file.rawValue).json: not valid JSON")
                return
            }
            try data.write(to: cachedFileURL(for: file), options: .atomic)
        } catch {
            print("⚠️ Remote update skipped for \(file.rawValue).json: \(error.localizedDescription)")
        }
    }

    // MARK: - Generic JSON loader

    func load<T: Decodable>(_ file: ContentFile) throws -> T {
        if let cachedData = try? Data(contentsOf: cachedFileURL(for: file)),
           let decoded = try? JSONDecoder().decode(T.self, from: cachedData) {
            return decoded
        }
        return try loadBundled(file)
    }

    /// The copy shipped inside the app, ignoring any downloaded update.
    func loadBundled<T: Decodable>(_ file: ContentFile) throws -> T {
        guard let url = bundle.url(forResource: file.rawValue, withExtension: "json",
                                   subdirectory: Self.contentSubdirectory(for: grade)) else {
            throw NSError(domain: "FileError", code: 404,
                          userInfo: [NSLocalizedDescriptionKey: "\(file.rawValue).json not found for \(grade.displayName)"])
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("Error decoding \(file.rawValue).json: \(error)")
            throw error
        }
    }

    // MARK: - Topic fetchers

    func getTopics() async throws -> [WordTopic] {
        try load(.wordTopics)
    }

    func getMutiChoiceTopics() async throws -> [MultiChoiceTopic] {
        let topics: [MultiChoiceTopic] = try load(.multiChoiceTopics)
        // ✅ Guard against stray placeholder entries in the source JSON (e.g. blank text/imageUrl)
        return topics.filter { !$0.text.isEmpty }
    }

    func getPairGames() async throws -> [PairGameTopic] {
        let topics: [PairGameTopic] = try load(.pairingGameTopics)
        // ✅ Guard against stray placeholder entries in the source JSON (e.g. blank text/imageUrl)
        return topics.filter { !$0.text.isEmpty }
    }

    func getChoosePhotoTopics() async throws -> [ChoosePhotoTopic] {
        let topics: [ChoosePhotoTopic] = try load(.choosePhotoTopics)
        // ✅ Guard against stray placeholder entries in the source JSON (e.g. blank text/imageUrl)
        return topics.filter { !$0.text.isEmpty }
    }

    func getCompleteSentenceTopics() async throws -> [CompleteSentenceTopic] {
        let topics: [CompleteSentenceTopic] = try load(.completeSentenceTopics)
        // ✅ Guard against stray placeholder entries in the source JSON (e.g. blank text/imageUrl)
        return topics.filter { !$0.text.isEmpty }
    }

    func getGrammarTopics() async throws -> [GrammarTopic] {
        let topics: [GrammarTopic] = try load(.grammarTopics)
        // ✅ Guard against stray placeholder entries in the source JSON (e.g. blank text/imageUrl)
        return topics.filter { !$0.text.isEmpty }
    }

    func getTests() async throws -> [Test] {
        try load(.testTopics)
    }
}

//
//  PickBackup.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Online copy of which grades each pack purchase was spent on, so a reinstall gets the same
//  grades back. One Firestore document per purchase in `ioePackPicks`, named by a hash of the
//  store transaction id, over REST: no login and no Firebase SDK. The rules (in
//  GRADE_PACKS_PLAN.md) allow no listing or deleting, and picks can be added but never swapped.
//

import CryptoKit
import Foundation

protocol PickBackingUp: Sendable {
    /// False when no project is set up: picks then stay on this device.
    var isConfigured: Bool { get }
    /// The saved grade keys; empty when nothing was saved yet, nil when the server can't be read.
    func load(transactionID: String) async -> [String]?
    /// Creates or extends the document. False when it could not be written.
    func save(transactionID: String, packID: String, grades: [String]) async -> Bool
}

struct PickBackup: PickBackingUp {
    static let collection = "ioePackPicks"

    private let projectID: String
    private let apiKey: String
    private let session: URLSession

    init(projectID: String, apiKey: String) {
        self.projectID = projectID
        self.apiKey = apiKey
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 6
        configuration.timeoutIntervalForResource = 10
        session = URLSession(configuration: configuration)
    }

    /// Reads `PickBackup.plist` (keys `projectID`, `apiKey`) from `IOE/Config/`. Not in git.
    static func fromBundle(_ bundle: Bundle = .main) -> PickBackup {
        let values = bundle.url(forResource: "PickBackup", withExtension: "plist")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? PropertyListDecoder().decode([String: String].self, from: $0) }
        let backup = PickBackup(projectID: values?["projectID"] ?? "", apiKey: values?["apiKey"] ?? "")
        if !backup.isConfigured {
            print("⚠️ IOE/Config/PickBackup.plist is missing or incomplete: pack picks stay on this device only.")
        }
        return backup
    }

    var isConfigured: Bool { !projectID.isEmpty && !apiKey.isEmpty }

    static func documentName(for transactionID: String) -> String {
        SHA256.hash(data: Data(transactionID.utf8))
            .map { byte in (byte < 16 ? "0" : "") + String(byte, radix: 16) }
            .joined()
    }

    private func url(for transactionID: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "firestore.googleapis.com"
        components.path = "/v1/projects/\(projectID)/databases/(default)/documents/\(Self.collection)/"
            + Self.documentName(for: transactionID)
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]
        return components.url
    }

    // MARK: - Wire format

    private struct Document: Codable {
        struct Value: Codable {
            var stringValue: String?
            var arrayValue: ArrayValue?
        }
        struct ArrayValue: Codable { var values: [Value]? }
        var fields: [String: Value]?
    }

    static func body(packID: String, grades: [String]) -> Data? {
        let list = Document.ArrayValue(values: grades.map { Document.Value(stringValue: $0) })
        return try? JSONEncoder().encode(Document(fields: [
            "product": Document.Value(stringValue: packID),
            "grades": Document.Value(arrayValue: list)
        ]))
    }

    static func grades(from data: Data) -> [String]? {
        guard let document = try? JSONDecoder().decode(Document.self, from: data) else { return nil }
        return document.fields?["grades"]?.arrayValue?.values?.compactMap(\.stringValue) ?? []
    }

    // MARK: - Requests

    func load(transactionID: String) async -> [String]? {
        guard isConfigured, let url = url(for: transactionID),
              let (data, response) = try? await session.data(from: url),
              let status = (response as? HTTPURLResponse)?.statusCode else { return nil }
        switch status {
        case 404: return []
        case 200: return Self.grades(from: data)
        default:
            print("⚠️ PickBackup load failed: HTTP \(status)")
            return nil
        }
    }

    func save(transactionID: String, packID: String, grades: [String]) async -> Bool {
        guard isConfigured, let url = url(for: transactionID),
              let body = Self.body(packID: packID, grades: grades) else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        guard let (_, response) = try? await session.upload(for: request, from: body),
              let status = (response as? HTTPURLResponse)?.statusCode else { return false }
        if status != 200 { print("⚠️ PickBackup save failed: HTTP \(status)") }
        return status == 200
    }
}

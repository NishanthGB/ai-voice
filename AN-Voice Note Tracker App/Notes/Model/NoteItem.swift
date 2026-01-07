//
//  NoteItem.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 09/11/25.
//


import Foundation
import AVFoundation
import FoundationModels

@Observable
class NoteItem: Codable, Identifiable, Hashable {
    enum CodingKeys: String, CodingKey {
        case _id = "id"
        case _title = "title"
        case _text = "text"
        case _transcript = "transcript"
        case _summary = "summary"
//        case _action_items = "action_items"
        case _userId = "userId"
        case _createdAt = "createdAt"
        case _url = "url"
        case _isDone = "isDone"
    }
    var id: String?
    var title: String? = ""
    var text: AttributedString? = ""
    var transcript: String? = ""
    var summary: String? = ""
//    var action_items: [String] = [""]
    var userId: String?
    var createdAt: String?
    var url: URL?
    var isDone: Bool? = false
    init(id: String? = nil, userId: String? = nil, createdAt: String? = nil,isDone: Bool = false) {
        self.id = id
        self.userId = userId
        self.createdAt = createdAt
        self.isDone = isDone
    }
//    static var example =
//        NoteItem(id: "1", title: "Title", transcript: "Transcript", summary: "Summary", userId: "1", createdAt: "2025-11-03T12:34:56Z")

    // MARK: - Hashable & Equatable
    static func == (lhs: NoteItem, rhs: NoteItem) -> Bool {
        return lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

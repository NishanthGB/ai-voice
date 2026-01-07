//
//  NoteModelFireStore.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 21/12/25.
//

import Foundation
import FirebaseFirestore
import Observation

@Observable
class NoteModelFireStore:Codable,Identifiable,Hashable{

    let id: String
    var title: String
    var summary: String
    var transcription: String
    var actionItems: [String]
    let createdAt: Timestamp

    init(
        id: String,
        title: String,
        summary: String,
        transcription: String,
        actionItems: [String],
        createdAt: Timestamp
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.transcription = transcription
        self.actionItems = actionItems
        self.createdAt = createdAt
    }
    static func == (lhs: NoteModelFireStore, rhs: NoteModelFireStore) -> Bool {
        return lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

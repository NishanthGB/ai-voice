//
//  NoteItemCard.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 22/12/25.
//

import SwiftUI
import FirebaseCore
struct NoteItemCard: View {
    @Environment(\.colorScheme) var colorScheme
    var note: NoteModelFireStore
    var body: some View {
        VStack(alignment: .leading,spacing:5){
            Text(note.title)
                .font(.system(size: 15))
//                .foregroundStyle(.primary)
                .foregroundStyle(colorScheme == .dark ? .white : .black)
                .fontWeight(.semibold)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Text(note.transcription)
                .font(.system(size: 15))
//                .foregroundStyle(.primary)
                .foregroundStyle(colorScheme == .dark ? .white : .gray)
//                .fontWeight(.bold)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
           
            Text(
                formatTimestamp(note.createdAt, format: "dd MMM yyyy")
            )
            .font(.system(size: 12))
            .foregroundStyle(Color(red: 60/255, green: 60/255, blue: 67/255, opacity: 0.6)
)
            
        }
        .padding()
        .background(colorScheme == .dark ? .black : .white)
        .cornerRadius(10)
        .frame(maxHeight: .infinity, alignment: .topLeading)
    }
    func formatTimestamp(_ timestamp: Timestamp, format: String) -> String {
        let date = timestamp.dateValue()

        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current

        return formatter.string(from: date)
    }
}









//#Preview {
//    NoteItemCard()
//}


//    func formatISODate(_ isoString: String, to format: String) -> String? {
//        let isoFormatter = ISO8601DateFormatter()
//        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
//
//        guard let date = isoFormatter.date(from: isoString) else {
//            return nil
//        }
//
//        let formatter = DateFormatter()
//        formatter.dateFormat = format
//        formatter.locale = Locale(identifier: "en_US_POSIX")
//        formatter.timeZone = .current   // or UTC
//
//        return formatter.string(from: date)
//    }

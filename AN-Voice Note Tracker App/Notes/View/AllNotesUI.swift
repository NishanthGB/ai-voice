//
//  AllNotesUI.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Kumar Choubisa on 14/10/25.
//

import SwiftUI
import SwiftData
import FirebaseCore

struct AllNotesUI: View {
    @Environment(\.modelContext) var modelContext
    @Environment(\.colorScheme) var colorScheme
    let layout = [
        GridItem(.adaptive(minimum: 150)),
    ]
     @State var allNotesItem: [NoteItem] = []
    @State var userManager = UserManager.shared
    @Query var allNotes: [Notes]

    func formatTimestamp(_ timestamp: Timestamp, format: String) -> String {
        let date = timestamp.dateValue()

        let formatter = DateFormatter()
        formatter.dateFormat = format
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current

        return formatter.string(from: date)
    }


@State private var path = NavigationPath()
    var body: some View {
        NavigationStack(path: $path){
            VStack(spacing:0){
                HeaderComponent(title: "Notes")
                    .padding(.bottom,8)
                    ScrollView(showsIndicators: false){
                        if !userManager.notes.isEmpty{
                            LazyVGrid(columns: layout, spacing: 5) {
                                ForEach(userManager.notes) { note in
                                    NavigationLink(value: note){
                                        NoteItemCard(note:note)
                                    }
                                }
                            }
                            .padding(10)
//                            .background(Color(UIColor.systemGroupedBackground))
                            .background(colorScheme == .dark ? Color(red: 28/255.0, green: 28/255.0, blue: 30/255.0)
 : Color(UIColor.systemGroupedBackground))
//                            .padding(.horizontal)
                        }else{
                            EmptyNoteView()
                        }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                
            }
            .onAppear {
               userManager.fetchNotes()
           }
            .navigationDestination(for: NoteModelFireStore.self){ selection in
                NotesDetailView(noteItem: selection,path: $path)
            }
            .padding(.vertical)
            //            .navigationDestination(for: NoteItem.self){ selection in
            //                NotesDetailView(noteItem: selection,path: $path)
            //            }
//            .background(Color(UIColor.systemGroupedBackground))
//            .navigationBarHidden(true)
//            .task{
//                print("AllNotesUI called")
//                do{
//                 allNotesItem = try await AIServiceHelper.shared.getNotes(userId: "tester")
//                    print(" 78 allNotesItem: \(allNotesItem)")
//                }catch{
//                    
//                }
//                
//            }
            
        }
    }
}

//#Preview {
//    AllNotesUI()
//}


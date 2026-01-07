//
//  UserManager.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 19/12/25.
//

import FirebaseAuth
import FirebaseFirestore
import UIKit
//UserManager creates and manages a unique user identity per device, stores it securely in Keychain, authenticates that user with Firebase, and ensures a user record exists in Firestore — all without login/signup.
@Observable
 class UserManager { //One responsibility: User identity & Firebase sync

    static let shared = UserManager()
    var notes: [NoteModelFireStore] = []
    private let keychainKey = "firebase_user_id" //This is the label used to store/retrieve the user ID from Keychain
    private let db = Firestore.firestore() //Gives access to Firestore database.Reused across all user operations

    private(set) var userID: String? //Stores the current user’s ID in memory.private(set) → other classes can READ it, but NOT modify it

    private init() {} //Why? You must never create multiple users accidentally . Every screen should refer to the same user

    private(set) var firebaseUID: String?
    private(set) var localDeviceID: String?

    //This is called once on app launch.It answers ONE question: ➡ “Is this device already known, or is this a new user?”
//    func setupUser() {
//       // CASE 1️⃣: User EXISTS (App opened again or reinstalled)
//       if let storedID = KeychainHelper.shared.read(key: keychainKey) {
//            userID = storedID       //User keeps same Firebase data
//            /*authenticateAndFetchUser(userID: storedID) */ //Notes are restored
//           authenticateAndFetchUser()
//        } else { //CASE 2️⃣: New User (First install)
//            let newID = generateUniqueID()
//            KeychainHelper.shared.save(newID, key: keychainKey) //• Saved securely in Keychain •
//
//            userID = newID //This ID becomes permanent for that device
//            authenticateAndCreateUser()
//            /*authenticateAndCreateUser(userID: newID)*/  //New Firebase user created ➡ Empty notes ready
//        }
//    }
    func setupUser() {
        if let storedID = KeychainHelper.shared.read(key: keychainKey) {
            localDeviceID = storedID
        } else {
            let newID = generateUniqueID()
            KeychainHelper.shared.save(newID, key: keychainKey)
            localDeviceID = newID
        }

        authenticateUser()
    }
    private func authenticateUser() {
        Auth.auth().signInAnonymously { [weak self] authResult, error in
            if let error = error {
                print("❌ Auth error:", error)
                return
            }

            guard let uid = authResult?.user.uid else { return }
            self?.firebaseUID = uid
            self?.fetchOrCreateUser(uid: uid)
        }
    }
    private func fetchOrCreateUser(uid: String) {
        db.collection("users").document(uid).getDocument { [weak self] snapshot, _ in
            if snapshot?.exists == true {
                print("✅ User exists")
            } else {
                self?.createUser(uid: uid)
            }
        }
    }
    private func createUser(uid: String) {
        let data: [String: Any] = [
            "user_id": uid,
            "local_device_id": localDeviceID ?? "",
            "platform": "iOS",
            "created_at": Timestamp()
        ]

        db.collection("users").document(uid).setData(data)
        print("✅ ✅ ✅ ✅ ✅ ✅ Create User Successfully")
    }

     //HOW UNIQUE ID IS GENERATED
    private func generateUniqueID() -> String {
        UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        
        //Why this approach?
      //  identifierForVendor → stable per app vendor • Fallback to UUID → guaranteed uniqueness
    }

    // MARK: - Firebase Auth
    
//FIREBASE AUTH (WHY ANONYMOUS) //Why anonymous auth? • No login UI • No email/password • Firebase still needs authentication to allow DB access. Firebase internally assigns: auth.uid = "firebase_generated_uid"
    //This is different from your Keychain userID.
    
//    private func authenticateAndFetchUser(userID: String) {
//        Auth.auth().signInAnonymously { [weak self] _, error in //Authenticate anonymously .Check if user document exists
//            if error != nil { return }
//           
//            self?.fetchUser(userID: userID) //Fetch or create user data
//        }
//    }
    private func authenticateAndFetchUser() {
        Auth.auth().signInAnonymously { [weak self] authResult, error in
            if let error = error {
                print("❌ Sign-in error:", error)
                return
            }

            guard let uid = authResult?.user.uid else { return }
            self?.fetchUser(userID: uid)
        }
    }

//    private func authenticateAndCreateUser(userID: String) {
//        Auth.auth().signInAnonymously { [weak self] _, error in
//            if error != nil { return }
//            self?.createUser(userID: userID)
//        }
//    }
    private func authenticateAndCreateUser() {
        Auth.auth().signInAnonymously { [weak self] authResult, error in
            if let error = error {
                print("Sign-in error:", error)
                return
            }

            guard let uid = authResult?.user.uid else { return }
            self?.createUser(userID: uid)
        }
    }

    // MARK: - Firestore User

//    private func fetchUser(userID: String) {
//        db.collection("users").document(userID).getDocument { snapshot, _ in //FETCH USER FROM FIRESTORE
//            if snapshot?.exists == true { //If found:  ➡ Notes can be loaded
//                print("✅ User fetched")
//            } else { //IF USER DOES NOT EXIST
//                
//                self.createUser(userID: userID)
//                
////                • Firebase auth success
////                • User document missing
////                • Happens after DB reset or new install
////                So you recreate it.
//                
//            }
//        }
//    }
    private func fetchUser(userID: String) {
        db.collection("users").document(userID).getDocument { [weak self] snapshot, error in
            if let error = error {
                print("❌ Error fetching user:", error)
                return
            }

            if snapshot?.exists == true {
                print("✅ User fetched successfully")
            } else {
                self?.createUser(userID: userID)
            }
        }
    }

    private func createUser(userID: String) {
        let data: [String: Any] = [
            "user_id": userID,       // same as Firebase UID
            "created_at": Timestamp(),
            "platform": "iOS"
        ]

        db.collection("users").document(userID).setData(data) { error in
            if let error = error {
                print("❌ Error creating user:", error)
            } else {
                print("✅ User created successfully")
            }
        }
    }
}

extension UserManager {
    
//Save Note to Firestore
//    func saveNote(
//        title: String,
//        summary: String,
//        transcription: String,
//        actionItems: [String]
//    ) {
//        print("106 userManager SaveNote function is calling")
//        guard let userID = userID else { return }
//
//        let noteID = UUID().uuidString
//
//        let data: [String: Any] = [
//            "title": title,
//            "summary": summary,
//            "transcription": transcription,
//            "action_items": actionItems,
//            "created_at": Timestamp()
//        ]
//
//        db.collection("users")
//            .document(userID)
//            .collection("notes")
//            .document(noteID)
//            .setData(data) { error in
//                      if let error = error {
//                          print("125 ❌ Error saving note: \(error)")
//                      } else {
//                          print("127 ✅ Note saved successfully")
//                      }
//                  }
//    }
    func saveNote(
        title: String,
        summary: String,
        transcription: String,
        actionItems: [String]
    ) {
        guard let uid = firebaseUID else { return }

        let noteID = UUID().uuidString

        let data: [String: Any] = [
            "title": title,
            "summary": summary,
            "transcription": transcription,
            "action_items": actionItems,
            "created_at": Timestamp()
        ]

        db.collection("users")
            .document(uid)   // ✅ Firebase UID ONLY
            .collection("notes")
            .document(noteID)
            .setData(data)
    }

    //fetchNotes from FireStore
//    func fetchNotes(completion: @escaping ([NoteModelFireStore]) -> Void) {
//           guard let userID = userID else {
//               completion([])
//               return
//           }
//
//           db.collection("users")
//               .document(userID)
//               .collection("notes")
//               .order(by: "created_at", descending: true)
//               .getDocuments { snapshot, _ in
//
//                   let notes = snapshot?.documents.map { doc in
//                       let data = doc.data()
//
//                       return NoteModelFireStore(
//                           id: doc.documentID,
//                           title: data["title"] as? String ?? "",
//                           summary: data["summary"] as? String ?? "",
//                           transcription: data["transcription"] as? String ?? "",
//                           actionItems: data["action_items"] as? [String] ?? [],
//                           createdAt: data["created_at"] as? Timestamp ?? Timestamp()
//                       )
//                   } ?? []
//
//                   completion(notes as! [NoteModelFireStore])
//               }
//       }
    
    func fetchNotes() {
        guard let uid = firebaseUID else {
            print("❌ Firebase UID missing")
            return
        }

        db.collection("users")
            .document(uid)
            .collection("notes")
            .order(by: "created_at", descending: true)
            .getDocuments { [weak self] snapshot, error in

                if let error = error {
                    print("❌ Error fetching notes:", error)
                    return
                }

                self?.notes = snapshot?.documents.map { doc in
                    let data = doc.data()

                    return NoteModelFireStore(
                        id: doc.documentID,
                        title: data["title"] as? String ?? "",
                        summary: data["summary"] as? String ?? "",
                        transcription: data["transcription"] as? String ?? "",
                        actionItems: data["action_items"] as? [String] ?? [],
                        createdAt: data["created_at"] as? Timestamp ?? Timestamp()
                    )
                } ?? []
            }
    }
//delete note
    func deleteNote(_ note: NoteModelFireStore) {
        guard let uid = firebaseUID else { return }

        // 🔥 Update UI instantly
        notes.removeAll { $0.id == note.id }

        db.collection("users")
            .document(uid)
            .collection("notes")
            .document(note.id)
            .delete { error in
                if let error = error {
                    print("❌ Error deleting note:", error)
                }
            }
    }

    
    //Update title
    func updateNoteTitle(_ note: NoteModelFireStore) {
          guard let userID = userID else { return }

          db.collection("users")
              .document(userID)
              .collection("notes")
              .document(note.id)
              .updateData([
                  "title": note.title
              ])
      }
    
    //Update Last Active
    func updateLastActive() {
           guard let userID = userID else { return }

           db.collection("users")
               .document(userID)
               .setData(
                   ["last_active": Timestamp()],
                   merge: true
               )
       }
}

















//WHY YOU NEED THIS CODE (BIG PICTURE)
//Your app:
//• Has no login screen
//• Still needs to store notes per user
//• Must restore data after reinstall
//• Must sync data to Firebase
//So you need:
//➡ A persistent unique user ID
//➡ A Firebase-authenticated session
//➡ A user document in Firestore


//REAL APP FLOW EXAMPLE
//1️⃣ User installs app
//2️⃣ setupUser() runs
//3️⃣ Keychain empty → new ID
//4️⃣ Firebase anonymous auth
//5️⃣ Firestore user created
//6️⃣ User records notes
//Next time:
//1️⃣ App reinstalled
//2️⃣ Keychain still has ID
//3️⃣ Same user loaded
//4️⃣ Notes restored

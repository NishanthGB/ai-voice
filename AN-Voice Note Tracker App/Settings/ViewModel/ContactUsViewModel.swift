//
//  ContactUsViewModel.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 17/11/25.
//

import Foundation
import SwiftUI
struct ContactUsResponse: Codable{
    let message: String
    let contactId: String
}
extension SettingView{
    @Observable
    class ContactUsViewModel: Codable{
        enum CodingKeys: String, CodingKey{
            case _email = "email"
            case _carbonCopy = "carbonCopy"
            case _subject = "subject"
            case _description = "description"
            case _message = "message"
            case _userId = "userId"
        }
        var email = "support@inventoone.com"
        var carbonCopy = "user@gmail.com"
        var subject = "New Age Currency App Report"
        var description = " "
        var message = ""
        var responseMessage = ""
        var userId = "tester"
        var showAlert = false
        func ContactUs() async {
            let body = ["email":email, "carbonCopy": carbonCopy, "subject": subject, "description": description,message: "i need support", "userId": userId]
//            let body = ["name": "User Name", "email": "user@example.com","message": "Support message or feedback..."]
            guard let encoded = try? JSONEncoder().encode(body) else {
                print("Failed to encode order")
                return
            }
            let url = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app/contact")!
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")
           
            request.httpBody = encoded
            
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                print("45 data:\(String(data: data,encoding: .utf8) ?? "")")
                let decoded = try JSONDecoder().decode(ContactUsResponse.self, from: data)
                responseMessage = decoded.message
                if !responseMessage.isEmpty {
                    withAnimation{
                        showAlert = true
                    }
                }
                print("46 response: \(response)")
                // handle the result
            } catch {
                print("Checkout failed: \(error.localizedDescription)")
            }
        }
    }
}

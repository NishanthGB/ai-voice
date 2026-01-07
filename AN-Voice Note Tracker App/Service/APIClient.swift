//
//  APIClient.swift
//  AN-Voice Note Tracker App
//
//  Lightweight Swift async/await API client for the backend.
//  Drop this file into the project's Home/ViewModel folder and call
//  APIClient.shared from your view models or AIService.
//

import Foundation

struct DetailedError: LocalizedError {
    var message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}


final class APIClient {
    private struct SaveNoteRequest: Encodable {
        let title: String
        let transcript: String
        let summary: String
        let action_items: [String]
        let userId: String
    }

    static let shared = APIClient()
    var summaryResponse: SummaryResponse?
    private let baseURL: URL
    private let apiKey: String
    var title = ""
    var summary = ""
    var action_items = [String]()
    init(baseURLString: String? = nil, apiKey: String? = nil) {
        // Read from Info.plist (recommended)
        let bundleBase = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String
        print("bundleBase:", bundleBase ?? "nil")

        let bundleKey = Bundle.main.object(forInfoDictionaryKey: "API_KEY") as? String
        print("bundleKey:", bundleKey ?? "nil")

        // Determine final base URL string
        let finalBaseURLString = baseURLString ?? bundleBase ?? "http://localhost:5000"

        // Convert to URL safely
        self.baseURL = URL(string: finalBaseURLString) ?? URL(string: "http://localhost:5000")!

        // Determine final API key
        self.apiKey = apiKey ?? bundleKey ?? "test_api_key_123"
    }


    private func makeRequest(path: String) -> URLRequest {
        var req = URLRequest(url: baseURL.appendingPathComponent(path))
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        if baseURL.host?.contains("ngrok") == true {
            // Required only when tunnelling through ngrok's free endpoints.
            req.setValue("1", forHTTPHeaderField: "ngrok-skip-browser-warning")
        }
        return req
    }

    // Upload audio file (multipart/form-data). Returns transcript string.
    func uploadAudio(fileUrl: URL) async throws -> String {
      
            print("🎧 uploadAudio called")
        guard let url = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app/upload")
        else {
            throw DetailedError("Invalid URL")
        }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            
            let boundary = UUID().uuidString
            req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")
     if baseURL.host?.contains("ngrok") == true {
                // Required only when tunnelling through ngrok's free endpoints.
                req.setValue("1", forHTTPHeaderField: "ngrok-skip-browser-warning")
            }
            // ✅ Build multipart body
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"audio\"; filename=\"recording.m4a\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/m4a\r\n\r\n".data(using: .utf8)!)
        body.append(try Data(contentsOf: fileUrl))
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        req.httpBody = body
           
            
            let (data, response) = try await URLSession.shared.data(for: req)
            
            print("📩 Response: \(response)")
            print("📦 Data: \(String(data: data, encoding: .utf8) ?? "")")
            
            try validateResponse(response, data: data)
            
            let decoded = try JSONDecoder().decode(TranscriptResponse.self, from: data)
            print("✅ Decoded transcript: \(decoded.transcript)")
            
            return decoded.transcript
        }
        
//    func generateSummary(for transcript: String) async -> SummaryResponse {
//        print("------117 transcript in generateSummary: \(transcript)")
////        var req = makeRequest(path: "summary")
//        guard let stringUrl = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app/summary") else{
//            print("Invalid URL")
//            return SummaryResponse(title: "title is invalid", summary: "", action_items: [""])
//        }
//        var req = URLRequest(url: stringUrl)
//        req.httpMethod = "POST"
//        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
//        req.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")
//        if baseURL.host?.contains("ngrok") == true {
//            // Required only when tunnelling through ngrok's free endpoints.
//            req.setValue("1", forHTTPHeaderField: "ngrok-skip-browser-warning")
//        }
//        if let encoded = try? JSONEncoder().encode(["transcript": transcript]){
//            req.httpBody = encoded
//        }
//       
//
//        do{
//            let (data, resp) = try await URLSession.shared.data(for: req)
//            print("response 135: \(resp)")
//            print("124 data: \((String(data: data,encoding: .utf8)) ?? "")")
//            
//            if let httpResponse = resp as? HTTPURLResponse, httpResponse.statusCode == 200 {
//                do{
//                   summaryResponse =  try JSONDecoder().decode(SummaryResponse.self, from: data)
//                }catch DecodingError.keyNotFound(let key, let context) {
//                    fatalError("Failed to decode \(data) from bundle due to missing key '\(key.stringValue)' – \(context.debugDescription)")
//                } catch DecodingError.typeMismatch(_, let context) {
//                    fatalError("Failed to decode \(data) from bundle due to type mismatch – \(context.debugDescription)")
//                } catch DecodingError.valueNotFound(let type, let context) {
//                    fatalError("Failed to decode \(data) from bundle due to missing \(type) value – \(context.debugDescription)")
//                } catch DecodingError.dataCorrupted(_) {
//                    fatalError("Failed to decode \(data) from bundle because it appears to be invalid JSON.")
//                } catch {
//                    fatalError("Failed to decode \(data) from bundle: \(error.localizedDescription)")
//                }
//            }
//        }catch{
//            print("Error: \(error.localizedDescription)")
//        }
//       return summaryResponse ?? SummaryResponse(title: "You are facing some issue", summary: "wait", action_items: [""])
////        try validateResponse(resp, data: data)
//}
    
    func generateSummary(for transcript: String) async throws -> SummaryResponse {
       print(" 140 generateSummary called:\(transcript)")
           guard let url = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app/summary")
           else {
               throw DetailedError("Invalid URL")
           }

           var req = URLRequest(url: url)
           req.httpMethod = "POST"
           req.setValue("application/json", forHTTPHeaderField: "Content-Type")
           req.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")
        if baseURL.host?.contains("ngrok") == true {
                   // Required only when tunnelling through ngrok's free endpoints.
                   req.setValue("1", forHTTPHeaderField: "ngrok-skip-browser-warning")
               }
           req.httpBody = try JSONEncoder().encode(["transcript": transcript])

           do {
               print("157 do block called")
               let (data, response) = try await URLSession.shared.data(for: req)
               print("159 data and response received \(String(data:data,encoding: .utf8) ?? "")")
               guard let http = response as? HTTPURLResponse else {
                   throw DetailedError("Invalid server response")
               }

               guard http.statusCode == 200 else {
                   let serverMessage = String(data: data, encoding: .utf8) ?? "No server message"
                   throw DetailedError("Server error \(http.statusCode): \(serverMessage)")
               }

               do {
                   print("170 called decoding json")
                   return try JSONDecoder().decode(SummaryResponse.self, from: data)
               } catch {
                   throw DetailedError("Decoding error: \(error.localizedDescription)")
               }

           } catch {
               throw DetailedError("Network error: \(error.localizedDescription)")
           }
       }
    func saveNote(title: String, transcript: String, summary: String,actionItems: [String] ,userId: String) async throws -> SaveNoteResponse {
//        var req = makeRequest(path: "save-note")
        print("145 SaveNote is called")
        print("197 😈😈😈: actionItems - \(actionItems)")
        guard let stringUrl = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app/save-note") else{
            print("Invalid URL")
            return SaveNoteResponse(message: "Invalid URL")
        }
        var req = URLRequest(url: stringUrl)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")
        if baseURL.host?.contains("ngrok") == true {
            // Required only when tunnelling through ngrok's free endpoints.
            req.setValue("1", forHTTPHeaderField: "ngrok-skip-browser-warning")
        }
        let body = SaveNoteRequest(title: title, transcript: transcript, summary: summary, action_items: actionItems, userId: userId)
        req.httpBody = try JSONEncoder().encode(body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        print("162: response: \(resp)")
        print("163: data \(String(data:data,encoding: .utf8) ?? "")")
        try validateResponse(resp, data: data)
        return try JSONDecoder().decode(SaveNoteResponse.self, from: data)
    }

    func getNotes(userId: String) async throws -> [NoteItem] {
        print("169 getNotes Called")
       let baseURL = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app")!
        var components = URLComponents(url: baseURL.appendingPathComponent("notes"), resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "userId", value: userId)]
        var req = URLRequest(url: components.url!)
        req.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")
        if baseURL.host?.contains("ngrok") == true {
            // Required only when tunnelling through ngrok's free endpoints.
            req.setValue("1", forHTTPHeaderField: "ngrok-skip-browser-warning")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        print("231 resp: \(resp)")
        print("232 data: \(String(data:data,encoding: .utf8) ?? "")")
        try validateResponse(resp, data: data)
        print("234: \(try JSONDecoder().decode([NoteItem].self, from: data))")
        return try JSONDecoder().decode([NoteItem].self, from: data)
    }
    // delete note
    func deleteNote(noteId: String) async throws -> Bool {
        print("187 deleteNote called")
        guard let url = URL(string: "https://ai-voice-note-backend-965903915503.us-central1.run.app/note/\(noteId)") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("/63HNY9eKaNXBwZQ0q/3WEmeEXl0r9C3Oj3tsK656c4=", forHTTPHeaderField: "x-api-key")

        let (_, response) = try await URLSession.shared.data(for: request)
        print("197 response: \(response)")
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        if httpResponse.statusCode == 200 {
            return true    // Note deleted successfully
        } else {
            return false   // No-op or error (Firestore no-op cases return 200/204)
        }
    }

    private func validateResponse(_ response: URLResponse, data: Data) throws {
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            // Attempt to decode error body
            if let errObj = try? JSONDecoder().decode([String: String].self, from: data), let msg = errObj["error"] ?? errObj["message"] {
                throw NSError(domain: "APIError", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: msg])
            }
            throw NSError(domain: "APIError", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode)"])
        }
    }
}

extension Data {
    mutating func append(_ string: String) {
        if let data = string.data(using: .utf8) {
            append(data)
        }
    }
}








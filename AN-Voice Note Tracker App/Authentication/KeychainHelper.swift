//
//  KeychainHelper.swift
//  AN-Voice Note Tracker App
//
//  Created by Aditya Choubisa on 19/12/25.
//

import Foundation
import Security  //Apple’s Keychain APIs
//This class securely saves and reads small data (like user ID) from the iOS Keychain, which:
//• survives app reinstall
//• is encrypted by iOS
//• is safer than UserDefaults
final class KeychainHelper {

    static let shared = KeychainHelper() //only one instance in entire app
    private init() {} //prevents creating new objects - You don’t want multiple Keychain handlers fighting each other.

    func save(_ value: String, key: String) {  //Saves a String into Keychain , key → identifier (example: "firebase_user_id")
        let data = value.data(using: .utf8)! //Keychain only stores Data, not String So we convert String → Data.

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,  //store as password-type item
            kSecAttrAccount as String: key, //unique key name
            kSecValueData as String: data //actual stored data
        ]
        //Keychain does NOT overwrite automatically.So we delete existing value first.Without this: save may fail.duplicate entries may occur
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil) //Adds the new item securely to Keychain.Encrypted and managed by iOS
    }

    
  //  Reads value for a given key.Returns String? (nil if not found)
    func read(key: String) -> String? {
        
   //     This says: Look for generic password • With this key • Return the stored data • Only return one result
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

// SecItemCopyMatching → search Keychain • status → success or failure • item → contains the stored data if found
        var item: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

      //  Key exists ✔ Data is valid ✔ Data can convert back to String If anything fails → return nil
        guard status == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value //Returns the original String saved earlier.
    }
}


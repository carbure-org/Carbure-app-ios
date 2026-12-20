//
//  String.swift
//  carbure
//
//  Created by Ludovic Toinel on 26/11/2023.
//

import Foundation

extension String {
    
    /**
     * Return the capitalized sentence.
     */
    
    var capitalizedSentence: String {
        
        let firstLetter = self.prefix(1).capitalized
        let remainingLetters = self.dropFirst().lowercased()
        return firstLetter + remainingLetters
    }
}

// MARK: - Lenient Decoding

extension KeyedDecodingContainer {

    /// A text field that the server may send as a string, a number (numeric-looking texts
    /// are turned into JSON numbers) or null.
    func decodeLenientString(forKey key: Key, default fallback: String = "") -> String {
        if let text = try? decodeIfPresent(String.self, forKey: key) { return text }
        if let integer = try? decodeIfPresent(Int.self, forKey: key) { return String(integer) }
        if let number = try? decodeIfPresent(Double.self, forKey: key) { return String(number) }
        return fallback
    }
}

extension KeyedDecodingContainer {

    /// A whole number sent as a number or as a text, `nil` when absent or not one.
    func decodeLenientInt(forKey key: Key) -> Int? {
        if let integer = try? decodeIfPresent(Int.self, forKey: key) { return integer }
        return (try? decodeIfPresent(String.self, forKey: key)).flatMap { $0.flatMap { Int($0) } }
    }

    /// A number sent as a number or as a text, `nil` when absent or not one.
    func decodeLenientDouble(forKey key: Key) -> Double? {
        if let number = try? decodeIfPresent(Double.self, forKey: key) { return number }
        return (try? decodeIfPresent(String.self, forKey: key)).flatMap { $0.flatMap { Double($0) } }
    }

    /// A flag sent as a boolean, a number (0 or 1) or a text, `nil` when absent.
    func decodeLenientBool(forKey key: Key) -> Bool? {
        if let flag = try? decodeIfPresent(Bool.self, forKey: key) { return flag }
        if let number = decodeLenientInt(forKey: key) { return number != 0 }
        return (try? decodeIfPresent(String.self, forKey: key)).flatMap { $0.map { $0 == "true" } }
    }

    /// An optional text, `nil` when absent, null or not a text.
    func decodeOptionalString(forKey key: Key) -> String? {
        (try? decodeIfPresent(String.self, forKey: key)) ?? nil
    }
}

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

//
//  String.swift
//  carbure
//
//  Created by Ludovic Toinel on 26/11/2023.
//

import Foundation

extension String {
    var capitalizedSentence: String {
        
        let firstLetter = self.prefix(1).capitalized
        let remainingLetters = self.dropFirst().lowercased()
        return firstLetter + remainingLetters
    }
}

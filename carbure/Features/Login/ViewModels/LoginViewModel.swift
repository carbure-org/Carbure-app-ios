//
//  LoginViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 09/12/2023.
//

import Foundation

class LoginViewModel: ObservableObject {

    @Published var username: String = ""
    @Published var password: String = ""
    @Published var server: String = "Production"

    func login() {
        

    }
}

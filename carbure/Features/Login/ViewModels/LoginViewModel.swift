//
//  LoginViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 09/12/2023.
//

import Foundation

/// ViewModel gérant l'état du formulaire de connexion.
///
/// Responsibilities:
/// - Valider les champs username/password.
/// - Lancer la requête d'authentification et stocker le token.
/// - Exposer les états pour la vue (erreur, loading).
class LoginViewModel: ObservableObject {

    @Published var username: String = ""
    @Published var password: String = ""
    @Published var server: String = "Production"

    func login() {
        

    }
}

// filepath: /Users/ltoinel/Documents/Perso/Carbure/carbure/carbure/Features/Transaction/ViewModels/TransactionViewModel.swift
//  TransactionViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI
@preconcurrency import Combine

@MainActor
/// ViewModel gérant les transactions et leur filtrage pour la vue `TransactionView`.
///
/// Responsibilities:
/// - Charger les transactions depuis le `CarbureDataManager`.
/// - Fournir des vues filtrées (par catégorie et par statut "pointed").
/// - Exposer des actions asynchrones (pointer une transaction, changer sa catégorie).
final class TransactionViewModel: ObservableObject {
    // MARK: - Dependencies

    /// ViewModel des catégories utilisé pour résoudre les relations de catégories.
    private let categoryViewModel = CategoryViewModel()

    /// Gestionnaire de données : le singleton dans l'app, un autre dans les tests.
    /// Contient l'accès à la liste des transactions et aux opérations réseau/locales.
    private let dataManager: CarbureDataManager

    // MARK: - Combine
    /// Holds Combine subscriptions used to observe the shared data manager.
    private var cancellables = Set<AnyCancellable>()

    /// Subscribe to the shared data manager updates and forward them so SwiftUI views
    /// observing this ViewModel get refreshed when `CarbureDataManager.transactions` changes.
    init(dataManager: CarbureDataManager = .shared) {
        self.dataManager = dataManager
        dataManager.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }

    deinit {
        cancellables.forEach { $0.cancel() }
        cancellables.removeAll()
    }

    // MARK: - Published State (observable par la vue)

    /// Si `true`, n'affiche que les transactions non pointées.
    @Published var filterPointed: Bool = false

    /// Identifiant de la catégorie actuellement filtrée (-1 signifie "toutes les catégories").
    @Published var selectedCategoryId: Int = -1

    /// Transaction actuellement sélectionnée (détail). Peut être `nil`.
    @Published var selectedTransaction: Transaction?

    /// Indique si une opération de chargement est en cours.
    @Published private(set) var isLoading = false

    /// Dernière erreur constatée par le ViewModel (le cas échéant).
    @Published private(set) var error: Error?

    // MARK: - Read-only / Computed properties

    /// Toutes les transactions retournées par le `CarbureDataManager`.
    var transactions: [Transaction] { dataManager.transactions }

    /// Transactions filtrées selon `filterPointed` et `selectedCategoryId`.
    ///
    /// Règles applicables:
    /// - Si `filterPointed == true`, on exclut les transactions pointées.
    /// - Si `selectedCategoryId == -1`, aucune filtration par catégorie n'est appliquée.
    /// - Sinon, on inclut les transactions dont la catégorie est la catégorie sélectionnée
    ///   ou dont la catégorie appartient à une sous-catégorie de la catégorie sélectionnée.
    var filteredTransactions: [Transaction] {
        transactions.filter { tx in
            let pointedOK = !filterPointed || !tx.isPointed
            if selectedCategoryId == -1 { return pointedOK }
            if tx.category == selectedCategoryId { return pointedOK }
            let cat = categoryViewModel.category(for: tx.category)
            return pointedOK && cat.parent_category == selectedCategoryId
        }
    }

    /// Nombre de transactions dans la vue filtrée.
    var transactionCount: Int { filteredTransactions.count }

    /// Nombre de transactions du mois affiché par l'onglet Transactions : seul le filtre
    /// des non pointées s'applique. `selectedCategoryId` est aussi fixé par le détail
    /// d'un budget, et ne doit pas changer le compte de l'onglet.
    var monthTransactionCount: Int {
        transactions.filter { !filterPointed || !$0.isPointed }.count
    }

    /// Somme totale des montants de toutes les transactions (peut être negative).
    var totalAmount: Double { transactions.reduce(0) { $0 + $1.amount } }

    /// Transactions à débit (montant < 0).
    var debitTransactions: [Transaction] { transactions.filter { $0.amount < 0 } }

    /// Transactions à crédit (montant >= 0).
    var creditTransactions: [Transaction] { transactions.filter { $0.amount >= 0 } }

    // MARK: - Actions / Async operations

    /// Charge les transactions pour un mois donné (date fournie).
    ///
    /// - Parameter date: Date servant de référence pour la requête (par défaut `Date()`).
    ///
    /// Cette méthode met à jour `isLoading` pendant l'opération et délègue le travail
    /// au `CarbureDataManager`. Les erreurs éventuelles sont gérées par le `dataManager`
    /// et peuvent être exposées via la propriété `error` si le manager le supporte.
    func loadTransactions(for date: Date = Date()) async {
        isLoading = true
        error = nil
        await dataManager.loadTransactions(for: date)
        error = dataManager.error
        isLoading = false
    }

    /// Marque une transaction comme pointée (ou effectue l'opération serveur correspondante).
    ///
    /// - Parameter transaction: Transaction à pointer.
    ///
    /// Après l'appel au `CarbureDataManager`, la sélection en cours est rafraîchie
    /// si elle correspond à la transaction modifiée.
    func pointTransaction(_ transaction: Transaction) async {
        await dataManager.pointTransaction(transaction)
        refreshSelectionIfNeeded(id: transaction.id)
    }

    /// Met à jour la catégorie d'une transaction via le `CarbureDataManager`.
    ///
    /// - Parameters:
    ///   - transaction: La transaction à mettre à jour.
    ///   - categoryId: L'identifiant de la catégorie cible.
    ///
    /// Rappelle `refreshSelectionIfNeeded` pour synchroniser la sélection détaillée
    /// si nécessaire.
    func updateCategory(for transaction: Transaction, categoryId: Int) async {
        await dataManager.updateTransactionCategory(transaction, categoryId: categoryId)
        refreshSelectionIfNeeded(id: transaction.id)
    }

    /// Rafraîchit `selectedTransaction` si l'identifiant correspond à la transaction modifiée.
    ///
    /// - Parameter id: Identifiant de la transaction modifiée.
    private func refreshSelectionIfNeeded(id: Int) {
        if let sel = selectedTransaction, sel.id == id {
            selectedTransaction = dataManager.transactions.first(where: { $0.id == id })
        }
    }

    // MARK: - Formatting helpers

    /// Formatte le montant d'une transaction en chaîne lisible pour l'UI.
    ///
    /// - Parameter transaction: La transaction à afficher.
    /// - Returns: Chaîne formatée selon la locale (ex: "12,34 €").
    func formattedAmount(for transaction: Transaction) -> String {
        AmountFormatter.currency(abs(transaction.amount))
    }

    /// Retourne la date formatée telle que fournie par le serveur (pass-through).
    ///
    /// - Parameter transaction: La transaction contenant la date.
    /// - Returns: Chaîne représentant la date (déjà formatée côté backend).
    func formattedDate(for transaction: Transaction) -> String { transaction.date }
}

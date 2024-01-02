//
//  SplashScreenView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//
import SwiftUI

struct SplashScreenView: View {
    
    @State private var loaded : Int = 0
    @State private var size = 0.8
    @State private var opacity = 0.5
    
    @State private var transactions: [Transaction] = Array()
    @State private var budgets: [Budget] = Array()
    @State private var insights: [Insight] = Array()
    
    // Customise your SplashScreen here
    var body: some View {

        if loaded >= 5 {
            MainView(transactions: $transactions, budgets: $budgets, insights: $insights, pointedFilter: false)
            
        } else {
            VStack {
                VStack {
                    
                    Spacer()
                    
                    // We show the default icon image
                    Image(uiImage: UIImage(named: AppData.icon())!)
                        .resizable()
                        .frame(width: 120,height: 120)
                    
                    // The Name of the app
                    Text("Carbure")
                        .font(Font.custom("Futura Bold", size: 35))
                        .padding(10)
                    
                    // The current Bundle version
                    Text("Version v\(AppData.version())")
                        .font(Font.custom("Futura Medium", size: 18))
                        .padding(5)
                    
                    // Loader
                    ProgressView()
                          .progressViewStyle(CircularProgressViewStyle(tint: .white))
                          .scaleEffect(1.4, anchor: .center)
                          .padding(40)
                    
                    Spacer()
                    
                    // Messages
                    Text("Made with 💖 by Ludo & Sterenn")
                        .font(Font.custom("Futura Medium", size: 14))
                        .padding(5)
                    
                    // Build version
                    Text("Build \(AppData.buildVersion())")
                        .font(Font.custom("Futura Medium Italic", size: 12))
    
                }
                .scaleEffect(size)
                .opacity(opacity)
                .onAppear {
                    withAnimation(.easeIn(duration: 1.2)) {
                        self.size = 0.9
                        self.opacity = 1.00
                    }
                }
                .frame(
                      maxWidth: .infinity,
                      maxHeight: .infinity
                )
            }
            .background(Color.pink)
            .foregroundColor(Color.white)
            .onAppear {
                loadData()
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                               withAnimation {
                                   self.loaded+=1
                               }
                }
            }
        }
    }
    
    /**
     * Set the transactions in the view
     */
    func setTransactions(transactions:[Transaction]){
        self.transactions = transactions
        self.loaded+=1
    }
    
    /**
     * Set the budget in the session.
     */
    func setBudgets(budgets:[Budget]){
        self.budgets = budgets
        self.loaded+=1
    }
    
    /**
     * Set the budget in the session.
     */
    func setInsights(insights:[Insight]){
        self.insights = insights
        self.loaded+=1
    }
    
    
    /**
     * Set the budget in the session.
     */
    func setCategories(categories:[Category]){
        self.loaded+=1
    }

    /**
     * Load the data from the server
     */
    func loadData(){
        CarbureServer.loadTransactions(completion: setTransactions(transactions: ))
        CarbureServer.loadBudgets(completion: setBudgets(budgets:))
        CarbureServer.loadCategories(completion: setCategories(categories:))
        CarbureServer.loadInsights(completion: setInsights(insights:))
    }
}


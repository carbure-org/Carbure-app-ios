//
//  SplashScreenView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//
import SwiftUI

struct SplashScreenView: View {
    
    @State var isActive : Bool = false
    @State private var size = 0.8
    @State private var opacity = 0.5
    
    // Customise your SplashScreen here
    var body: some View {

        if isActive {
            MainView()
        } else {
            VStack {
                VStack {
                    // We show the default icon image
                    if let image = UIImage(named: AppData.icon()) {
                        Image(uiImage: image).frame(width: /*@START_MENU_TOKEN@*/100/*@END_MENU_TOKEN@*/,height: 100)
                    }
                    
                    // The Name of the app
                    Text("Carbure")
                        .font(Font.custom("Futura Bold", size: 35))
                    
                    // The current Bundle version
                    Text("Version v\(AppData.version())")
                        .font(Font.custom("Futura Medium Italic", size: 14))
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
                Task{
                    await CarbureServer.loadPendingTransactions()
                    await CarbureServer.loadCategories()
                    await CarbureServer.loadCurrentBudget()
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    withAnimation {
                        self.isActive = true
                    }
                }
            }
        }
    }
}

struct SplashScreenView_Previews: PreviewProvider {
    static var previews: some View {
        SplashScreenView()
    }
}

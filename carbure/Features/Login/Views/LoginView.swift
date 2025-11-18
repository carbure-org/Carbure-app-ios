//
//  LoginView.swift
//  carbure
//
//  Created by Ludovic  on 09/12/2023.
//

import SwiftUI

struct LoginView: View {
    @ObservedObject var viewModel: LoginViewModel = LoginViewModel()
    
    // A pink color view with a login form
    var body: some View {
      
        VStack {
            VStack {
                
                // We show the default icon image
                Image(uiImage: UIImage(named: AppData.icon())!)
                    .resizable()
                    .frame(width: 100,height: 100)
                
                VStack {
                    
                    // Server field is Select white color
                    Picker(NSLocalizedString("Server", comment: "Server picker label"), selection: $viewModel.server) {
                        Text(NSLocalizedString("Production", comment: "Production server option")).tag("https://carbure.io")
                        Text(NSLocalizedString("Staging", comment: "Staging server option")).tag("https://staging.carbure.io")
                    }
                    
                    // Login field
                    TextField(
                        NSLocalizedString("Login", comment: "Login placeholder"),
                        text: $viewModel.username
                    )
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .padding(10)
                    .background(Color.white)
                    .cornerRadius(10)
                    
                    // Password field
                    SecureField(
                        NSLocalizedString("Password", comment: "Password placeholder"),
                        text: $viewModel.password
                    )
                    .padding(10)
                    .background(Color.white)
                    .cornerRadius(10)
                    
                }
                
                Button(
                    action: viewModel.login,
                    label: {
                        Text(NSLocalizedString("Login", comment: "Login button title"))
                            .font(.system(size: 18, weight: .bold, design: .default))
                            .frame(maxWidth: .infinity, maxHeight: 60)
                            .foregroundColor(Color.white)
                            .background(Color.white.opacity(0.1))
                            .cornerRadius(10)
                    }
                ).padding(10)
                
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .padding(20)
        }
        .background(Color.pink)
                
    }
}

#Preview {
    LoginView()
}

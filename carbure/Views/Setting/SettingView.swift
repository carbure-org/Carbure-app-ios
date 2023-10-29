//
//  SettingView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI

struct SettingView: View {
    
    var body: some View {
        
        VStack {
            
            // App Title
            Text("Settings")
                .bold()
                .font(Font.custom("Helvetica Neue", size: 30.0))
            
            Spacer()
        }
        
    }
}

#Preview {
    SettingView()
}


//
//  StartView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

struct StartView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
            VStack {
                Spacer()
                Spacer()
                Spacer()
                Image(systemName: "bag.circle.fill").resizable().frame(width: 128, height: 128).foregroundStyle(Color.brandPrimary)
                    .accessibilityHidden(true)
                Text("FakeShoppe")
                    .font(Font.raleway(52).bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("A demo shopping app\nby Abdallah Kamash")
                    .font(Font.nunitoSans(19).weight(.light))
                    .multilineTextAlignment(.center)
                Spacer()
                Spacer()
                
               
                LongButton(text: "Let's Get Started") {
                    router.push(.createAccount)
                }
       
                Button{
                    router.push(.login)
                } label: {
                    HStack(alignment: .center) {
                        Text("I already have an account")
                            .font(Font.nunitoSans(15).weight(.light)).foregroundStyle(Color.primary)
                        Image(systemName: "arrow.forward.circle.fill").resizable().frame(width: 30, height: 30).foregroundStyle(Color.brandPrimary)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.top, 20)
            }
            .padding(.horizontal)
    }
}

#Preview {
    StartView().previewEnvironment()
}

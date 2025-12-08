//
//  StartView.swift
//  FitFIt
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
                Image(systemName: "bag.circle.fill").resizable().frame(width: 128, height: 128).foregroundStyle(Color.bluePure)
                Text("FShoppe")
                    .font(Font.raleway(52).bold())
                Text("FakeApp - Made By\n Abdallah Kamash")
                    .font(Font.nunitoSans(19).weight(.light))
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
                            .font(Font.nunitoSans(15).weight(.light)).foregroundStyle(.primary)
                        Image(systemName: "arrow.forward.circle.fill").resizable().frame(width: 30, height: 30).foregroundStyle(Color.bluePure)
                    }
                }
                .padding(.top, 20)
            }
            .padding(.horizontal)
            .onAppear {
                print(authManager.currentProfile)
                ToastManager.shared.showToast(message: "Hi How Are you???", type: .info)
                ToastManager.shared.showToast(message: "Hi How Are you???", type: .info)
            }
    }
}

#Preview {
    StartView()
}

//
//  LoginView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI

struct LoginView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var router: Router
    @Environment(\.bgNamespace) private var bgNamespace
    
    @State private var email = ""
    @State private var errorText = ""

    var body: some View {
        ZStack(alignment: .top) {
            if let _ = bgNamespace {
                Color.clear.overlay(alignment: .top) {
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 300, height: 124 * 3
                    ).foregroundStyle(Color.blueIce).offset(x: -100, y: -100)
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 300, height: 124 * 3
                    ).foregroundStyle(Color.bluePure).rotationEffect(.degrees(30)).offset(
                        x: -180, y: -200)
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 300, height: 124 * 3
                    ).foregroundStyle(Color.bluePure).rotationEffect(Angle(degrees: 90)).offset(
                        x: 300, y: -50)
                    Image("island-1").renderingMode(.template).resizable().frame(
                        width: 400, height: 124 * 3
                    ).foregroundStyle(Color.blueIce).offset(x: 150, y: 300)
                }.ignoresSafeArea()
            }
            VStack(alignment: .leading) {
                Spacer()
                Text("Login").font(.raleway(50).bold())
                Text("Welcome Back!").font(.nunitoSans(19).weight(.light)).padding(.top, 10)
                RoundedTextField(fieldText: $email, hintText: "Email", errorText: $errorText).padding(.bottom)
                LongButton(text: "Next", fill: true) {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        router.push(.password)
                    }
                }
                LongButton(text: "Cancel", fill: false) {
                    dismiss()
                }
            }.padding(.horizontal)
        }
    }
}

#Preview {
    LoginView()
}

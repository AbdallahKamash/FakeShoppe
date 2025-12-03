//
//  PasswordView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI

struct PasswordView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var router: Router

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear.overlay(alignment: .top) {
                Image("island-1").renderingMode(.template).resizable().frame(
                    width: 400, height: 124 * 4
                ).foregroundStyle(Color.blueIce).offset(x: -100, y: -120)
                Image("island-1").renderingMode(.template).resizable().frame(
                    width: 300, height: 124 * 4
                ).foregroundStyle(Color.bluePure).rotationEffect(.degrees(30)).offset(
                    x: -100, y: -190)
            }.ignoresSafeArea()
            VStack(alignment: .center) {
                Spacer()
                Spacer()
                Circle().frame(width: 105, height: 105).foregroundStyle(.white).shadow(radius: 2)
                    .overlay {
                        Image("artist21").resizable().frame(width: 91, height: 91).clipShape(
                            Circle())

                    }
                Text("Hello, Ramona!!").font(.raleway(28).weight(.bold)).padding(.top, 10)
                Text("Type your password").font(.nunitoSans(19).weight(.light)).padding(.top, 10)
                HStack {
                    RoundedRectangle(cornerRadius: 10).frame(width: 49, height: 51)
                    RoundedRectangle(cornerRadius: 10).frame(width: 49, height: 51)
                    RoundedRectangle(cornerRadius: 10).frame(width: 49, height: 51)
                    RoundedRectangle(cornerRadius: 10).frame(width: 49, height: 51)
                }.foregroundStyle(Color.grayLight6)
                HStack(spacing: 16) {
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                    Circle().frame(width: 17, height: 17)
                }.foregroundStyle(Color.grayLight6)
                Button {
                    router.push(.forgotPassword)
                } label: {
                    Text("Forgot your password?").font(.nunitoSans(15).weight(.light)).padding(
                        .top, 50)
                }
                Spacer()
                Spacer()
                Spacer()
                HStack(alignment: .center) {
                    Text("Not you?  ")
                        .font(Font.nunitoSans(15).weight(.light))
                    Circle().frame(width: 30, height: 30).overlay {
                        Image(systemName: "arrow.forward").foregroundStyle(.white)
                    }
                }.padding(.top, 20)
            }.padding(.horizontal)
        }
    }
}

#Preview {
    PasswordView()
}

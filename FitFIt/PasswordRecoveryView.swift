//
//  PasswordRecoveryView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI

struct PasswordRecoveryView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var router: Router
    
    var body: some View {
        ZStack(alignment: .top) {
            Color.clear.overlay(alignment: .top) {
                Image("island-1").renderingMode(.template).resizable().frame(width: 400, height: 124*4).foregroundStyle(Color.blueIce).offset(x: 100, y: -120)
                Image("island-1").renderingMode(.template).resizable().frame(width: 300, height: 124*4).foregroundStyle(Color.bluePure).rotationEffect(.degrees(-45)).offset(x: 100, y: -190)
            }.ignoresSafeArea()
            VStack(alignment: .center) {
                Spacer()
                Spacer()
                Circle().frame(width: 105, height: 105).foregroundStyle(.white).shadow(radius: 2).overlay {
                    Image("artist21").resizable().frame(width: 91, height: 91).clipShape(Circle())

                }
                Text("Password Recovery").font(.raleway(21).weight(.bold)).padding(.top, 10)
                Text("How would you like to \nrestore your password?").font(.nunitoSans(19).weight(.light)).padding(.vertical, 20)
                VStack {
                    Capsule().frame(width: 200, height: 40).foregroundStyle(Color.blueIce).overlay {
                        Text("SMS").font(.raleway(15).weight(.bold)).foregroundStyle(Color.bluePure)
                    }.overlay(alignment: .trailing) {
                        Circle().frame(width: 24, height: 24).foregroundStyle(.white).overlay  {
                            Image(systemName: "checkmark.circle.fill").resizable().frame(width: 20, height: 20).foregroundStyle(Color.bluePure)
                            
                        }.padding(.trailing, 9)
                    }
                    Capsule().frame(width: 200, height: 40).foregroundStyle(Color.grayLight6).overlay {
                        Text("Email").font(.raleway(15).weight(.medium)).foregroundStyle(.black)
                    }.overlay(alignment: .trailing) {
                        Circle().frame(width: 24, height: 24).foregroundStyle(.white).overlay  {
                            Image(systemName: "circle.fill").resizable().frame(width: 20, height: 20).foregroundStyle(Color.grayMedium3)
                            
                        }.padding(.trailing, 9)
                    }
                }
                Spacer()
                Spacer()
                LongButton(text: "Next")
                LongButton(text: "Cancel", fill: false)
            }.padding(.horizontal)
        }
    }
}

#Preview {
    PasswordRecoveryView()
}

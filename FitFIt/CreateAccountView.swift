//
//  CreateAccountView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI

extension UIApplication {
    func closeKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct CreateAccountView: View {
    @Environment(\.dismiss) var dismiss
    @State private var keyboardOpen: Bool = false
    var body: some View {
        
            ZStack(alignment: .top) {
                Image("island-1").renderingMode(.template).resizable().frame(width: 300, height: 124*3).foregroundStyle(Color.blueIce).offset(x: -100, y: -100)
                Image("island-1").renderingMode(.template).resizable().frame(width: 300, height: 124*3).foregroundStyle(Color.bluePure).rotationEffect(Angle(degrees: 90)).offset(x: 200, y: 20)
                
                ScrollView {
                    VStack(alignment: .leading) {
                        Spacer()
                        HStack {
                            Text("Create \nAccount").font(.raleway(50).bold())
                            
                            Spacer()
                            Circle()
                                .strokeBorder(style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [15, 13]))
                                .frame(width: 100, height: 100).overlay{
                                    Image(systemName: "camera.fill").resizable().frame(width: 34*1.2, height: 28*1.2)
                                }
                        }.padding(.bottom, 20)
                        Spacer()
                        VStack(spacing: 15) {
                            RoundedTextField(hintText: "Email")
                            RoundedTextField(hintText: "Password", type: .password)
                            RoundedTextField(hintText: "Phone Number", type: .phone)
                        }
                        Spacer()
                        LongButton(text: "Done", fill: true)
                        LongButton(text: "Cancel", fill: false) {
                            if keyboardOpen {
                                UIApplication.shared.closeKeyboard()
                            } else {
                                dismiss()
                            }
                        }
                    }
                }.padding(.horizontal)
                    .defaultScrollAnchor(.bottom)
                    .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                    withAnimation(.snappy) {
                        keyboardOpen = true
                    }
                }.onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
                    withAnimation(.snappy) {
                        keyboardOpen = false
                    }                }
            }
            
        
    }
}

#Preview {
        CreateAccountView()
}

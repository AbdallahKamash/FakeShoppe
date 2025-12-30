//
//  closeKeyboardExtension.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 7/12/2025.
//

import SwiftUI

extension UIApplication {
    func closeKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

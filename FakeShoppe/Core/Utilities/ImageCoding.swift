//
//  ImageCoding.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 4/12/2025.
//

import UIKit

func imageToBase64String(_ img: UIImage?) -> String? {
    guard let image = img,
          let data = image.jpegData(compressionQuality: 0.8)
    else { return nil }
    return data.base64EncodedString()
}

func base64StringToImage(_ base64: String?) -> UIImage? {
    guard let base64 = base64,
          let data = Data(base64Encoded: base64)
    else { return nil }
    
    return UIImage(data: data)
}

//
//  CropViewControllerWrapper.swift
//  FakeShoppe
//

import SwiftUI
import TOCropViewController

struct CropViewControllerWrapper: UIViewControllerRepresentable {
    var imageToCrop: UIImage
    @Binding var croppedImage: UIImage?
    var dismissSheet: () -> Void
    
    class Coordinator: NSObject, TOCropViewControllerDelegate {
        let parent: CropViewControllerWrapper
        init(_ parent: CropViewControllerWrapper) { self.parent = parent }
        
        func cropViewController(_ cropViewController: TOCropViewController,
                                didCropTo image: UIImage,
                                with cropRect: CGRect,
                                angle: Int) {
            parent.croppedImage = image
            parent.dismissSheet()
        }
        
        func cropViewController(_ cropViewController: TOCropViewController,
                                didFinishCancelled cancelled: Bool) {
            parent.dismissSheet()
        }
    }
    
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    
    func makeUIViewController(context: Context) -> TOCropViewController {
        let vc = TOCropViewController(croppingStyle: .circular, image: imageToCrop)
        vc.delegate = context.coordinator
        vc.resetButtonHidden = true
        vc.doneButtonColor = .white
        vc.cropView.backgroundColor = UIColor(Color.surface)
        vc.cropView.foregroundContainerView.backgroundColor = UIColor(Color.surface)
        return vc
    }
    
    func updateUIViewController(_ uiViewController: TOCropViewController, context: Context) {}
}

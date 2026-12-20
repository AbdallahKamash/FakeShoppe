//
//  ImagePickerWithCrop.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 5/12/2025.
//

import SwiftUI
import PhotosUI
import TOCropViewController

struct CropImageWrapper: Identifiable {
    let id = UUID()
    let image: UIImage
}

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
        vc.cropView.backgroundColor = UIColor(Color.invertedPrimary)
        vc.cropView.foregroundContainerView.backgroundColor = UIColor(Color.invertedPrimary)
        return vc
    }
    
    func updateUIViewController(_ uiViewController: TOCropViewController, context: Context) {}
}

struct ImagePickerWithCrop: View {
    @State private var selectedItem: PhotosPickerItem?
    @Binding var finalImage: UIImage?
    @State private var imageToCropWrapper: CropImageWrapper?
    @State private var showPhotosPicker: Bool = false
    @State private var showEditSheet: Bool = false
    
    var body: some View {
        
        Button {
            // With a photo set, offer replace/delete; otherwise go straight to the picker.
            if finalImage != nil {
                showEditSheet = true
            } else {
                showPhotosPicker = true
            }
        } label: {
            Group {
                if let img = finalImage {
                    Image(uiImage: img).resizable()
                        .foregroundStyle(Color.brandPrimary)
                        .frame(width: 100, height: 100).clipShape(Circle())
                
                } else {
                    Circle()
                        .foregroundStyle(.thinMaterial)
                        .frame(width: 100, height: 100).overlay{
                            Image(systemName: "camera.fill").font(.system(size: 30))
                                .foregroundStyle(Color.primary)
                        }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(finalImage == nil ? "Add profile photo" : "Change or remove profile photo")
        .sheet(isPresented: $showEditSheet) {
            VStack {
                Spacer()
                Button {
                    showPhotosPicker = true
                    showEditSheet = false
                } label: {
                    RoundedRectangle(cornerRadius: 20) .fill(Color.brandPrimary).overlay {
                        Text("Pick from Gallery").font(.nunitoSans(16).bold()).foregroundStyle(Color.invertedPrimary)
                    }.frame(height: 51)
                }.padding(.horizontal)
                Spacer()
                Button {
                    imageToCropWrapper = nil
                    DispatchQueue.main.async {
                        finalImage = nil
                    }
                    showEditSheet = false
                } label: {
                    RoundedRectangle(cornerRadius: 20) .fill(Color.statusError).overlay {
                        Text("Delete").font(.nunitoSans(16).bold()).foregroundStyle(Color.invertedPrimary)
                    }.frame(height: 51)
                }.padding(.horizontal)
                Spacer()
            }.ignoresSafeArea().presentationDetents([.height(150)])
        }
        .photosPicker(isPresented: $showPhotosPicker, selection: $selectedItem, matching: .images)
        .onChange(of: selectedItem) { _, newItem in
            guard let newItem = newItem else { return }
            
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    imageToCropWrapper = CropImageWrapper(image: img)
                }
            }
        }
        .fullScreenCover(item: $imageToCropWrapper) { wrapper in
            CropViewControllerWrapper(
                imageToCrop: wrapper.image, croppedImage: $finalImage, dismissSheet: { imageToCropWrapper = nil }
            )
            .ignoresSafeArea()
        }
        
    }
}

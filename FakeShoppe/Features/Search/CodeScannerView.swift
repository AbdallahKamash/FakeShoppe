//
//  CodeScannerView.swift
//  FakeShoppe
//

import SwiftUI
import Vision
import VisionKit

/// Finds the product a scanned code stands for.
enum ProductCode {
    /// Reads a QR code with a product link (`fakeshoppe://product/item21`) or a printed
    /// demo barcode (`FS-0021`). nil for anything else, or a product we don't sell.
    static func productID(in text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var id: String?
        if let url = URL(string: text), case .product(let linked)? = DeepLink(url: url) {
            id = linked
        } else if let number = text.uppercased().wholeMatch(of: /FS-(\d{4})/).flatMap({ Int($0.1) }) {
            id = "item\(number)"
        }
        return id.flatMap { Catalog.item(id: $0) }?.id
    }

    /// The code printed for a product.
    static func barcode(for id: String) -> String? {
        Int(id.dropFirst("item".count)).map { String(format: "FS-%04d", $0) }
    }
}

/// The camera, looking for a product's QR code or barcode.
struct CodeScannerView: View {
    let onFind: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var isUnknown = false

    var body: some View {
        NavigationStack {
            Group {
                if !DataScannerViewController.isSupported {
                    ContentUnavailableView("Scanning needs a camera", systemImage: "barcode.viewfinder",
                                           description: Text("This device can't scan codes. Search by name instead."))
                } else if !DataScannerViewController.isAvailable {
                    ContentUnavailableView {
                        Label("Camera access is off", systemImage: "camera")
                    } description: {
                        Text("Allow the camera in Settings to scan product codes.")
                    } actions: {
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }
                    }
                } else {
                    Scanner { text in
                        if let id = ProductCode.productID(in: text) {
                            dismiss()
                            onFind(id)
                        } else {
                            if !isUnknown { AccessibilityNotification.Announcement(String(localized: "That code isn't one of our products.")).post() }
                            isUnknown = true
                        }
                    }
                    .ignoresSafeArea(edges: .bottom)
                    .overlay(alignment: .bottom) {
                        Text(isUnknown ? "That code isn't one of our products." : "Point the camera at a product code.")
                            .font(.callout.weight(.semibold))
                            .padding(Spacing.lg)
                            .background(.regularMaterial, in: Capsule())
                            .padding(Spacing.xl)
                    }
                }
            }
            .navigationTitle("Scan a Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }

    private struct Scanner: UIViewControllerRepresentable {
        let onRead: (String) -> Void

        func makeCoordinator() -> Coordinator { Coordinator(onRead: onRead) }

        func makeUIViewController(context: Context) -> DataScannerViewController {
            let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr, .code128])],
                                                    isHighlightingEnabled: true)
            scanner.delegate = context.coordinator
            try? scanner.startScanning()
            return scanner
        }

        func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}

        static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
            scanner.stopScanning()
        }

        final class Coordinator: DataScannerViewControllerDelegate {
            let onRead: (String) -> Void
            init(onRead: @escaping (String) -> Void) { self.onRead = onRead }

            func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
                for case .barcode(let code) in addedItems {
                    if let text = code.payloadStringValue { onRead(text) }
                }
            }
        }
    }
}

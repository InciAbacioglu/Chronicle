import SwiftUI
import VisionKit

// MARK: - ISBN Scanner Sheet
/// Wraps DataScannerViewController to scan ISBN-13 / ISBN-10 barcodes.
/// Calls `onISBN` with the detected code, then auto-dismisses.
struct ISBNScannerView: View {
    let onISBN: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                DataScannerRepresentable(onISBN: { isbn in
                    onISBN(isbn)
                    dismiss()
                })
                .ignoresSafeArea()
                .overlay(alignment: .top) { scannerOverlay }
            } else {
                unsupportedView
            }
        }
    }

    // MARK: - Overlay UI
    private var scannerOverlay: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.45), in: Circle())
                }
                Spacer()
            }
            .padding(.horizontal, ChronicleSpacing.l)
            .padding(.top, ChronicleSpacing.xl)

            Spacer()

            VStack(spacing: ChronicleSpacing.s) {
                Image(systemName: "barcode.viewfinder")
                    .font(.system(size: 44, weight: .thin))
                    .foregroundStyle(.white.opacity(0.9))
                Text("Point at a book barcode")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.bottom, 60)
        }
    }

    // MARK: - Unsupported
    private var unsupportedView: some View {
        VStack(spacing: ChronicleSpacing.xl) {
            Image(systemName: "camera.slash")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(ChronicleColors.books)
            Text("Scanner unavailable")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
            Text("ISBN scanning requires a physical device with a camera.")
                .font(ChronicleTypography.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Close") { dismiss() }
                .buttonStyle(.borderedProminent)
                .tint(ChronicleColors.books)
        }
        .padding(ChronicleSpacing.pageHorizontal)
    }
}

// MARK: - UIViewControllerRepresentable
private struct DataScannerRepresentable: UIViewControllerRepresentable {
    let onISBN: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [
                .barcode(symbologies: [.ean13, .ean8, .upce, .code128])
            ],
            qualityLevel: .fast,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        try? uiViewController.startScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onISBN: onISBN)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onISBN: (String) -> Void
        private var hasScanned = false

        init(onISBN: @escaping (String) -> Void) {
            self.onISBN = onISBN
        }

        func dataScanner(_ dataScanner: DataScannerViewController,
                         didAdd addedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            guard !hasScanned else { return }

            for item in addedItems {
                if case .barcode(let barcode) = item,
                   let payload = barcode.payloadStringValue,
                   isValidISBN(payload) {
                    hasScanned = true
                    dataScanner.stopScanning()
                    ChronicleAnimations.notification(.success)
                    onISBN(payload)
                    return
                }
            }
        }

        private func isValidISBN(_ value: String) -> Bool {
            let digits = value.filter(\.isNumber)
            return digits.count == 13 || digits.count == 10
        }
    }
}

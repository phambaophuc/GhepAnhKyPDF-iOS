import SwiftUI
import PhotosUI
import PDFKit
import UniformTypeIdentifiers

struct OverlayPlacement {
    var normX: CGFloat = 0.65
    var normY: CGFloat = 0.78
    var widthRatio: CGFloat = 0.35
    var rotationDeg: Double = 0
    var alpha: Double = 1.0
}

struct ContentView: View {
    @State private var pageImages: [UIImage] = []
    @State private var currentPageIndex: Int = 0

    @State private var showDocumentImporter: Bool = false
    @State private var overlayPickerItem: PhotosPickerItem?

    @State private var rawOverlayImage: UIImage?
    @State private var processedOverlayImage: UIImage?
    @State private var removeWhiteBg: Bool = false

    @State private var placementsByPage: [Int: OverlayPlacement] = [:]

    @State private var dragOffset: CGSize = .zero
    @State private var pinchScale: CGFloat = 1.0

    @State private var showSignatureSheet: Bool = false
    @State private var exportedPDFURL: URL?
    @State private var showShareSheet: Bool = false
    @State private var alertMessage: String?

    private var currentPlacement: OverlayPlacement {
        placementsByPage[currentPageIndex] ?? OverlayPlacement()
    }

    private func updateCurrentPlacement(_ transform: (inout OverlayPlacement) -> Void) {
        var updated = placementsByPage[currentPageIndex] ?? OverlayPlacement()
        transform(&updated)
        placementsByPage[currentPageIndex] = updated
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Button {
                        showDocumentImporter = true
                    } label: {
                        Label("Chọn tài liệu", systemImage: "doc.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }

                    PhotosPicker(selection: $overlayPickerItem, matching: .images) {
                        Label("Chèn ảnh", systemImage: "photo.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .padding(.vertical, 10)
                            .padding(.horizontal, 10)
                            .background(Color(.secondarySystemBackground))
                            .foregroundColor(.primary)
                            .cornerRadius(10)
                    }

                    Button {
                        showSignatureSheet = true
                    } label: {
                        Label("Ký tay", systemImage: "signature")
                            .font(.subheadline.weight(.semibold))
                            .padding(.vertical, 10)
                            .padding(.horizontal, 10)
                            .background(Color(.secondarySystemBackground))
                            .foregroundColor(.primary)
                            .cornerRadius(10)
                    }
                }
                .padding(.horizontal)

                if pageImages.count > 1 {
                    HStack {
                        Button {
                            if currentPageIndex > 0 {
                                currentPageIndex -= 1
                                dragOffset = .zero
                                pinchScale = 1.0
                            }
                        } label: {
                            Image(systemName: "chevron.left")
                                .padding(6)
                        }
                        .disabled(currentPageIndex <= 0)

                        Spacer()
                        Text("Trang \(currentPageIndex + 1) / \(pageImages.count)")
                            .font(.subheadline.weight(.semibold))
                        Spacer()

                        Button {
                            if currentPageIndex < pageImages.count - 1 {
                                currentPageIndex += 1
                                dragOffset = .zero
                                pinchScale = 1.0
                            }
                        } label: {
                            Image(systemName: "chevron.right")
                                .padding(6)
                        }
                        .disabled(currentPageIndex >= pageImages.count - 1)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }

                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(.systemGray5))

                        if pageImages.indices.contains(currentPageIndex) {
                            let activePage = pageImages[currentPageIndex]
                            let fittedRect = aspectFitRect(imageSize: activePage.size, in: geo.size)
                            let p = currentPlacement

                            ZStack {
                                Image(uiImage: activePage)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: fittedRect.width, height: fittedRect.height)
                                    .clipped()

                                if let overlay = processedOverlayImage ?? rawOverlayImage {
                                    let currentRatio = max(0.05, min(1.5, p.widthRatio * pinchScale))
                                    let w = fittedRect.width * currentRatio
                                    let h = w * (overlay.size.height / max(1, overlay.size.width))

                                    let posX = p.normX * fittedRect.width + dragOffset.width
                                    let posY = p.normY * fittedRect.height + dragOffset.height

                                    Image(uiImage: overlay)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: w, height: h)
                                        .opacity(p.alpha)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .stroke(Color.blue, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                                        )
                                        .rotationEffect(.degrees(p.rotationDeg))
                                        .position(x: posX, y: posY)
                                        .gesture(
                                            DragGesture()
                                                .onChanged { value in
                                                    dragOffset = value.translation
                                                }
                                                .onEnded { value in
                                                    let newX = (p.normX * fittedRect.width + value.translation.width) / max(1, fittedRect.width)
                                                    let newY = (p.normY * fittedRect.height + value.translation.height) / max(1, fittedRect.height)
                                                    updateCurrentPlacement { item in
                                                        item.normX = min(max(newX, 0.0), 1.0)
                                                        item.normY = min(max(newY, 0.0), 1.0)
                                                    }
                                                    dragOffset = .zero
                                                }
                                        )
                                        .simultaneousGesture(
                                            MagnificationGesture()
                                                .onChanged { scale in
                                                    pinchScale = scale
                                                }
                                                .onEnded { scale in
                                                    updateCurrentPlacement { item in
                                                        item.widthRatio = max(0.05, min(1.5, item.widthRatio * scale))
                                                    }
                                                    pinchScale = 1.0
                                                }
                                        )
                                }
                            }
                            .frame(width: fittedRect.width, height: fittedRect.height)
                            .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "doc.viewfinder")
                                    .font(.system(size: 46))
                                    .foregroundColor(.secondary)
                                Text("Chọn 'Chọn tài liệu' (ảnh hoặc PDF) để bắt đầu")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                Text("Sau đó chèn ảnh chữ ký hoặc ký tay trực tiếp, dùng 1 ngón kéo di chuyển và 2 ngón phóng to/thu nhỏ.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)
                            }
                        }
                    }
                }
                .padding(.horizontal)

                if rawOverlayImage != nil && !pageImages.isEmpty {
                    let p = currentPlacement
                    VStack(spacing: 8) {
                        HStack {
                            Toggle("Tách nền giấy trắng", isOn: $removeWhiteBg)
                                .font(.subheadline.weight(.medium))
                                .onChange(of: removeWhiteBg) { _ in
                                    updateProcessedOverlay()
                                }

                            Button(role: .destructive) {
                                placementsByPage.removeValue(forKey: currentPageIndex)
                                if placementsByPage.isEmpty {
                                    rawOverlayImage = nil
                                    processedOverlayImage = nil
                                }
                            } label: {
                                Image(systemName: "trash")
                            }
                            .padding(.leading, 8)
                        }

                        HStack {
                            Text("Cỡ ảnh")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)
                            Slider(
                                value: Binding(
                                    get: { Double(p.widthRatio) },
                                    set: { val in
                                        updateCurrentPlacement { $0.widthRatio = CGFloat(val) }
                                    }
                                ),
                                in: 0.05...1.2
                            )
                        }

                        HStack {
                            Text("Xoay")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)
                            Slider(
                                value: Binding(
                                    get: { p.rotationDeg },
                                    set: { val in
                                        updateCurrentPlacement { $0.rotationDeg = val }
                                    }
                                ),
                                in: -180...180
                            )
                            Button("0°") {
                                updateCurrentPlacement { $0.rotationDeg = 0 }
                            }
                            .font(.caption.weight(.bold))
                        }

                        HStack {
                            Text("Độ đậm")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)
                            Slider(
                                value: Binding(
                                    get: { p.alpha },
                                    set: { val in
                                        updateCurrentPlacement { $0.alpha = val }
                                    }
                                ),
                                in: 0.15...1.0
                            )
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                Button {
                    exportToPDF()
                } label: {
                    Label("Xuất & Lưu File PDF", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(pageImages.isEmpty ? Color.gray : Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
                .disabled(pageImages.isEmpty)
                .padding(.horizontal)
                .padding(.bottom, 6)
            }
            .navigationTitle("Ghép Ảnh & Xuất PDF")
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(
                isPresented: $showDocumentImporter,
                allowedContentTypes: [.image, .pdf],
                allowsMultipleSelection: false
            ) { result in
                handleImportedDocument(result)
            }
            .onChange(of: overlayPickerItem) { newItem in
                loadPhoto(from: newItem) { img in
                    rawOverlayImage = img
                    dragOffset = .zero
                    pinchScale = 1.0
                    if placementsByPage[currentPageIndex] == nil {
                        placementsByPage[currentPageIndex] = OverlayPlacement()
                    }
                    updateProcessedOverlay()
                }
            }
            .sheet(isPresented: $showSignatureSheet) {
                SignaturePadView { drawnImage in
                    if pageImages.isEmpty {
                        pageImages = [createBlankA4Image()]
                        currentPageIndex = 0
                    }
                    rawOverlayImage = drawnImage
                    removeWhiteBg = false
                    processedOverlayImage = drawnImage
                    dragOffset = .zero
                    pinchScale = 1.0
                    if placementsByPage[currentPageIndex] == nil {
                        placementsByPage[currentPageIndex] = OverlayPlacement()
                    }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let url = exportedPDFURL {
                    ActivityView(activityItems: [url])
                }
            }
            .alert("Thông báo", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("Đóng", role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private func handleImportedDocument(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let ext = url.pathExtension.lowercased()
            if ext == "pdf" {
                let pages = renderPDFPages(from: url)
                if pages.isEmpty {
                    alertMessage = "Không thể đọc nội dung tệp PDF này."
                } else {
                    pageImages = pages
                    placementsByPage.removeAll()
                    currentPageIndex = 0
                    dragOffset = .zero
                    pinchScale = 1.0
                }
            } else {
                if let data = try? Data(contentsOf: url), let uiImg = UIImage(data: data) {
                    pageImages = [normalizeOrientation(uiImg)]
                    placementsByPage.removeAll()
                    currentPageIndex = 0
                    dragOffset = .zero
                    pinchScale = 1.0
                } else {
                    alertMessage = "Không thể đọc tệp ảnh đã chọn."
                }
            }
        case .failure(let error):
            alertMessage = "Lỗi chọn tệp: \(error.localizedDescription)"
        }
    }

    private func renderPDFPages(from url: URL) -> [UIImage] {
        guard let pdfDoc = PDFDocument(url: url) else { return [] }
        var pages: [UIImage] = []
        let targetWidth: CGFloat = 1440

        for idx in 0..<pdfDoc.pageCount {
            guard let page = pdfDoc.page(at: idx) else { continue }
            let pageRect = page.bounds(for: .mediaBox)
            let safeW = max(1, pageRect.width)
            let safeH = max(1, pageRect.height)
            let scale = targetWidth / safeW
            let outSize = CGSize(width: safeW * scale, height: safeH * scale)

            let format = UIGraphicsImageRendererFormat()
            format.scale = 1.0
            format.opaque = true

            let img = UIGraphicsImageRenderer(size: outSize, format: format).image { ctx in
                UIColor.white.setFill()
                ctx.fill(CGRect(origin: .zero, size: outSize))

                let cg = ctx.cgContext
                cg.saveGState()
                cg.translateBy(x: 0, y: outSize.height)
                cg.scaleBy(x: scale, y: -scale)
                cg.translateBy(x: -pageRect.origin.x, y: -pageRect.origin.y)
                page.draw(with: .mediaBox, to: cg)
                cg.restoreGState()
            }
            pages.append(img)
        }
        return pages
    }

    private func loadPhoto(from item: PhotosPickerItem?, completion: @escaping (UIImage) -> Void) {
        guard let item = item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let uiImg = UIImage(data: data) {
                let normalized = normalizeOrientation(uiImg)
                await MainActor.run {
                    completion(normalized)
                }
            }
        }
    }

    private func normalizeOrientation(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private func updateProcessedOverlay() {
        guard let raw = rawOverlayImage else {
            processedOverlayImage = nil
            return
        }
        if removeWhiteBg {
            processedOverlayImage = removeWhiteBackground(from: raw) ?? raw
        } else {
            processedOverlayImage = raw
        }
    }

    private func removeWhiteBackground(from image: UIImage, threshold: UInt8 = 215) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        var rawData = [UInt8](repeating: 0, count: height * bytesPerRow)

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: &rawData,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: bytesPerRow,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        for i in stride(from: 0, to: rawData.count, by: 4) {
            let r = Int(rawData[i])
            let g = Int(rawData[i + 1])
            let b = Int(rawData[i + 2])
            let lum = (299 * r + 587 * g + 114 * b) / 1000
            if lum >= Int(threshold) {
                rawData[i] = 0
                rawData[i + 1] = 0
                rawData[i + 2] = 0
                rawData[i + 3] = 0
            }
        }

        guard let outCG = context.makeImage() else { return nil }
        return UIImage(cgImage: outCG, scale: image.scale, orientation: .up)
    }

    private func aspectFitRect(imageSize: CGSize, in containerSize: CGSize) -> CGRect {
        guard imageSize.width > 0 && imageSize.height > 0 else { return .zero }
        let scale = min(containerSize.width / imageSize.width, containerSize.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(
            x: (containerSize.width - w) / 2,
            y: (containerSize.height - h) / 2,
            width: w,
            height: h
        )
    }

    private func createBlankA4Image() -> UIImage {
        let size = CGSize(width: 1240, height: 1754)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }

    private func exportToPDF() {
        guard !pageImages.isEmpty else { return }

        let pdfDocument = PDFDocument()
        let overlay = processedOverlayImage ?? rawOverlayImage

        for (index, pageImg) in pageImages.enumerated() {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1.0
            let renderer = UIGraphicsImageRenderer(size: pageImg.size, format: format)

            let mergedImage = renderer.image { ctx in
                pageImg.draw(in: CGRect(origin: .zero, size: pageImg.size))

                if let ov = overlay, let placement = placementsByPage[index] {
                    let w = pageImg.size.width * placement.widthRatio
                    let h = w * (ov.size.height / max(1, ov.size.width))
                    let centerX = placement.normX * pageImg.size.width
                    let centerY = placement.normY * pageImg.size.height

                    let cg = ctx.cgContext
                    cg.saveGState()
                    cg.translateBy(x: centerX, y: centerY)
                    cg.rotate(by: CGFloat(placement.rotationDeg * .pi / 180.0))
                    ov.draw(
                        in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h),
                        blendMode: .normal,
                        alpha: placement.alpha
                    )
                    cg.restoreGState()
                }
            }

            if let pdfPage = PDFPage(image: mergedImage) {
                pdfDocument.insert(pdfPage, at: pdfDocument.pageCount)
            }
        }

        guard let pdfData = pdfDocument.dataRepresentation() else {
            alertMessage = "Không thể xuất dữ liệu PDF."
            return
        }

        let fileName = "TaiLieuDaKy-\(Int(Date().timeIntervalSince1970)).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        do {
            try pdfData.write(to: tempURL)
            exportedPDFURL = tempURL
            showShareSheet = true
        } catch {
            alertMessage = "Lỗi khi lưu file PDF: \(error.localizedDescription)"
        }
    }
}

struct SignaturePadView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var lines: [[CGPoint]] = []
    @State private var currentLine: [CGPoint] = []
    @State private var strokeColor: Color = .blue

    var onSave: (UIImage) -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("Màu mực", selection: $strokeColor) {
                    Text("Mực xanh").tag(Color.blue)
                    Text("Mực đen").tag(Color.black)
                    Text("Mực đỏ").tag(Color.red)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                            )

                        Path { path in
                            for line in lines + [currentLine] {
                                guard let first = line.first else { continue }
                                path.move(to: first)
                                for pt in line.dropFirst() {
                                    path.addLine(to: pt)
                                }
                            }
                        }
                        .stroke(strokeColor, style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                currentLine.append(val.location)
                            }
                            .onEnded { _ in
                                lines.append(currentLine)
                                currentLine = []
                            }
                    )
                    .onAppear {
                        canvasSize = geo.size
                    }
                    .onChange(of: geo.size) { newSize in
                        canvasSize = newSize
                    }
                }
                .frame(height: 240)
                .padding(.horizontal)

                HStack(spacing: 12) {
                    Button("Ký lại") {
                        lines.removeAll()
                        currentLine.removeAll()
                    }
                    .buttonStyle(.bordered)

                    Button("Chèn chữ ký") {
                        if let img = renderSignatureImage() {
                            onSave(img)
                            dismiss()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(lines.isEmpty)
                }
                Spacer()
            }
            .padding(.top)
            .navigationTitle("Ký tên trực tiếp")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    @State private var canvasSize: CGSize = CGSize(width: 340, height: 240)

    private func renderSignatureImage() -> UIImage? {
        guard !lines.isEmpty else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2.0
        format.opaque = false

        let uiColor: UIColor
        if strokeColor == .black {
            uiColor = .black
        } else if strokeColor == .red {
            uiColor = .systemRed
        } else {
            uiColor = UIColor(red: 0.04, green: 0.24, blue: 0.57, alpha: 1.0)
        }

        return UIGraphicsImageRenderer(size: canvasSize, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.setStrokeColor(uiColor.cgColor)
            cg.setLineWidth(3.5)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)

            for line in lines {
                guard let first = line.first else { continue }
                cg.beginPath()
                cg.move(to: first)
                for pt in line.dropFirst() {
                    cg.addLine(to: pt)
                }
                cg.strokePath()
            }
        }
    }
}

struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

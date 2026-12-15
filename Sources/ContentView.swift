import SwiftUI
import PhotosUI
import PDFKit

struct ContentView: View {
    @State private var basePickerItem: PhotosPickerItem?
    @State private var overlayPickerItem: PhotosPickerItem?

    @State private var baseImage: UIImage?
    @State private var rawOverlayImage: UIImage?
    @State private var processedOverlayImage: UIImage?

    // Trạng thái vị trí, tỷ lệ, góc xoay của ảnh chèn (tính theo tỷ lệ khung ảnh hiển thị)
    @State private var normPosition: CGPoint = CGPoint(x: 0.65, y: 0.78)
    @State private var dragOffset: CGSize = .zero

    @State private var overlayWidthRatio: CGFloat = 0.35
    @State private var pinchScale: CGFloat = 1.0

    @State private var rotationDegrees: Double = 0
    @State private var overlayOpacity: Double = 1.0
    @State private var removeWhiteBg: Bool = false

    @State private var showSignatureSheet: Bool = false
    @State private var exportedPDFURL: URL?
    @State private var showShareSheet: Bool = false
    @State private var alertMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                // Thanh công cụ chọn ảnh
                HStack(spacing: 10) {
                    PhotosPicker(selection: $basePickerItem, matching: .images) {
                        Label("1. Ảnh gốc", systemImage: "doc.richtext")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }

                    PhotosPicker(selection: $overlayPickerItem, matching: .images) {
                        Label("2. Chèn ảnh", systemImage: "photo.badge.plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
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
                            .padding(.horizontal, 12)
                            .background(Color(.secondarySystemBackground))
                            .foregroundColor(.primary)
                            .cornerRadius(10)
                    }
                }
                .padding(.horizontal)

                // Vùng hiển thị và kéo thả chữ ký / ảnh chèn
                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(.systemGray5))

                        if let base = baseImage {
                            let fittedRect = aspectFitRect(imageSize: base.size, in: geo.size)

                            ZStack {
                                Image(uiImage: base)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: fittedRect.width, height: fittedRect.height)
                                    .clipped()

                                if let overlay = processedOverlayImage ?? rawOverlayImage {
                                    let currentRatio = max(0.05, min(1.5, overlayWidthRatio * pinchScale))
                                    let w = fittedRect.width * currentRatio
                                    let h = w * (overlay.size.height / max(1, overlay.size.width))

                                    let posX = normPosition.x * fittedRect.width + dragOffset.width
                                    let posY = normPosition.y * fittedRect.height + dragOffset.height

                                    Image(uiImage: overlay)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: w, height: h)
                                        .opacity(overlayOpacity)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 4)
                                                .stroke(Color.blue, style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                                        )
                                        .rotationEffect(.degrees(rotationDegrees))
                                        .position(x: posX, y: posY)
                                        .gesture(
                                            DragGesture()
                                                .onChanged { value in
                                                    dragOffset = value.translation
                                                }
                                                .onEnded { value in
                                                    let newX = (normPosition.x * fittedRect.width + value.translation.width) / max(1, fittedRect.width)
                                                    let newY = (normPosition.y * fittedRect.height + value.translation.height) / max(1, fittedRect.height)
                                                    normPosition = CGPoint(
                                                        x: min(max(newX, 0.0), 1.0),
                                                        y: min(max(newY, 0.0), 1.0)
                                                    )
                                                    dragOffset = .zero
                                                }
                                        )
                                        .simultaneousGesture(
                                            MagnificationGesture()
                                                .onChanged { scale in
                                                    pinchScale = scale
                                                }
                                                .onEnded { scale in
                                                    overlayWidthRatio = max(0.05, min(1.5, overlayWidthRatio * scale))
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
                                Text("Chọn "1. Ảnh gốc" để bắt đầu")
                                    .font(.headline)
                                    .foregroundColor(.secondary)
                                Text("Sau đó chọn ảnh chữ ký hoặc ký tay trực tiếp để kéo thả vào vị trí mong muốn.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)
                            }
                        }
                    }
                }
                .padding(.horizontal)

                // Bảng điều khiển tinh chỉnh ảnh chèn
                if rawOverlayImage != nil {
                    VStack(spacing: 8) {
                        HStack {
                            Toggle("Tách nền giấy trắng", isOn: $removeWhiteBg)
                                .font(.subheadline.weight(.medium))
                                .onChange(of: removeWhiteBg) { _ in
                                    updateProcessedOverlay()
                                }

                            Button(role: .destructive) {
                                rawOverlayImage = nil
                                processedOverlayImage = nil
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
                            Slider(value: $overlayWidthRatio, in: 0.05...1.2)
                        }

                        HStack {
                            Text("Xoay")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)
                            Slider(value: $rotationDegrees, in: -180...180)
                            Button("0°") { rotationDegrees = 0 }
                                .font(.caption.weight(.bold))
                        }

                        HStack {
                            Text("Độ đậm")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 55, alignment: .leading)
                            Slider(value: $overlayOpacity, in: 0.15...1.0)
                        }
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                // Nút Xuất & Chia sẻ PDF
                Button {
                    exportToPDF()
                } label: {
                    Label("Xuất & Lưu File PDF", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(baseImage == nil ? Color.gray : Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
                .disabled(baseImage == nil)
                .padding(.horizontal)
                .padding(.bottom, 6)
            }
            .navigationTitle("Ghép Ảnh & Xuất PDF")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: basePickerItem) { newItem in
                loadPhoto(from: newItem) { img in
                    baseImage = img
                }
            }
            .onChange(of: overlayPickerItem) { newItem in
                loadPhoto(from: newItem) { img in
                    rawOverlayImage = img
                    normPosition = CGPoint(x: 0.65, y: 0.78)
                    overlayWidthRatio = 0.35
                    rotationDegrees = 0
                    updateProcessedOverlay()
                }
            }
            .sheet(isPresented: $showSignatureSheet) {
                SignaturePadView { drawnImage in
                    if baseImage == nil {
                        baseImage = createBlankA4Image()
                    }
                    rawOverlayImage = drawnImage
                    removeWhiteBg = false
                    processedOverlayImage = drawnImage
                    normPosition = CGPoint(x: 0.65, y: 0.78)
                    overlayWidthRatio = 0.35
                    rotationDegrees = 0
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

    // MARK: - Xử lý tải ảnh & tách nền trắng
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

    // MARK: - Gộp ảnh độ phân giải gốc & Xuất PDF
    private func exportToPDF() {
        guard let base = baseImage else { return }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: base.size, format: format)

        let mergedImage = renderer.image { ctx in
            base.draw(in: CGRect(origin: .zero, size: base.size))

            if let overlay = processedOverlayImage ?? rawOverlayImage {
                let w = base.size.width * overlayWidthRatio
                let h = w * (overlay.size.height / max(1, overlay.size.width))
                let centerX = normPosition.x * base.size.width
                let centerY = normPosition.y * base.size.height

                let cg = ctx.cgContext
                cg.saveGState()
                cg.translateBy(x: centerX, y: centerY)
                cg.rotate(by: CGFloat(rotationDegrees * .pi / 180.0))
                overlay.draw(
                    in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h),
                    blendMode: .normal,
                    alpha: overlayOpacity
                )
                cg.restoreGState()
            }
        }

        let pdfDocument = PDFDocument()
        guard let pdfPage = PDFPage(image: mergedImage) else {
            alertMessage = "Không thể khởi tạo trang PDF."
            return
        }
        pdfDocument.insert(pdfPage, at: 0)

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

// MARK: - Màn hình Ký tay trực tiếp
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

// MARK: - Bảng Chia sẻ / Lưu vào Tệp của iOS
struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

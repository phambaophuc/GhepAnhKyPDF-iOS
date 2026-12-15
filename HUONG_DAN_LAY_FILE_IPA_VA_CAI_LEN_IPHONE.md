# Hướng dẫn lấy file cài đặt (.ipa) và cài App lên iPhone

Khác với Android (có thể gửi file `.apk` bấm vào là cài ngay), **Apple khóa cơ chế cài thẳng trên iOS**: mọi file cài đặt `.ipa` bắt buộc phải được biên dịch trên hệ điều hành macOS và được **ký số (Sign)** bằng chính tài khoản Apple ID của bạn cho đúng chiếc iPhone đó.

Bộ mã nguồn này đã chuẩn bị sẵn **100% code SwiftUI gốc cho iOS** kèm công cụ tự động xuất file `.ipa` dù bạn **không có máy Mac**.

---

## Cách 1: Không có máy Mac (Dùng Windows + GitHub miễn phí để lấy file `.ipa`)

Tôi đã viết sẵn file cấu hình tự động `.github/workflows/build-ipa.yml` bên trong thư mục này. Máy chủ Mac của GitHub sẽ biên dịch hộ bạn ra file `GhepAnhKyPDF.ipa` miễn phí:

1. Đăng ký / đăng nhập tài khoản miễn phí tại [github.com](https://github.com) và bấm **New repository** (tạo kho chứa mới).
2. Giải nén file ZIP này trên máy tính, tải toàn bộ các file và thư mục (bao gồm cả thư mục `.github`, `Sources`, `Info.plist`, `project.yml`) lên kho GitHub vừa tạo.
3. Trên GitHub, bấm vào tab **Actions** -> quy trình **"Tao File Cai Dat iPhone (.ipa)"** sẽ tự động chạy trong khoảng 2–3 phút.
4. Khi chạy xong (hiện dấu tích xanh), bấm vào lần chạy đó -> kéo xuống mục **Artifacts** -> tải file **`GhepAnhKyPDF-File-Cai-Dat-IPA`** về máy tính, giải nén ra bạn sẽ có file cài đặt **`GhepAnhKyPDF.ipa`**.
5. **Cài `.ipa` vào iPhone từ máy tính Windows:**
   - Tải phần mềm miễn phí **Sideloadly** (tại `sideloadly.io`) và iTunes bản cài trực tiếp từ Apple.
   - Cắm cáp nối iPhone vào máy tính, mở Sideloadly.
   - Kéo file `GhepAnhKyPDF.ipa` vào Sideloadly, nhập Apple ID cá nhân của bạn rồi bấm **Start**.
   - Trên iPhone, vào **Cài đặt -> Cài đặt chung -> Quản lý VPN & Thiết bị** -> bấm **Tin cậy (Trust)** tài khoản của bạn là mở App dùng ngay!

---

## Cách 2: Nếu bạn có máy Mac
1. Cài **Xcode** từ Mac App Store.
2. Mở Terminal tại thư mục giải nén này, chạy `brew install xcodegen && xcodegen generate` để mở ngay file `GhepAnhKyPDF.xcodeproj` (hoặc tạo Project iOS App mới trên Xcode rồi chép 2 file trong thư mục `Sources/` đè vào).
3. Cắm dây cáp iPhone vào máy Mac, chọn tên iPhone của bạn trên thanh công cụ Xcode và bấm nút **Run (▶)** là App tự cài thẳng vào iPhone.

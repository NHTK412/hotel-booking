# [P2-APP-02] Đồng bộ Contract v2.0 trên Mobile: Ảnh MinIO, Pagination 0-based, Search, ResetPassword & GPS Fallback

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-APP-02` |
| **Jira Key** | [HBV2-31](https://kira-dev-freelancer.atlassian.net/browse/HBV2-31) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows (04/01 – 17/01/2027) |
| **Loại / Ưu tiên / SP** | `Bug` · `Highest` · `8 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-app` |
| **Lỗi BA liên quan** | `BUG-APP-04`, `BUG-APP-05`, `BUG-APP-06`, `BUG-APP-07`, `BUG-APP-08`, `BUG-APP-15` |
| **Nhánh Git đề xuất** | `fix/p2-app-02` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-app/AGENTS.md`, `hotel-booking-app/DESIGN.md` |

---

## Hiện trạng & Lỗi liên quan
- **Mã lỗi:** `BUG-APP-04`, `BUG-APP-05`, `BUG-APP-06`, `BUG-APP-07`, `BUG-APP-08`, `BUG-APP-15` (`BA/01-AUDIT-REPORT.md`).
- **Thực tế codebase (`bd6a5f7`):**
  - `profile_screen.dart` gọi `POST file-upload/image` bị 404; **8/9 màn hình** nối cứng `${AppConfig.baseUrl}images/$fileName` làm vỡ 100% ảnh.
  - `FilterHotelScreen` gửi `page=1`, `pageSize`, `locationId=0` (bỏ sót 10 kết quả đầu & trả rỗng) và làm mất ngày/số khách khi sang Detail.
  - `ResetPasswordScreen` bị copy-paste nhầm UI `RegisterScreen`; `otp_verification_screen` race condition & thiếu `try/catch`/loading.
  - `HomeScreen` treo vĩnh viễn khi từ chối GPS; kiểm tra cứng HTTP `statusCode == 200` (gãy với `201 Created`); hardcode `"Demo Accommodation"`, `"4.5 km"`, đổi cứng `"Bình Dương" -> "Hồ Chí Minh"`.

## Yêu cầu triển khai (Roadmap Mục 2.5B & P2-APP-02)
1. **MinIO Media:** Xóa sạch logic ghép `${baseUrl}images/`, dùng `MediaUrlResolver` + `cached_network_image` + shimmer render trực tiếp full URL từ BE (thay ảnh fallback `.avif` lỗi bằng PNG/WebP chuẩn); đổi upload avatar sang `POST /api/v1/files/upload` (`bucket=AVATAR`).
2. **Search & Pagination 0-based:** Khởi tạo `page = 0`, gửi `size`, chỉ gửi `locationId` khi user chọn, dùng `data.hasNext` chống spam API cuối trang (kể cả `ReviewDetailScreen`); truyền xuyên suốt `checkInDate`, `checkOutDate`, `guests` từ Search/Filter -> RoomDetail -> Booking.
3. **Reset Password & OTP 6 số:** Xây dựng lại hoàn chỉnh UI/logic `ResetPasswordScreen` + whitelist `/reset-password` trong `GoRouter` + `OtpVerificationScreen` 6 số có `await`, `try/catch`, loading state & đếm ngược gửi lại 60s.
4. **GPS Fallback & HTTP 2xx:** Thêm thành phố mặc định fallback (TP. HCM) + màn chọn địa điểm thủ công trên header `HomeScreen`; chấp nhận `200 <= statusCode < 300` & `body['success'] == true`; xóa toàn bộ chuỗi hardcode và thay ô nhập ngày sinh bằng `showDatePicker`.

## Tiêu chí nghiệm thu (DoD)
- [ ] Ảnh hiển thị đúng 100% trên cả 9 màn hình và upload avatar MinIO thành công.
- [ ] Từ chối quyền GPS vẫn vào Home mượt mà; luồng Quên mật khẩu -> OTP 6 số -> Đặt lại mật khẩu chạy trọn vẹn.

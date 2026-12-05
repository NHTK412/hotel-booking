# [P2-APP-04] Tích hợp FCM Foreground/Background, Notification Center, Logout sạch & Dọn Memory Leaks

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-APP-04` |
| **Jira Key** | [HBV2-33](https://kira-dev-freelancer.atlassian.net/browse/HBV2-33) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows (04/01 – 17/01/2027) |
| **Loại / Ưu tiên / SP** | `Task` · `High` · `5 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-app` |
| **Lỗi BA liên quan** | `BUG-APP-11`, `BUG-APP-13`, `BUG-APP-14`, `BUG-APP-16` |
| **Nhánh Git đề xuất** | `feat/p2-app-04` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-app/AGENTS.md`, `hotel-booking-app/DESIGN.md` |

---

## Hiện trạng & Lỗi liên quan
- **Mã lỗi:** `BUG-APP-11`, `BUG-APP-13`, `BUG-APP-14`, `BUG-APP-16` (`BA/01-AUDIT-REPORT.md`), Roadmap `P2-APP-04`.
- **Thực tế codebase (`bd6a5f7`):**
  - FCM foreground chỉ gọi `print()`; không có màn hình lịch sử thông báo; `FcmService.logout()` là hàm rỗng; đăng xuất không gọi BE `/auth/logout`, không `GoogleSignIn().signOut()`, không `FirebaseAuth.instance.signOut()` -> rò rỉ thông báo chéo tài khoản.
  - `ShellRoute` làm mất sạch state khi đổi tab (HomeScreen gọi lại GPS/API liên tục); leak 11 `TextEditingController`; thiếu check `mounted`; tồn tại tệp rác (`data_location.csv`, `cls`, `accommodationTypeEnum.dart`) và nhiều typo tên file/class + mã màu hex 9 ký tự `0xFFF64BCE3`.

## Yêu cầu triển khai
1. **FCM & Notification Center:** Tích hợp `flutter_local_notifications` hiển thị banner thông báo foreground; xử lý tap thông báo ở cả 3 trạng thái (foreground/background/terminated) điều hướng thẳng tới chi tiết Booking; xây dựng màn hình **Hộp thư Thông báo** đồng bộ `/api/v1/notifications` (badge chưa đọc, đánh dấu đã đọc/đọc tất cả).
2. **Đăng xuất sạch:** Gọi `POST /api/v1/auth/logout` + `DELETE /api/v1/devices/{deviceId}` + `FirebaseAuth.instance.signOut()` + `GoogleSignIn().signOut()` + xóa `flutter_secure_storage` + reset Riverpod/Bloc state.
3. **State Tab, Memory Leaks & Vệ sinh mã nguồn:** Chuyển sang `StatefulShellRoute.indexedStack` giữ nguyên state 4 tab; bổ sung `dispose()` cho mọi controller/subscription và guard `if (!mounted) return;`; xóa sạch tệp rác (`data_location.csv`, `cls`, file rỗng), sửa mã màu 8 ký tự hex và chuẩn hóa đặt tên theo Dart Style Guide (`flutter_lints`).

## Tiêu chí nghiệm thu (DoD)
- [ ] Nhận và tap thông báo FCM mở đúng màn chi tiết Booking; đăng xuất tài khoản A rồi đăng nhập tài khoản B không còn nhận thông báo của A.
- [ ] Chuyển tab không reload lại Home; 0 memory leak controller; `flutter analyze` đạt 0 warnings/errors.

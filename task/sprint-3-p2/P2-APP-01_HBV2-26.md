# [P2-APP-01] Refactor Flutter sang Feature-first, Riverpod/Bloc, Dio Singleton Queue & Cấu hình iOS/Android

| Thuộc tính | Giá trị |
| :--- | :--- |
| **Mã Task (Roadmap)** | `P2-APP-01` |
| **Jira Key** | [HBV2-26](https://kira-dev-freelancer.atlassian.net/browse/HBV2-26) |
| **Epic** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) |
| **Sprint** | Sprint 3 — P2: BE High-Impact & Client Foundation (21/12/2026 – 03/01/2027) |
| **Loại / Ưu tiên / SP** | `Task` · `High` · `8 SP` |
| **Trạng thái** | `To Do` |
| **Thành phần (Repo)** | `hotel-booking-app` |
| **Lỗi BA liên quan** | `BUG-APP-01`, `BUG-APP-09`, `BUG-APP-11`, `BUG-APP-12`, `BUG-APP-14` |
| **Nhánh Git đề xuất** | `feat/p2-app-01` (tách từ `develop`) |
| **Tài liệu chuẩn bắt buộc** | `hotel-booking-app/AGENTS.md`, `hotel-booking-app/DESIGN.md` |

---

## Hiện trạng & Lỗi liên quan
- **Mã lỗi:** `BUG-APP-01`, `BUG-APP-09`, `BUG-APP-11`, `BUG-APP-12`, `BUG-APP-14` (`BA/01-AUDIT-REPORT.md`).
- **Thực tế codebase (`bd6a5f7`):** Toàn bộ 20 màn hình dùng `StatefulWidget` + `FutureBuilder`, không có DI, mỗi Service tạo mới `Dio()` (không timeout/retry), thậm chí nhiều màn hình gọi trực tiếp `Dio()`; ép kiểu JSON/Enum dễ crash; `GoRouter` tạo mới trong `build()`; lưu token bằng `SharedPreferences`; thiếu toàn bộ cấu hình quyền & scheme cho iOS (`Info.plist`, `GoogleService-Info.plist`); Android release ký bằng debug keystore.

## Yêu cầu triển khai (Roadmap P2-APP-01)
1. Tái cấu trúc thư mục theo **Feature-first Clean Architecture**: `lib/features/{auth,home,search,booking,payment,voucher,review,notification,profile}` + `lib/core/` với **Riverpod** (hoặc `flutter_bloc`) + **`get_it`** DI.
2. Áp dụng **`freezed` + `json_serializable`** cho toàn bộ DTO/Model (dùng `(as num?)?.toDouble()`, default value an toàn, enum `unknown` fallback cho đủ 7 trạng thái Booking & 5 trạng thái Payment).
3. Tạo **1 instance `Dio` Singleton** cấu hình `connectTimeout`/`receiveTimeout`, kiểm tra kết nối (`connectivity_plus`), `QueuedInterceptor` tự refresh token từ **`flutter_secure_storage`**, log chỉ bật ở `kDebugMode` và che `Authorization` header.
4. Di chuyển khởi tạo `GoRouter` ra ngoài `build()` kèm màn Splash bootstrap đọc SecureStorage (tránh nháy màn Login).
5. Hoàn thiện cấu hình quyền & URL schemes cho iOS (`Location`, `Photo Library`, `hotelbooking`, `zalopay`, `zalo`, Maps Key) và release signing config chuẩn cho Android.

## Tiêu chí nghiệm thu (DoD)
- [ ] `flutter analyze` đạt 0 errors; toàn bộ gọi mạng đi qua 1 Dio Singleton.
- [ ] Refresh token tự động chạy mượt khi gặp `401`; parse JSON với trạng thái mới hoặc trường null không crash.

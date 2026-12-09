# 📘 Biên Bản Nghiệm Thu & Giải Pháp Thiết Kế — Sprint 7 (`P4`: Hệ Thống Ví Nội Bộ, Double-Entry Ledger, Escrow & Hoa Hồng Động)

> Ghi chép đầy đủ quyết định kiến trúc, hạng mục triển khai, hợp đồng API và kết quả kiểm chứng tự động cho **Sprint 7 — Phase P4** (`HBV2-46` → `HBV2-54`) trên cả 3 nền tảng `hotel-booking-be`, `hotel-booking-fe` và `hotel-booking-app`.

---

## 1. Tổng Quan Sprint 7 & Các Quyết Định Kiến Trúc Đã Chốt (`/grill-me`)

| Hạng mục | Quyết định đã thống nhất |
| :--- | :--- |
| **Phạm vi Ví Cơ sở lưu trú** | Tách riêng theo từng **Cơ sở lưu trú** (`owner_type = ACCOMMODATION`, `owner_id = accommodationId`) — khớp 1-1 với `SelectHotel` trên Web Portal và tách bạch kế toán từng chi nhánh. |
| **Tỷ lệ Hoa hồng sàn (`Commission %`)** | **Cài đặt động bởi Quản trị viên sàn (Admin)**, lưu trong bảng `system_settings` (`PLATFORM_COMMISSION_PERCENT`, mặc định `10%`, hợp lệ `0% – 50%`) và ghi nhận `AuditLog` mỗi lần thay đổi. |
| **Thời điểm giải ngân Escrow** | **Quyết toán tức thì** ngay khi đơn chuyển trạng thái `CHECKED_OUT` (`pending_balance` → `available_balance` sau khi khấu trừ `% hoa hồng sàn` và ghi bút toán đối ứng vào Ví Sàn `PLATFORM`). |
| **Nguồn tiền Ví Khách & Hạn mức rút** | Nguồn tiền gồm **Hoàn tiền hủy phòng (`TieredRefundPolicy`)** và **Hoàn tiền Late Webhook**; khách có thể dùng để thanh toán 100% đơn đặt phòng mới (`provider = WALLET`) hoặc gửi yêu cầu rút tiền (tối thiểu **50.000 VNĐ** cho Khách hàng, **100.000 VNĐ** cho Cơ sở lưu trú). |
| **Phân quyền Ví Cơ sở** | `ROLE_HOST` và `ROLE_MANAGER` đều xem được số dư & sổ cái Ví Cơ sở; **chỉ Chủ khách sạn (`ROLE_HOST`)** (hoặc Admin) mới được tạo yêu cầu rút tiền về tài khoản ngân hàng. |

---

## 2. [P4-03 / HBV2-46] Backend: Double-Entry Ledger, Escrow Settlement & Rút Tiền 2 Bước

### Giải pháp đã triển khai (`hotel-booking-be`)
1. **Flyway Migration `V14` (`HBV2-47`):**
   - Tạo `src/main/resources/db/migration/V14__wallets_ledger_withdrawals_and_settings.sql` với 4 bảng:
     - `wallets`: `DECIMAL(15,2)`, `CHECK (available_balance >= 0 AND pending_balance >= 0 AND locked_balance >= 0)`, unique `(owner_type, owner_id)`, optimistic `@Version`.
     - `wallet_transactions`: Sổ cái bất biến (append-only) với `UNIQUE (idempotency_key)`, lưu đầy đủ `balance_before`, `balance_after`, `reference_type`, `reference_id`.
     - `withdrawal_requests`: Yêu cầu rút tiền 2 bước (`PENDING` → `APPROVED` / `REJECTED`), lưu `proof_image_url`, `admin_note`, `processed_by`.
     - `system_settings`: Seed idempotent `PLATFORM_COMMISSION_PERCENT = 10`.
2. **WalletService & Tích hợp Nghiệp vụ (`HBV2-48`, `HBV2-49`):**
   - Mọi thao tác cộng/trừ số dư dùng khóa bi quan `@Lock(LockModeType.PESSIMISTIC_WRITE)` (`SELECT ... FOR UPDATE`) kết hợp kiểm tra `idempotency_key` chống âm số dư và chống xử lý đúp.
   - **Escrow Hold:** Tự động gọi `holdEscrowForOnlineBooking` khi đơn Online thanh toán thành công qua VNPay IPN hoặc Ví nội bộ (`pending_balance += finalPrice`).
   - **Escrow Settlement:** Tự động gọi `settleEscrowOnCheckout` trong `BookingService.updateBookingStatus` khi chuyển `CHECKED_OUT` — ghi 3 bút toán Double-Entry (`ESCROW_RELEASE`, `COMMISSION_DEDUCT` trên Ví Cơ sở và `COMMISSION_DEDUCT / CREDIT` trên Ví Sàn `PLATFORM`).
   - **Hoàn tiền tức thì:** Tự động gọi `creditRefundToCustomerWallet` trong `RefundService.createRefundRecord` để cộng tiền vào `available_balance` của Ví Khách hàng và giải phóng Escrow tương ứng của Ví Cơ sở.
   - **Thanh toán bằng Ví:** Mở rộng `POST /api/payments/create-order` hỗ trợ `provider = "WALLET"`, trừ `available_balance` an toàn, chuyển `Booking -> CONFIRMED` tức thì và hold Escrow.
   - **Rút tiền 2 bước:** Tạo yêu cầu khóa `available_balance -> locked_balance`; Admin duyệt (kèm upload ảnh chứng từ chuyển khoản lên MinIO `hotel-public/withdrawals/...`) trừ `locked_balance`; Admin từ chối hoàn `locked_balance -> available_balance`; cả hai đều ghi `AuditLog`.
3. **Controllers & Kiểm thử (`HBV2-50`):**
   - Tạo `WalletController` (`/wallets/me/*`, `/wallets/accommodations/{id}/*`) và `AdminWalletController` (`/admin/wallets/withdrawals/*`, `/admin/wallets/settings/commission`).
   - Tạo `WalletServiceTest` (4 unit tests) và `WalletConcurrencyIntegrationTest` (Real MySQL Concurrency Test: **10 luồng đồng thời** trừ 400.000đ trên ví 1.000.000đ → đúng **2 thành công**, **8 bị chặn `INSUFFICIENT_WALLET_BALANCE`**, số dư còn chính xác `200.000đ`).

---

## 3. [P4-04 / HBV2-51] Web Portal & Mobile App: Giao Diện Ví, Sổ Cái & Duyệt Rút Tiền

### Giải pháp đã triển khai
1. **Web Portal (`hotel-booking-fe` — `HBV2-53`, `HBV2-54`):**
   - Tạo `src/services/WalletService.ts` kết nối toàn bộ API Ví & Hoa hồng.
   - Tạo `src/pages/manager/ManagerWalletPage.tsx` (`/host/wallet`): 3 thẻ KPI tách rõ *Số dư khả dụng*, *Số dư tạm giữ (Chờ khách trả phòng)*, *Đang chờ duyệt rút*; 2 tab *Sổ cái giao dịch* và *Lịch sử rút tiền*; Modal tạo yêu cầu rút tiền (chỉ mở cho `ROLE_HOST`/`ROLE_ADMIN`, ẩn/cảnh báo nhẹ với `ROLE_MANAGER` và chặn Lễ tân truy cập trong `Navigation.jsx`).
   - Tạo `src/pages/admin/AdminWithdrawalsPage.tsx` (`/admin/withdrawals`): thẻ cài đặt động `% hoa hồng sàn` (`0% – 50%`), bảng duyệt/từ chối yêu cầu rút tiền toàn sàn kèm upload ảnh chứng từ chuyển khoản lên MinIO và xem trước biên lai bằng `Image`.
2. **Mobile App (`hotel-booking-app` — `HBV2-52`):**
   - Tạo `lib/features/wallet/data/wallet_models.dart`, `wallet_repository.dart`, `wallet_screen.dart` (`/wallet`) và gắn lối vào **Ví của tôi** ngay đầu `ProfileScreen`.
   - Nâng cấp `PaymentScreen`: tự tải số dư Ví Khách hàng, cho chọn thanh toán giữa **VNPay** và **Ví nội bộ** (tự vô hiệu hóa nếu số dư chưa đủ; nếu chọn Ví thì thanh toán xác nhận `CONFIRMED` tức thì và mở thẳng `PaymentResultScreen` hiển thị QR Check-in).
   - Bổ sung unit test `WalletModel` & `WalletTransactionModel` trong `test/core_models_test.dart`.

---

## 4. Kết Quả Kiểm Chứng Chất Lượng (Quality Gates)

| Thành phần | Lệnh kiểm chứng | Kết quả |
| :--- | :--- | :---: |
| **Backend (`hotel-booking-be`)** | `.\mvnw.cmd test` | **PASS** — `198 / 198` tests (gồm Real MySQL Concurrency Test 10 luồng, Flyway `V1` → `V14`, JaCoCo 151 classes) |
| **Web Portal (`hotel-booking-fe`)** | `npx tsc --noEmit` · `npm run test` · `npm run build` | **PASS** — `0` lỗi TypeScript, `11 / 11` Vitest PASS, Vite build sạch (`3.36s`) |
| **Mobile App (`hotel-booking-app`)** | `flutter analyze --no-fatal-infos --no-fatal-warnings` & `flutter test` | **PASS** — `0 errors`, `7 / 7` tests PASS |

# Tài Liệu Bổ Sung: Ví Voucher, Tặng Mã Khuyến Mãi & Trợ Giá Mã Sàn

> **Phạm vi:** `hotel-booking-be` (Backend), `hotel-booking-fe` (Web Portal Admin/Quản lý cơ sở), `hotel-booking-app` (Mobile App Khách hàng).
> **Cập nhật:** 09/12/2026 — Áp dụng trên nhánh `feature/V2/develop-new-features`.

---

## 1. Tóm Tắt Nghiệp Vụ

### 1.1 Quy tắc áp dụng mã giảm giá trên mỗi đơn đặt phòng
- Mỗi đơn đặt phòng áp dụng **tối đa 1 mã voucher** (`MAX_VOUCHERS_PER_BOOKING = 1`): hoặc **mã toàn sàn (`PLATFORM`)**, hoặc **mã cơ sở lưu trú (`ACCOMMODATION`)**.
- Giá trị đơn làm căn cứ xét điều kiện (`minOrderValue`) và tính giảm giá là **tổng giá phòng sau ưu đãi niêm yết của loại phòng** (`discountedPrice`).

### 1.2 Tách nguồn chịu chi phí giảm giá & tính hoa hồng sàn
Hệ thống phân tách minh bạch nguồn chi phí khuyến mãi giữa **Sàn** và **Cơ sở lưu trú** trên sổ cái kép (`wallet_transactions`):

| Loại mã voucher | Ai chịu tiền giảm? | Công thức quyết toán khi trả phòng (`settleEscrowOnCheckout`) |
| :--- | :--- | :--- |
| **Mã cơ sở (`ACCOMMODATION`)** | Cơ sở lưu trú tự chịu | - Giải phóng Escrow (`ESCROW_RELEASE`): `+finalPrice`<br>- Hoa hồng sàn (`COMMISSION_DEDUCT`): `-finalPrice × commissionPercent`<br>- Cơ sở thực nhận: `finalPrice × (1 - commissionPercent)` |
| **Mã toàn sàn (`PLATFORM`)** | Sàn chịu (trợ giá từ ví sàn) | - Giải phóng Escrow (`ESCROW_RELEASE`): `+finalPrice`<br>- Trợ giá mã sàn (`PLATFORM_SUBSIDY`): `+voucherDiscount` (CREDIT Ví cơ sở, DEBIT Ví sàn)<br>- Hoa hồng sàn (`COMMISSION_DEDUCT`): `-(finalPrice + voucherDiscount) × commissionPercent`<br>- Cơ sở thực nhận: `(finalPrice + voucherDiscount) × (1 - commissionPercent)` |

**Ví dụ minh họa** *(Phòng `1,000,000 đ`, mã giảm `200,000 đ`, hoa hồng sàn `10%`)*:
- **Dùng mã cơ sở (`ACCOMMODATION`):** Khách trả `800,000 đ` → Sàn thu hoa hồng `80,000 đ` → Cơ sở nhận `720,000 đ`.
- **Dùng mã sàn (`PLATFORM`):** Khách trả `800,000 đ` → Khi trả phòng: Ví cơ sở nhận `+800,000 đ (ESCROW_RELEASE)` + `+200,000 đ (PLATFORM_SUBSIDY)` - `100,000 đ (COMMISSION_DEDUCT)` = **`900,000 đ`**. Ví sàn ghi nhận `-200,000 đ (PLATFORM_SUBSIDY)` và `+100,000 đ (COMMISSION_DEDUCT)`.
- **Trường hợp hủy đơn trước trả phòng:** Khách được hoàn theo chính sách trên đúng số tiền thực trả (`800,000 đ`), mã voucher được giải phóng lượt dùng (`RELEASED`), sàn không phát sinh chi phí trợ giá.

---

## 2. Cơ Sở Dữ Liệu (Flyway `V16`)

File migration: `hotel-booking-be/src/main/resources/db/migration/V16__user_vouchers_and_platform_subsidy.sql`

1. **Mở rộng enum `wallet_transactions.type`:** bổ sung giá trị `PLATFORM_SUBSIDY`.
2. **Tạo bảng `user_vouchers` (Ví voucher khách hàng):**
   - `user_voucher_id` (PK, AUTO_INCREMENT)
   - `user_id` (FK → `users.id`)
   - `voucher_id` (FK → `vouchers.voucher_id`)
   - `source` (`ENUM('CLAIMED', 'GIFTED')`): phân biệt mã khách tự nhập lưu (`CLAIMED`) và mã được sàn/cơ sở tặng (`GIFTED`).
   - `saved_at` (`DATETIME(6)`): thời điểm lưu/nhận mã.
   - Ràng buộc duy nhất `uk_user_vouchers_user_voucher (user_id, voucher_id)` chống lưu trùng.
   - Trạng thái sử dụng (`AVAILABLE` / `USED` / `EXPIRED` / `INACTIVE`) được tính động từ `vouchers` và `voucher_usages` → khi đơn bị hủy và hoàn lượt voucher, mã tự động khả dụng lại trong ví khách.

---

## 3. Hợp Đồng REST API

### 3.1 Endpoint mới bổ sung
| Method & Path | Quyền | Mô tả |
| :--- | :--- | :--- |
| `GET /api/vouchers/wallet` | Authenticated (Customer) | Lấy danh sách voucher trong ví của khách. Hỗ trợ query tùy chọn `accommodationId` và `orderAmount` để lọc đúng mã áp dụng được cho cơ sở đang đặt và trả về `eligibleForOrder`, `ineligibleReason`, `estimatedDiscount`. |
| `POST /api/vouchers/wallet/save` | Authenticated (Customer) | Body `{ "code": "SUMMER2026" }`. Kiểm tra mã tồn tại, còn hiệu lực, còn lượt và lưu vào ví (idempotent — nếu đã có thì trả lại bản ghi hiện tại). |
| `POST /api/vouchers/{id}/gift` | `ROLE_ADMIN`, `ROLE_HOST` (Manager cơ sở) | Body `{ "targetType": "FAVORITED_CUSTOMERS" \| "PAST_GUESTS" \| "ALL_CUSTOMERS" \| "SPECIFIC_EMAILS", "emails": [...] }`. Hỗ trợ tặng theo 4 nhóm đối tượng: (1) Khách đã thả tim yêu thích khách sạn, (2) Khách hàng cũ đã từng đặt phòng thành công (`CONFIRMED`/`CHECKED_IN`/`CHECKED_OUT`), (3) Tất cả khách hàng, (4) Danh sách email cụ thể. Tự động bỏ qua khách đã sở hữu mã và gửi thông báo in-app (`NotificationService`). |

### 3.2 Endpoint hiện có được tái sử dụng / mở rộng tương thích ngược
- `POST /api/vouchers`: Hỗ trợ **tự động sinh mã duy nhất** khi bỏ trống `code` (`VNT-XXXXXX` cho mã sàn, `HT{accommodationId}-XXXXXX` cho mã cơ sở, kiểm tra trùng qua `existsByCodeIgnoreCase`) để tránh lỗi `UNIQUE` khi nhiều cơ sở cùng tạo mã; vẫn cho phép tùy chọn nhập mã chiến dịch thủ công (validate regex `^[A-Z0-9_-]+$` và báo lỗi 409 rõ ràng nếu trùng).
- `POST /api/vouchers/validate`: Xác thực & tính mức giảm cho cả mã chọn từ ví lẫn mã khách nhập tay trực tiếp (chưa có trong ví).
- `POST /api/bookings`: Nhận trường tùy chọn `voucherCode`.
- `GET /api/room-types/{id}` (`RoomTypeDetailDTO`): Bổ sung field tùy chọn `accommodationId` (tương thích ngược) để Mobile App truyền chính xác cơ sở lưu trú sang màn hình thanh toán.

---

## 4. Giao Diện & Luồng Sử Dụng

### 4.1 Web Portal (`hotel-booking-fe`)
- **Trang Quản lý Voucher** (`AdminVouchersPage.tsx` & `ManagerVouchersPage.tsx`):
  - **Tạo Voucher an toàn:** Mặc định bật **Tự động tạo mã duy nhất** (`VNT-XXXXXX` / `HT{id}-XXXXXX`) để tránh lỗi trùng `UNIQUE`; vẫn có công tắc chuyển sang tự nhập mã chiến dịch nếu cần.
  - **Tặng vào ví khách:** Trên mỗi mã đang **Đang áp dụng**, menu thao tác có mục **`Tặng vào ví khách`** với 4 nhóm đối tượng: **Khách đã yêu thích (thả tim) khách sạn**, **Khách hàng cũ đã từng đặt phòng**, **Tất cả khách hàng**, hoặc **Danh sách email cụ thể** — kèm báo cáo kết quả chi tiết (số khách nhận thành công, số khách bỏ qua do đã có, email không tồn tại).
- **Lịch sử ví (`WalletService.ts`):** Bổ sung nhãn hiển thị tiếng Việt cho giao dịch `PLATFORM_SUBSIDY` (*"Trợ giá mã khuyến mãi sàn"*).

### 4.2 Mobile App (`hotel-booking-app`)
- **Màn hình `Ví voucher` (`/voucher-wallet`):**
  - Truy cập từ mục **`Ví voucher`** trong trang Cá nhân (`ProfileScreen`).
  - Có thanh nhập mã để lưu nhanh vào ví (`POST /api/vouchers/wallet/save`) và 2 tab **`Có thể dùng`** / **`Đã dùng / Hết hạn`** (hiển thị nhãn `Mã của sàn` / tên khách sạn và nhãn `Được tặng` nếu nhận từ chương trình tặng mã).
- **Màn hình `Xác nhận & thanh toán` (`PaymentScreen`):**
  - Card **`Mã giảm giá`** hỗ trợ đồng thời 2 cách:
    1. Bấm **`Chọn từ ví`** để mở Bottom Sheet chọn nhanh các mã khả dụng trong ví (đã lọc theo khách sạn & giá trị đơn hiện tại).
    2. **Nhập mã trực tiếp** để áp dụng ngay mã chưa có trong ví; sau khi áp dụng thành công có nút **`Lưu ví`** gọn nhẹ để lưu lại nếu muốn.
  - Tự động hiển thị dòng `Mã giảm giá (CODE)` ở thanh tổng tiền, trừ vào `Tổng thanh toán`, cập nhật điều kiện số dư Ví nội bộ và gửi `voucherCode` lên `POST /api/bookings`.

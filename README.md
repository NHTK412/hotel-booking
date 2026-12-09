# Hotel Booking — Hệ Thống Đặt Phòng & Vận Hành Khách Sạn

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Java](https://img.shields.io/badge/Java-21-orange.svg?logo=openjdk&logoColor=white)](https://openjdk.org/)
[![Spring Boot](https://img.shields.io/badge/Spring%20Boot-4.0-6DB33F.svg?logo=springboot&logoColor=white)](https://spring.io/projects/spring-boot)
[![React](https://img.shields.io/badge/React-19-61DAFB.svg?logo=react&logoColor=black)](https://react.dev/)
[![TypeScript](https://img.shields.io/badge/TypeScript-Strict-3178C6.svg?logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![Flutter](https://img.shields.io/badge/Flutter-Dart%203.10-02569B.svg?logo=flutter&logoColor=white)](https://flutter.dev/)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1.svg?logo=mysql&logoColor=white)](https://www.mysql.com/)
[![Redis](https://img.shields.io/badge/Redis-7-DC382D.svg?logo=redis&logoColor=white)](https://redis.io/)
[![MinIO](https://img.shields.io/badge/MinIO-S3%20Storage-C72E49.svg?logo=minio&logoColor=white)](https://min.io/)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED.svg?logo=docker&logoColor=white)](https://www.docker.com/)

**Hotel Booking** là một hệ thống đặt phòng và quản lý vận hành khách sạn gồm 3 phần: **ứng dụng di động cho khách hàng**, **cổng web cho đội ngũ vận hành** (lễ tân, quản lý cơ sở, quản trị viên) và **máy chủ API xử lý nghiệp vụ**. Dự án mô phỏng đầy đủ quy trình thực tế từ lúc khách tìm phòng, áp mã giảm giá, thanh toán trực tuyến, nhận mã QR check-in cho đến khi lễ tân đón khách, đối soát ví và quản trị viên duyệt doanh thu.

---

## Mục Lục

- [Cách Hệ Thống Hoạt Động](#cách-hệ-thống-hoạt-động)
- [Các Thành Phần Trong Dự Án](#các-thành-phần-trong-dự-án)
- [Tính Năng Theo 4 Vai Trò](#tính-năng-theo-4-vai-trò)
- [Chạy Thử Toàn Bộ Hệ Thống](#chạy-thử-toàn-bộ-hệ-thống)
- [Tài Khoản Dùng Thử (`MOCK_DATA`)](#tài-khoản-dùng-thử-mock_data)
- [Các Bài Toán Kỹ Thuật Đã Giải Quyết](#các-bài-toán-kỹ-thuật-đã-giải-quyết)
- [Ảnh Chụp Màn Hình](#ảnh-chụp-màn-hình)
- [Giấy Phép](#giấy-phép)

---

## Cách Hệ Thống Hoạt Động

```mermaid
flowchart LR
    subgraph Users["Người dùng"]
        Guest["Khách hàng"]
        Staff["Lễ tân · Quản lý · Quản trị viên"]
    end

    subgraph Apps["Giao diện sử dụng"]
        Mobile["Ứng dụng di động\n(Flutter)"]
        Web["Cổng quản trị Web\n(React)"]
    end

    subgraph Server["Máy chủ xử lý"]
        API["Backend API\n(Spring Boot)"]
    end

    subgraph Services["Lưu trữ & Dịch vụ bên ngoài"]
        DB[("MySQL\nDữ liệu nghiệp vụ")]
        Cache[("Redis\nPhiên đăng nhập & Cache")]
        Storage[("MinIO\nLưu trữ hình ảnh")]
        External["VNPay · Firebase · Email\nThanh toán · Thông báo · OTP"]
    end

    Guest --> Mobile --> API
    Staff --> Web --> API
    API --> DB
    API --> Cache
    API --> Storage
    API --> External
```

---

## Các Thành Phần Trong Dự Án

| Thành phần | Kho mã nguồn | Công nghệ chính | Nhiệm vụ |
| :--- | :--- | :--- | :--- |
| **Backend API** | [`hotel-booking-be`](hotel-booking-be) · [GitHub](https://github.com/NHTK412/hotel-booking-be) | Spring Boot, MySQL, Redis, MinIO, VNPay, Firebase | Xử lý toàn bộ nghiệp vụ đặt phòng, giữ chỗ, thanh toán, ví điện tử, mã giảm giá và phân quyền. |
| **Web Portal** | [`hotel-booking-fe`](hotel-booking-fe) · [GitHub](https://github.com/NHTK412/hotel_booking_fe) | React, TypeScript, Ant Design, Tailwind CSS, Leaflet | Giao diện web cho **Quản trị viên**, **Quản lý cơ sở** và **Lễ tân** vận hành hằng ngày. |
| **Mobile App** | [`hotel-booking-app`](hotel-booking-app) · [GitHub](https://github.com/NHTK412/hotel-booking-app) | Flutter, Riverpod, GoRouter, OpenStreetMap, Firebase | Ứng dụng di động giúp **Khách hàng** tìm khách sạn, đặt phòng, thanh toán và check-in bằng mã QR. |

> Xem hướng dẫn cài đặt và chi tiết kỹ thuật riêng trong `README.md` của từng thư mục con.

---

## Tính Năng Theo 4 Vai Trò

| Vai trò | Sử dụng trên | Những việc có thể làm |
| :--- | :--- | :--- |
| **Khách hàng** | Mobile App | Tìm khách sạn theo 34 tỉnh/thành phố hoặc xem trên bản đồ; đặt phòng (được giữ chỗ 15 phút để thanh toán); lưu và áp mã giảm giá từ **Ví Voucher**; thanh toán qua **VNPay** hoặc **Ví nội bộ**; nhận **mã QR Check-in** xem được cả khi không có mạng; hủy phòng được hoàn tiền theo mốc thời gian; viết đánh giá và nhận thông báo đẩy. |
| **Lễ tân** | Web Portal (`/reception`) | Xem danh sách khách sắp đến và sắp trả phòng trong ngày; quét **mã QR Check-in** để xác nhận khách nhận phòng; tạo đơn trực tiếp cho khách vãng lai tại quầy (**Walk-in**); đánh dấu khách không đến (**No-Show**); tiếp nhận phản hồi riêng của khách đang lưu trú qua mã QR tại phòng. |
| **Quản lý cơ sở** | Web Portal (`/manager`) | Xem biểu đồ doanh thu và tỷ lệ lấp đầy phòng; quản lý thông tin khách sạn, hạng phòng, số phòng thực tế, ảnh phòng và tài khoản lễ tân; tạo mã giảm giá riêng cho khách sạn; theo dõi số dư **Ví cơ sở** và gửi yêu cầu rút tiền; xem đánh giá và phản hồi từ khách. |
| **Quản trị viên** | Web Portal (`/admin`) | Duyệt hồ sơ khách sạn mới đăng ký; quản lý tài khoản người dùng; phát hành mã giảm giá toàn sàn (có ngân sách trợ giá); đối soát yêu cầu hoàn tiền và duyệt lệnh rút tiền của chủ khách sạn; cài đặt tỷ lệ hoa hồng; kiểm duyệt đánh giá và xem lịch sử thao tác quản trị. |

---

## Chạy Thử Toàn Bộ Hệ Thống

### Yêu cầu
- Đã cài đặt **Git** và **Docker** (kèm Docker Compose).

### Các bước thực hiện

```bash
# 1. Tải mã nguồn repo gốc kèm cả 3 dự án con
git clone --recursive https://github.com/NHTK412/hotel-booking.git
cd hotel-booking

# 2. Tạo file cấu hình từ file mẫu
cp .env.example .env
```

Mở file `.env` và điền các mật khẩu/khóa bí mật cần thiết (`MYSQL_ROOT_PASSWORD`, `MYSQL_PASSWORD`, `MINIO_ROOT_PASSWORD`, `JWT_SECRET_KEY`, `ACCOUNT_ADMIN_PASSWORD`, `ACCOUNT_DEFAULT_PASSWORD`).
- Nếu muốn có sẵn dữ liệu khách sạn, phòng và tài khoản mẫu để trải nghiệm ngay, đổi `MOCK_DATA=true`.

```bash
# 3. Khởi động toàn bộ dịch vụ (CSDL, Redis, MinIO, Backend, Web Portal)
docker compose up -d --build
```

Sau khi chạy xong, mở trình duyệt tại:
- **Cổng Web (Admin / Quản lý / Lễ tân):** `http://localhost:3000`
- **Tài liệu API (Swagger UI):** `http://localhost:8080/api/swagger-ui.html`
- **Kiểm tra trạng thái máy chủ:** `http://localhost:8080/api/actuator/health`
- **Quản lý ảnh (MinIO Console):** `http://localhost:9001`

> Dừng hệ thống: `docker compose down` (thêm `-v` nếu muốn xóa dữ liệu cũ trong Docker volume).

---

## Tài Khoản Dùng Thử (`MOCK_DATA`)

Khi bật `MOCK_DATA=true` trên cơ sở dữ liệu trống, hệ thống tự tạo sẵn 3 khách sạn mẫu (Đà Nẵng, Đà Lạt, TP.HCM), 6 hạng phòng, 18 phòng, voucher và các tài khoản cho đủ 4 vai trò (tự bỏ qua nếu dữ liệu đã tồn tại để tránh tạo trùng):

| Vai trò | Email | Mật khẩu mặc định | Nơi đăng nhập |
| :--- | :--- | :--- | :--- |
| **Quản trị viên** | `admin@hotelbooking.local` | Giá trị `ACCOUNT_ADMIN_PASSWORD` trong `.env` | Web Portal (`/admin`) |
| **Quản lý (Đà Nẵng)** | `manager.danang@hotelbooking.local` | `Demo@123456` *(hoặc `MOCK_DATA_PASSWORD`)* | Web Portal (`/manager`) |
| **Quản lý (Đà Lạt & TP.HCM)** | `manager.saigon@hotelbooking.local` | `Demo@123456` *(hoặc `MOCK_DATA_PASSWORD`)* | Web Portal (`/manager`) |
| **Lễ tân (Đà Nẵng)** | `staff.danang@hotelbooking.local` | `Demo@123456` *(hoặc `MOCK_DATA_PASSWORD`)* | Web Portal (`/reception`) |
| **Khách hàng** | `customer.demo@hotelbooking.local` | `Demo@123456` *(hoặc `MOCK_DATA_PASSWORD`)* | Mobile App |

---

## Các Bài Toán Kỹ Thuật Đã Giải Quyết

Phần này tóm tắt cách hệ thống xử lý các tình huống dễ gây lỗi trong thực tế (dành cho đội ngũ kỹ thuật tham khảo):

| Bài toán thực tế | Cách hệ thống xử lý |
| :--- | :--- |
| **Hai khách cùng đặt phòng cuối cùng tại cùng một giây** | Khóa trực tiếp dòng dữ liệu phòng trống trong CSDL (`SELECT ... FOR UPDATE SKIP LOCKED`), giữ chỗ tối đa 15 phút và dùng **ShedLock** để tác vụ tự động hủy đơn quá hạn không chạy trùng khi có nhiều máy chủ. |
| **Cổng thanh toán gửi thông báo kết quả nhiều lần hoặc gửi trễ** | Xác thực chữ ký `HMAC-SHA512` từ VNPay, kiểm tra trạng thái đơn trước khi ghi nhận (**Idempotency**) và xử lý an toàn trường hợp thông báo đến sau khi hết hạn giữ chỗ. |
| **Sai lệch tiền tệ, hoàn tiền và chia doanh thu** | Dùng kiểu `BigDecimal` cho mọi phép tính tiền; áp dụng **máy trạng thái** cho đơn đặt phòng (7 trạng thái) và thanh toán (5 trạng thái); hạch toán tiền vào/ra qua sổ cái ví (**Ledger**) và tách riêng phần trợ giá sàn. |
| **Bảo mật phiên đăng nhập & ngăn xem trộm dữ liệu người khác** | Xác thực Google qua Firebase ID Token phía máy chủ; giới hạn số lần gửi OTP bằng Redis; xoay vòng Refresh Token theo thiết bị và thu hồi ngay khi đăng xuất; kiểm tra quyền sở hữu tài nguyên (chống **IDOR**) theo đúng 4 vai trò. |
| **Theo dõi sự cố và đảm bảo chất lượng mã nguồn** | Gắn mã truy vết (`X-Trace-Id`) cho từng yêu cầu, tự động che thông tin nhạy cảm (email, SĐT, mật khẩu, token) trong log; kiểm thử tự động trên cả 3 nền tảng (Testcontainers, Vitest, Playwright, Flutter Test) và có kịch bản kiểm tra tải & sao lưu tại [docs/ops-sla-backup-rto-rpo.md](docs/ops-sla-backup-rto-rpo.md). |

---

## Ảnh Chụp Màn Hình

| Cổng Quản Trị (Admin) | Cổng Quản Lý Cơ Sở (Manager) |
| :---: | :---: |
| ![Admin Dashboard](docs/screenshots/web-admin-dashboard.png) | ![Manager Portal](docs/screenshots/web-manager-portal.png) |

| Cổng Lễ Tân (Receptionist) | Ứng Dụng Khách Hàng (Mobile App) |
| :---: | :---: |
| ![Receptionist Portal](docs/screenshots/web-reception-portal.png) | ![Mobile Customer App](docs/screenshots/mobile-customer-flow.png) |

---

## Giấy Phép

Dự án được phát hành theo giấy phép **MIT**. Xem chi tiết tại tệp [LICENSE](LICENSE).

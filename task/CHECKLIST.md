# 📋 BẢNG CHECKLIST TOÀN BỘ TASK NÂNG CẤP HOTEL BOOKING v2.0

> Đồng bộ 1-1 với tài liệu BA ([01-AUDIT-REPORT.md](../BA/01-AUDIT-REPORT.md), [02-SRS-HOTEL-BOOKING.md](../BA/02-SRS-HOTEL-BOOKING.md), [03-UPGRADE-ROADMAP.md](../BA/03-UPGRADE-ROADMAP.md)) và Jira Board [HBV2](https://kira-dev-freelancer.atlassian.net/jira/software/projects/HBV2/boards/4) (`kira-dev-freelancer.atlassian.net`).

## Tổng quan Tiến độ

| Sprint | Phase / Epic | Số Task | Story Points | Trạng thái |
| :--- | :---: | :---: | :---: | :---: |
| **Sprint 1 — P0: Security, Git Sync, Flyway & Docker** | [HBV2-1](https://kira-dev-freelancer.atlassian.net/browse/HBV2-1) | `8` | `42 SP` | `8 / 8 (DONE)` |
| **Sprint 2 — P1: MinIO, Anti-Overbooking & Payment/Refund** | [HBV2-2](https://kira-dev-freelancer.atlassian.net/browse/HBV2-2) | `7` | `47 SP` | `7 / 7 (DONE)` |
| **Sprint 3 — P2: BE High-Impact & Client Foundation** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) | `7` | `44 SP` | `7 / 7 (DONE)` |
| **Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows** | [HBV2-3](https://kira-dev-freelancer.atlassian.net/browse/HBV2-3) | `7` | `50 SP` | `7 / 7 (DONE)` |
| **Sprint 5 — P3: Testcontainers (>=75%), Observability & CI/CD** | [HBV2-4](https://kira-dev-freelancer.atlassian.net/browse/HBV2-4) | `4` | `26 SP` | `4 / 4 (DONE)` |
| **Sprint 6 — P4: Chuyển đổi Cổng Thanh toán (ZaloPay → VNPay)** | [HBV2-38](https://kira-dev-freelancer.atlassian.net/browse/HBV2-38) | `2` | `8 SP` | `2 / 2 (DONE)` |
| **Sprint 7 — P4: Hệ thống Ví Nội Bộ (Customer & Accommodation Wallet)** | [HBV2-38](https://kira-dev-freelancer.atlassian.net/browse/HBV2-38) | `2` | `13 SP` | `2 / 2 (DONE)` |
| **Sprint 8 — P4: Đặt Phòng Tại Quầy (Walk-in PMS-lite) & Phản Hồi QR Nội Bộ** | [HBV2-38](https://kira-dev-freelancer.atlassian.net/browse/HBV2-38) | `3` | `15 SP` | `0 / 3 (TODO)` |
| **TỔNG CỘNG** | **P0 → P4** | **40 tasks** | **245 SP** | **`37 / 40` (92.5%)** |

---

## Sprint 1 — P0: Security, Git Sync, Flyway & Docker *(23/11 – 06/12/2026)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Lỗi BA giải quyết | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P0-01** | [HBV2-5](https://kira-dev-freelancer.atlassian.net/browse/HBV2-5) | `Task` | `Highest` | `5` | `hotel-booking-be`, `hotel-booking-fe`, `hotel-booking-app` | `BUG-BE-01`, `BUG-FE-11`, `BUG-APP-01` | [P0-01](sprint-1-p0/P0-01_HBV2-5.md) — Thu hồi Secret & Làm sạch Lịch sử Git (Zero-Secret Policy) |
| `[x]` | **P0-02** | [HBV2-6](https://kira-dev-freelancer.atlassian.net/browse/HBV2-6) | `Bug` | `Highest` | `3` | `hotel-booking-be`, `hotel-booking-fe` | `BUG-FE-01`, `BUG-FE-02` | [P0-02](sprint-1-p0/P0-02_HBV2-6.md) — Hợp nhất nhánh FE (origin/feat/login-ui @ da49fa9) & Rà soát nhánh BE về develop |
| `[x]` | **P0-03** | [HBV2-7](https://kira-dev-freelancer.atlassian.net/browse/HBV2-7) | `Bug` | `Highest` | `5` | `hotel-booking-be`, `hotel-booking-app` | `BUG-BE-02`, `BUG-APP-02` | [P0-03](sprint-1-p0/P0-03_HBV2-7.md) — Vá Account Takeover — Bắt buộc Verify Firebase OAuth ID Token (BE & App) |
| `[x]` | **P0-04** | [HBV2-8](https://kira-dev-freelancer.atlassian.net/browse/HBV2-8) | `Bug` | `Highest` | `5` | `hotel-booking-be`, `hotel-booking-app` | `BUG-BE-03`, `BUG-BE-13`, `BUG-APP-02` | [P0-04](sprint-1-p0/P0-04_HBV2-8.md) — Vá Account Takeover — OTP 6 số, Redis Rate Limit & Reset Password JSON Body |
| `[x]` | **P0-05** | [HBV2-9](https://kira-dev-freelancer.atlassian.net/browse/HBV2-9) | `Task` | `Highest` | `8` | `hotel-booking-be`, `hotel-booking-fe`, `hotel-booking-app` | `BUG-BE-13`, `BUG-BE-16`, `BUG-FE-06`, `BUG-FE-11`, `BUG-APP-02` | [P0-05](sprint-1-p0/P0-05_HBV2-9.md) — Chuẩn hóa JWT Lifecycle, Multi-Device Refresh Rotation & Logout thật (BE/FE/App) |
| `[x]` | **P0-06** | [HBV2-10](https://kira-dev-freelancer.atlassian.net/browse/HBV2-10) | `Bug` | `Highest` | `8` | `hotel-booking-be` | `BUG-BE-04`, `BUG-BE-05`, `BUG-BE-14`, `BUG-BE-17` | [P0-06](sprint-1-p0/P0-06_HBV2-10.md) — Vá toàn bộ IDOR & Siết chặt RBAC 4 vai trò (Admin / Manager / Receptionist / Customer) |
| `[x]` | **P0-07** | [HBV2-11](https://kira-dev-freelancer.atlassian.net/browse/HBV2-11) | `Bug` | `High` | `3` | `hotel-booking-be` | `BUG-BE-12`, `BUG-BE-14`, `BUG-BE-25` | [P0-07](sprint-1-p0/P0-07_HBV2-11.md) — Fix GlobalExceptionHandler (403 vs 500), ErrorResponse chuẩn & Hardening Prod |
| `[x]` | **P0-08** | [HBV2-12](https://kira-dev-freelancer.atlassian.net/browse/HBV2-12) | `Task` | `Highest` | `5` | `hotel-booking-be` | `BUG-BE-20`, `BUG-BE-21` | [P0-08](sprint-1-p0/P0-08_HBV2-12.md) — Thiết lập Flyway Baseline (V1) & Docker Compose (MySQL 8 + Redis 7 + MinIO) |

---

## Sprint 2 — P1: MinIO, Anti-Overbooking & Payment/Refund *(07/12 – 20/12/2026)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Lỗi BA giải quyết | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P1-01** | [HBV2-13](https://kira-dev-freelancer.atlassian.net/browse/HBV2-13) | `Task` | `Highest` | `8` | `hotel-booking-be` | `BUG-BE-11`, `BUG-BE-15`, `BUG-BE-16`, `BUG-BE-26` | [P1-01](sprint-2-p1/P1-01_HBV2-13.md) — Triển khai MinIO Object Storage thay Cloudinary, Media Lifecycle (V3) & Fix CRUD Ảnh |
| `[x]` | **P1-02** | [HBV2-14](https://kira-dev-freelancer.atlassian.net/browse/HBV2-14) | `Task` | `Highest` | `8` | `hotel-booking-be` | `BUG-BE-07` | [P1-02](sprint-2-p1/P1-02_HBV2-14.md) — Chống Overbooking bằng Pessimistic Lock (SELECT ... FOR UPDATE SKIP LOCKED) |
| `[x]` | **P1-03** | [HBV2-15](https://kira-dev-freelancer.atlassian.net/browse/HBV2-15) | `Bug` | `Highest` | `5` | `hotel-booking-be` | `BUG-BE-08`, `BUG-BE-19` | [P1-03](sprint-2-p1/P1-03_HBV2-15.md) — Chuẩn hóa giờ 14:00/12:00, Hold 15 phút, ShedLock (V5) & Fix Bug Cron/Report |
| `[x]` | **P1-04** | [HBV2-16](https://kira-dev-freelancer.atlassian.net/browse/HBV2-16) | `Task` | `Highest` | `5` | `hotel-booking-be` | `BUG-BE-10` | [P1-04](sprint-2-p1/P1-04_HBV2-16.md) — Khóa Booking State Machine (7 trạng thái) & Payment State Machine (V2) |
| `[x]` | **P1-05** | [HBV2-17](https://kira-dev-freelancer.atlassian.net/browse/HBV2-17) | `Story` | `High` | `5` | `hotel-booking-be` | `BUG-BE-10` | [P1-05](sprint-2-p1/P1-05_HBV2-17.md) — Triển khai Chính sách Hủy theo bậc (Tiered Refund Policy) & Module Hoàn tiền |
| `[x]` | **P1-06** | [HBV2-18](https://kira-dev-freelancer.atlassian.net/browse/HBV2-18) | `Task` | `Highest` | `8` | `hotel-booking-be` | `BUG-BE-05`, `BUG-BE-06`, `BUG-BE-24`, `BUG-BE-26` | [P1-06](sprint-2-p1/P1-06_HBV2-18.md) — Payment Strategy Pattern, ZaloPay Idempotency & Bảo vệ Late Webhook |
| `[x]` | **P1-07** | [HBV2-19](https://kira-dev-freelancer.atlassian.net/browse/HBV2-19) | `Task` | `High` | `8` | `hotel-booking-be` | `BUG-BE-09`, `BUG-BE-18`, `BUG-BE-20`, `BUG-BE-22`, `BUG-BE-23`, `BUG-BE-26` | [P1-07](sprint-2-p1/P1-07_HBV2-19.md) — Chuẩn hóa BigDecimal, discountPercent (0-100%), PagedResponse (0-based) & Tối ưu Query |

---

## Sprint 3 — P2: BE High-Impact & Client Foundation *(21/12/2026 – 03/01/2027)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Lỗi BA giải quyết | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P2-BE-01** | [HBV2-20](https://kira-dev-freelancer.atlassian.net/browse/HBV2-20) | `Story` | `High` | `8` | `hotel-booking-be` | Nâng cấp v2.0 (SRS/Roadmap) | [P2-BE-01](sprint-3-p2/P2-BE-01_HBV2-20.md) — Xây dựng Module Voucher / Promotion (Platform & Accommodation + Atomic Quota) |
| `[x]` | **P2-BE-02** | [HBV2-21](https://kira-dev-freelancer.atlassian.net/browse/HBV2-21) | `Story` | `Medium` | `5` | `hotel-booking-be` | Nâng cấp v2.0 (SRS/Roadmap) | [P2-BE-02](sprint-3-p2/P2-BE-02_HBV2-21.md) — Xây dựng Module Notification History (DB + FCM + API Read/Unread) |
| `[x]` | **P2-BE-03** | [HBV2-22](https://kira-dev-freelancer.atlassian.net/browse/HBV2-22) | `Story` | `High` | `5` | `hotel-booking-be` | `BUG-BE-20` | [P2-BE-03](sprint-3-p2/P2-BE-03_HBV2-22.md) — Xây dựng Immutable Audit Log (V4) & Chuẩn hóa Soft Delete (deletedAt/deletedBy) |
| `[x]` | **P2-BE-04** | [HBV2-23](https://kira-dev-freelancer.atlassian.net/browse/HBV2-23) | `Task` | `High` | `5` | `hotel-booking-be` | `BUG-BE-22`, `BUG-BE-24` | [P2-BE-04](sprint-3-p2/P2-BE-04_HBV2-23.md) — Kích hoạt Redis Caching & Spring Internal Domain Events (@TransactionalEventListener + @Async) |
| `[x]` | **P2-BE-05** | [HBV2-24](https://kira-dev-freelancer.atlassian.net/browse/HBV2-24) | `Story` | `High` | `5` | `hotel-booking-be` | `BUG-BE-25`, `BUG-APP-02`, `BUG-APP-03` | [P2-BE-05](sprint-3-p2/P2-BE-05_HBV2-24.md) — Hoàn thiện API Admin Approval/Multi-Host, Payment Status Polling & Signed QR HMAC |
| `[x]` | **P2-FE-01** | [HBV2-25](https://kira-dev-freelancer.atlassian.net/browse/HBV2-25) | `Task` | `High` | `8` | `hotel-booking-fe` | `BUG-FE-04`, `BUG-FE-05`, `BUG-FE-06`, `BUG-FE-11`, `BUG-FE-12`, `BUG-FE-13`, `BUG-FE-15` | [P2-FE-01](sprint-3-p2/P2-FE-01_HBV2-25.md) — Migrate Web FE (từ base da49fa9) sang TypeScript strict, TanStack Query v5, RHF/Zod & Auth Queue |
| `[x]` | **P2-APP-01** | [HBV2-26](https://kira-dev-freelancer.atlassian.net/browse/HBV2-26) | `Task` | `High` | `8` | `hotel-booking-app` | `BUG-APP-01`, `BUG-APP-09`, `BUG-APP-11`, `BUG-APP-12`, `BUG-APP-14` | [P2-APP-01](sprint-3-p2/P2-APP-01_HBV2-26.md) — Refactor Flutter sang Feature-first, Riverpod/Bloc, Dio Singleton Queue & Cấu hình iOS/Android |

---

## Sprint 4 — P2: Multi-Role Web Portal & Mobile Customer Flows *(04/01 – 17/01/2027)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Lỗi BA giải quyết | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P2-FE-02** | [HBV2-27](https://kira-dev-freelancer.atlassian.net/browse/HBV2-27) | `Bug` | `Highest` | `8` | `hotel-booking-fe` | `BUG-FE-03`, `BUG-FE-04`, `BUG-FE-07`, `BUG-FE-08`, `BUG-FE-09`, `BUG-FE-10` | [P2-FE-02](sprint-4-p2/P2-FE-02_HBV2-27.md) — Đồng bộ Web FE với API /api/v1: Sửa Endpoints lệch, Nối nút Booking, Phân trang & Upload MinIO |
| `[x]` | **P2-FE-03A** | [HBV2-28](https://kira-dev-freelancer.atlassian.net/browse/HBV2-28) | `Story` | `High` | `8` | `hotel-booking-fe` | `BUG-FE-11` | [P2-FE-03A](sprint-4-p2/P2-FE-03A_HBV2-28.md) — Hoàn thiện Web Admin Portal (/admin/*): Duyệt KS, Voucher toàn sàn, Đối soát Refund & Audit Logs |
| `[x]` | **P2-FE-03B** | [HBV2-29](https://kira-dev-freelancer.atlassian.net/browse/HBV2-29) | `Story` | `High` | `8` | `hotel-booking-fe` | `BUG-FE-09`, `BUG-FE-11`, `BUG-FE-14` | [P2-FE-03B](sprint-4-p2/P2-FE-03B_HBV2-29.md) — Hoàn thiện Web Host/Manager Portal (/manager/*): KPI Dashboard, CRUD KS/Phòng/Nhân sự, Voucher & Review |
| `[x]` | **P2-FE-03C** | [HBV2-30](https://kira-dev-freelancer.atlassian.net/browse/HBV2-30) | `Story` | `High` | `5` | `hotel-booking-fe` | `BUG-FE-11`, `BUG-FE-14`, `BUG-FE-15` | [P2-FE-03C](sprint-4-p2/P2-FE-03C_HBV2-30.md) — Xây dựng Web Receptionist Portal (/reception/*): Lịch Check-in/out, Quét QR, No-Show & Responsive UX |
| `[x]` | **P2-APP-02** | [HBV2-31](https://kira-dev-freelancer.atlassian.net/browse/HBV2-31) | `Bug` | `Highest` | `8` | `hotel-booking-app` | `BUG-APP-04`, `BUG-APP-05`, `BUG-APP-06`, `BUG-APP-07`, `BUG-APP-08`, `BUG-APP-15` | [P2-APP-02](sprint-4-p2/P2-APP-02_HBV2-31.md) — Đồng bộ Contract v2.0 trên Mobile: Ảnh MinIO, Pagination 0-based, Search, ResetPassword & GPS Fallback |
| `[x]` | **P2-APP-03** | [HBV2-32](https://kira-dev-freelancer.atlassian.net/browse/HBV2-32) | `Story` | `Highest` | `8` | `hotel-booking-app` | `BUG-APP-03`, `BUG-APP-10`, `BUG-APP-15` | [P2-APP-03](sprint-4-p2/P2-APP-03_HBV2-32.md) — Chuẩn hóa Luồng Booking, Áp Voucher, ZaloPay Deep Link/Polling, Hủy phòng hoàn tiền & QR Offline |
| `[x]` | **P2-APP-04** | [HBV2-33](https://kira-dev-freelancer.atlassian.net/browse/HBV2-33) | `Task` | `High` | `5` | `hotel-booking-app` | `BUG-APP-11`, `BUG-APP-13`, `BUG-APP-14`, `BUG-APP-16` | [P2-APP-04](sprint-4-p2/P2-APP-04_HBV2-33.md) — Tích hợp FCM Foreground/Background, Notification Center, Logout sạch & Dọn Memory Leaks |

---

## Sprint 5 — P3: Testcontainers (>=75%), Observability & CI/CD *(18/01 – 31/01/2027)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Lỗi BA giải quyết | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P3-01** | [HBV2-34](https://kira-dev-freelancer.atlassian.net/browse/HBV2-34) | `Task` | `Highest` | `8` | `hotel-booking-be` | `BUG-BE-21` | [P3-01](sprint-5-p3/P3-01_HBV2-34.md) — Backend Testcontainers Suite (MySQL + Redis + MinIO), 4 Kịch bản Concurrency/Webhook & JaCoCo >= 75% |
| `[x]` | **P3-02** | [HBV2-35](https://kira-dev-freelancer.atlassian.net/browse/HBV2-35) | `Task` | `High` | `8` | `hotel-booking-fe`, `hotel-booking-app` | `BUG-FE-13`, `BUG-APP-12` | [P3-02](sprint-5-p3/P3-02_HBV2-35.md) — Web FE Tests (Vitest + RTL + Playwright E2E) & Mobile App Tests (Flutter Unit/Widget) |
| `[x]` | **P3-03** | [HBV2-36](https://kira-dev-freelancer.atlassian.net/browse/HBV2-36) | `Task` | `High` | `5` | `hotel-booking-be` | `BUG-BE-26` | [P3-03](sprint-5-p3/P3-03_HBV2-36.md) — Observability: Spring Boot Actuator, JSON Structured Logging (Trace ID) & PII Masking |
| `[x]` | **P3-04** | [HBV2-37](https://kira-dev-freelancer.atlassian.net/browse/HBV2-37) | `Task` | `High` | `5` | `hotel-booking` (root) / `hotel-booking-be` | `BUG-FE-13` | [P3-04](sprint-5-p3/P3-04_HBV2-37.md) — GitHub Actions CI/CD (BE/FE/App), Dockerfile Nginx FE & Kiểm định SLA / Backup RTO-RPO |

---

## Sprint 6 — P4: Chuyển đổi Cổng Thanh toán (ZaloPay → VNPay) *(01/02 – 14/02/2027)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Subtasks | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P4-01** | [HBV2-39](https://kira-dev-freelancer.atlassian.net/browse/HBV2-39) | `Task` | `Highest` | `5` | `hotel-booking-be` | `HBV2-40`, `HBV2-41`, `HBV2-42` | [P4-01](sprint-6-p4/P4-01_HBV2-39.md) — Backend: Triển khai VNPay Payment Strategy (HMAC-SHA512, IPN Idempotent & Late Webhook) |
| `[x]` | **P4-02** | [HBV2-43](https://kira-dev-freelancer.atlassian.net/browse/HBV2-43) | `Task` | `High` | `3` | `hotel-booking-app`, `hotel-booking-fe`, `hotel-booking-be` | `HBV2-44`, `HBV2-45` | [P4-02](sprint-6-p4/P4-02_HBV2-43.md) — Client (Mobile App & Web FE): Chuyển luồng thanh toán sang VNPay & Dọn dẹp ZaloPay |

---

## Sprint 7 — P4: Hệ thống Ví Nội Bộ (Customer & Accommodation Wallet) *(15/02 – 28/02/2027)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Subtasks | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[x]` | **P4-03** | [HBV2-46](https://kira-dev-freelancer.atlassian.net/browse/HBV2-46) | `Task` | `Highest` | `8` | `hotel-booking-be` | `HBV2-47`, `HBV2-48`, `HBV2-49`, `HBV2-50` | [P4-03](sprint-7-p4/P4-03_HBV2-46.md) — Backend: Sổ cái Ví Nội Bộ (Double-Entry Ledger), Escrow Settlement & Hoàn Tiền Tức Thì |
| `[x]` | **P4-04** | [HBV2-51](https://kira-dev-freelancer.atlassian.net/browse/HBV2-51) | `Task` | `High` | `5` | `hotel-booking-fe`, `hotel-booking-app` | `HBV2-52`, `HBV2-53`, `HBV2-54` | [P4-04](sprint-7-p4/P4-04_HBV2-51.md) — Web Portal & Mobile App: Giao diện Ví, Lịch sử Sổ cái & Duyệt Rút Tiền |

---

## Sprint 8 — P4: Đặt Phòng Tại Quầy (Walk-in PMS-lite) & Phản Hồi QR Nội Bộ *(01/03 – 14/03/2027)*

| Trạng thái | Mã Task | Jira | Loại | Priority | SP | Thành phần | Subtasks | Chi tiết |
| :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| `[ ]` | **P4-05** | [HBV2-55](https://kira-dev-freelancer.atlassian.net/browse/HBV2-55) | `Task` | `Highest` | `5` | `hotel-booking-be` | `HBV2-56`, `HBV2-57`, `HBV2-58` | [P4-05](sprint-8-p4/P4-05_HBV2-55.md) — Backend: Đặt Phòng Tại Quầy (Walk-in Booking) & Thanh Toán Tiền Mặt / VNPay QR |
| `[ ]` | **P4-06** | [HBV2-59](https://kira-dev-freelancer.atlassian.net/browse/HBV2-59) | `Task` | `High` | `5` | `hotel-booking-be` | `HBV2-60`, `HBV2-61`, `HBV2-62` | [P4-06](sprint-8-p4/P4-06_HBV2-59.md) — Backend: Mã QR Phản Hồi Nội Bộ Sau Checkout (Phương Án A — Chống Đánh Giá Ảo) |
| `[ ]` | **P4-07** | [HBV2-63](https://kira-dev-freelancer.atlassian.net/browse/HBV2-63) | `Task` | `High` | `5` | `hotel-booking-fe` | `HBV2-64`, `HBV2-65`, `HBV2-66` | [P4-07](sprint-8-p4/P4-07_HBV2-63.md) — Web Portal: Giao Diện Lễ Tân Tạo Đơn Tại Quầy, Mã QR VNPay & Bảng Phản Hồi Nội Bộ |

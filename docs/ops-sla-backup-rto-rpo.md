# Vận hành SLA & Backup / Disaster Recovery (RTO / RPO) — Hotel Booking v2.0

## 1. Kiểm định hiệu năng Critical Path (SLA — SRS Mục 5.1)

| Nhóm API | Endpoint đại diện | Ngưỡng SLA (`p95`) | Ngưỡng lỗi |
| :--- | :--- | :---: | :---: |
| **Redis Cache Read** | `GET /api/locations/provinces` | `<= 300 ms` | `< 1%` |
| **Auth / Query** | `GET /api/vouchers?page=0&size=10` | `<= 500 ms` | `< 1%` |
| **Critical Path (Availability & Booking)** | `GET /api/accommodations/search`, `POST /api/bookings` | `<= 800 ms` | `< 1%` |

### Cách chạy kịch bản k6
```bash
k6 run -e BASE_URL=http://localhost:8080/api scripts/k6-sla-test.js
```
Script tự động fail (exit code != 0) nếu bất kỳ ngưỡng `p95` hoặc `http_req_failed` nào vượt chuẩn SRS 5.1.

---

## 2. Chiến lược Backup & Restore MySQL 8 (RTO <= 4h, RPO <= 15 phút)

- **RPO <= 15 phút:**
  - Lập lịch chạy `scripts/backup-mysql.ps1` mỗi 15 phút (hoặc kết hợp full dump hằng ngày + MySQL Binary Log flush mỗi 15 phút).
  - Mỗi bản backup dùng `--single-transaction` (không khóa bảng InnoDB), nén `.zip`, sinh file checksum `.sha256` và tự động dọn bản cũ quá 7 ngày.
- **RTO <= 4 giờ:**
  - Khi sự cố xảy ra, chạy `scripts/restore-mysql.ps1` để kiểm tra toàn vẹn SHA-256, bung SQL dump và nạp lại vào MySQL container.
  - Script tự đo và in ra thời gian khôi phục thực tế (thông thường < 2 phút cho DB < 1GB, đáp ứng dư chuẩn RTO <= 4h).

### Lệnh chạy mẫu (PowerShell)
```powershell
# Backup
.\scripts\backup-mysql.ps1 -DbPassword $env:MYSQL_ROOT_PASSWORD

# Restore drill
.\scripts\restore-mysql.ps1 -ZipBackupPath .\backups\mysql\hotelbooking_20261206_230000.sql.zip -DbPassword $env:MYSQL_ROOT_PASSWORD
```

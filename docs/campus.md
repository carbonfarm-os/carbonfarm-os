<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Miền Green Campus trên lõi DX-OS

**Thông điệp:** *Một lõi mở, nhiều cộng đồng xanh.*

Miền **Green Campus** (`domains/campus/`) chứng minh khả năng tái sử dụng nguyên vẹn Tầng 1 (`platform/`: Keycloak SSO, APISIX Gateway, PostGraphile GraphQL, PostgreSQL RLS, Prefect Workflow) mà không sửa mã lõi, đồng thời **tách biệt hoàn toàn dữ liệu** với miền Farm MRV (`domains/carbon/`).

## 1. Tách biệt dữ liệu & Quy tắc tính
- Schema riêng `campus` (không dùng chung bảng và không gộp tổng CO₂e vào `carbon` hay Scope 1/2 doanh nghiệp).
- Công thức phía máy chủ (`numeric`):
  `avoided_kg = quang_duong_km × (he_so_thay_the − he_so_thuc_te)` (đơn vị `kgCO2e/km`).
  - Giữ nguyên giá trị âm nếu phương tiện thực tế phát thải cao hơn baseline (không cắt về 0).
  - Thiếu baseline (`phuong_tien_thay_the = NULL`) → `avoided_kg = NULL` (*chưa đủ điều kiện ước tính*, không biến thành 0).
  - Hệ số mặc định là fixture thử nghiệm (`la_fixture = true`, phiên bản `campus-fixture-v1`), không phải chứng nhận carbon.
- **Điểm xanh:** cộng `+10` điểm cho mỗi hoạt động hợp lệ ở trạng thái `da_duyet`, độc lập hoàn toàn với `kgCO2e` và không quy đổi thành tiền hay tín chỉ.

## 2. Phân quyền, chống tự duyệt và chống ghi trùng
- Tenant (`don_vi_id`) và vai trò (`thanh_vien` / `nguoi_duyet`) được suy ra phía máy chủ từ JWT `sub` kết hợp bảng `campus.thanh_vien` (bật `ENABLE` + `FORCE ROW LEVEL SECURITY` trên mọi bảng).
- Người duyệt phải thuộc cùng đơn vị và khác người gửi (mã lỗi `UCP04`); từ chối bắt buộc có lý do (`UCP05`); hồ sơ đã duyệt/từ chối bị khóa sửa (`UCP06`).
- Hỗ trợ `khoa_trung` (idempotency key) theo `(don_vi_id, actor_sub, hanh_dong, khoa)` kèm `SHA-256` payload: cùng khóa + cùng nội dung trả kết quả cũ; cùng khóa + khác nội dung trả lỗi conflict `UCP08`.
- Khóa giao dịch `pg_advisory_xact_lock` + ràng buộc `UNIQUE(hoat_dong_id)` trên `duyet_hoat_dong` và `su_kien_diem` đảm bảo khi 2 người duyệt đồng thời chỉ có tối đa 1 quyết định và 1 sự kiện điểm.
- Cầu nối Prefect (`campus-hoat-dong/campus`) ghi nhận `flow_run_id` và trạng thái thực thi bền vững.

## 3. Tài khoản mẫu quyền thấp để dùng thử (`/campus`)
Tái sử dụng 4 tài khoản mẫu của `domains/carbon/keycloak/nguoi-dung-mau.json` (mật khẩu do OpenBao sinh, không ghi trong mã nguồn):
- **Đơn vị A (`CAMPUS-CNTT`):** `xavien-mau-1` (thành viên), `canbo-htx-mau` (người duyệt).
- **Đơn vị B (`CAMPUS-MT`):** `xavien-mau-2` (thành viên), `canbo-htx-mau-2` (người duyệt).

## 4. Cắm / Rút miền `campus`
- **Bật:** đặt `GRAPHQL_SCHEMAS=nen_tang,carbon,campus` trong `.env`, chạy `docker compose --env-file .env -f compose.yaml up -d --force-recreate migrate postgraphile`.
- **Rút:** bỏ `campus` khỏi `GRAPHQL_SCHEMAS` và tạo lại `postgraphile`; toàn bộ API Farm MRV vẫn vận hành độc lập.

-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
-- SPDX-License-Identifier: GPL-3.0-or-later
-- DỮ LIỆU GIẢ cho Green Campus demo & kiểm thử đối chứng A/B (chạy lại được, ON CONFLICT DO NOTHING).
-- Tái sử dụng 4 tài khoản seed Keycloak hiện có (domains/carbon/keycloak/nguoi-dung-mau.json):
--   Đơn vị A (CAMPUS-CNTT): xavien-mau-1 (thành viên), canbo-htx-mau (người duyệt)
--   Đơn vị B (CAMPUS-MT):   xavien-mau-2 (thành viên), canbo-htx-mau-2 (người duyệt)
-- Hệ số phát thải là fixture kiểm thử (la_fixture = true, kgCO2e/km), không phải hệ số kiểm kê chính thức.

INSERT INTO campus.don_vi (id, ma, ten, loai) VALUES
  ('10000000-0000-4000-8000-0000000000a1', 'CAMPUS-CNTT', 'Khoa Công nghệ Thông tin — ĐH Duy Tân (dữ liệu mẫu)', 'khoa'),
  ('10000000-0000-4000-8000-0000000000b1', 'CAMPUS-MT',   'Khoa Môi trường & Sinh học — ĐH Duy Tân (dữ liệu mẫu)', 'khoa')
ON CONFLICT (id) DO NOTHING;

INSERT INTO campus.thanh_vien (don_vi_id, sub, ho_ten, vai_tro) VALUES
  ('10000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-0000000a0001', 'Sinh viên Mẫu Một (Đơn vị A)', 'thanh_vien'),
  ('10000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-0000000c0001', 'Cán bộ duyệt Mẫu A', 'nguoi_duyet'),
  ('10000000-0000-4000-8000-0000000000b1', '00000000-0000-4000-8000-0000000a0002', 'Sinh viên Mẫu Hai (Đơn vị B)', 'thanh_vien'),
  ('10000000-0000-4000-8000-0000000000b1', '00000000-0000-4000-8000-0000000c0002', 'Cán bộ duyệt Mẫu B', 'nguoi_duyet')
ON CONFLICT (don_vi_id, sub) DO NOTHING;

INSERT INTO campus.chien_dich (id, don_vi_id, ma, ten, mo_ta, tu_ngay, den_ngay, trang_thai) VALUES
  ('10000000-0000-4000-8000-0000000100a1', '10000000-0000-4000-8000-0000000000a1',
   'DTU-XANH-2026-A', 'Di chuyển xanh đến giảng đường (Đơn vị A)',
   'Khuyến khích đi bộ, xe đạp và xe buýt thay cho xe cá nhân trong học kỳ (dữ liệu mẫu).',
   '2026-09-01', '2026-12-31', 'dang_mo'),
  ('10000000-0000-4000-8000-0000000100b1', '10000000-0000-4000-8000-0000000000b1',
   'DTU-XANH-2026-B', 'Tuần lễ Campus không khói (Đơn vị B)',
   'Ghi nhận hành trình xanh của sinh viên Khoa Môi trường (dữ liệu mẫu, đối chứng tenant B).',
   '2026-09-01', '2026-12-31', 'dang_mo')
ON CONFLICT (id) DO NOTHING;

-- Hệ số fixture cùng đơn vị kgCO2e/km (C01: 5*(0.10-0.00)=+0.50; C02: 5*(0.10-0.15)=-0.25)
INSERT INTO campus.he_so_phat_thai (id, ma, ten, he_so_kg_co2e_km, don_vi_do, phien_ban, nguon, nam, pham_vi, la_fixture, hieu_luc) VALUES
  ('10000000-0000-4000-8000-000000020001', 'di_bo',   'Đi bộ',         0.0000, 'kgCO2e/km', 'campus-fixture-v1', 'Fixture kiểm thử CarbonFarm Campus (không phải chứng nhận)', 2026, 'tank-to-wheel-fixture', true, true),
  ('10000000-0000-4000-8000-000000020002', 'xe_dap',  'Xe đạp',        0.0000, 'kgCO2e/km', 'campus-fixture-v1', 'Fixture kiểm thử CarbonFarm Campus (không phải chứng nhận)', 2026, 'tank-to-wheel-fixture', true, true),
  ('10000000-0000-4000-8000-000000020003', 'xe_buyt', 'Xe buýt',       0.0400, 'kgCO2e/km', 'campus-fixture-v1', 'Fixture kiểm thử CarbonFarm Campus (không phải chứng nhận)', 2026, 'tank-to-wheel-fixture', true, true),
  ('10000000-0000-4000-8000-000000020004', 'xe_may',  'Xe máy xăng',   0.1000, 'kgCO2e/km', 'campus-fixture-v1', 'Fixture kiểm thử CarbonFarm Campus (không phải chứng nhận)', 2026, 'tank-to-wheel-fixture', true, true),
  ('10000000-0000-4000-8000-000000020005', 'o_to',    'Ô tô cá nhân',  0.1500, 'kgCO2e/km', 'campus-fixture-v1', 'Fixture kiểm thử CarbonFarm Campus (không phải chứng nhận)', 2026, 'tank-to-wheel-fixture', true, true)
ON CONFLICT (id) DO NOTHING;

-- Dữ liệu mẫu ban đầu: 1 hoạt động đã duyệt ở Đơn vị A và 1 ở Đơn vị B (positive control C10)
INSERT INTO campus.hoat_dong (
  id, don_vi_id, chien_dich_id, nguoi_gui_sub, nguoi_gui_ten, ngay_thuc_hien,
  phuong_tien_thuc_te, phuong_tien_thay_the, quang_duong_km, nguon_du_lieu,
  phien_ban_phuong_phap, he_so_thuc_te_id, he_so_thay_the_id,
  he_so_thuc_te_kg, he_so_thay_the_kg, avoided_kg, trang_thai, workflow_trang_thai
) VALUES
  ('10000000-0000-4000-8000-0000000300a1', '10000000-0000-4000-8000-0000000000a1', '10000000-0000-4000-8000-0000000100a1',
   '00000000-0000-4000-8000-0000000a0001', 'Sinh viên Mẫu Một (Đơn vị A)', '2026-11-25',
   'xe_dap', 'xe_may', 5.00, 'seed', 'campus-fixture-v1',
   '10000000-0000-4000-8000-000000020002', '10000000-0000-4000-8000-000000020004',
   0.0000, 0.1000, 0.5000, 'da_duyet', 'da_chot'),
  ('10000000-0000-4000-8000-0000000300b1', '10000000-0000-4000-8000-0000000000b1', '10000000-0000-4000-8000-0000000100b1',
   '00000000-0000-4000-8000-0000000a0002', 'Sinh viên Mẫu Hai (Đơn vị B)', '2026-11-26',
   'xe_buyt', 'xe_may', 8.00, 'seed', 'campus-fixture-v1',
   '10000000-0000-4000-8000-000000020003', '10000000-0000-4000-8000-000000020004',
   0.0400, 0.1000, 0.4800, 'da_duyet', 'da_chot')
ON CONFLICT (id) DO NOTHING;

INSERT INTO campus.duyet_hoat_dong (id, don_vi_id, hoat_dong_id, nguoi_duyet_sub, nguoi_duyet_ten, quyet_dinh, ly_do) VALUES
  ('10000000-0000-4000-8000-0000000400a1', '10000000-0000-4000-8000-0000000000a1', '10000000-0000-4000-8000-0000000300a1',
   '00000000-0000-4000-8000-0000000c0001', 'Cán bộ duyệt Mẫu A', 'da_duyet', 'Dữ liệu mẫu ban đầu'),
  ('10000000-0000-4000-8000-0000000400b1', '10000000-0000-4000-8000-0000000000b1', '10000000-0000-4000-8000-0000000300b1',
   '00000000-0000-4000-8000-0000000c0002', 'Cán bộ duyệt Mẫu B', 'da_duyet', 'Dữ liệu mẫu ban đầu')
ON CONFLICT (id) DO NOTHING;

INSERT INTO campus.su_kien_diem (id, don_vi_id, hoat_dong_id, nguoi_nhan_sub, diem, quy_tac) VALUES
  ('10000000-0000-4000-8000-0000000500a1', '10000000-0000-4000-8000-0000000000a1', '10000000-0000-4000-8000-0000000300a1',
   '00000000-0000-4000-8000-0000000a0001', 10, 'hoat_dong_duyet_10d'),
  ('10000000-0000-4000-8000-0000000500b1', '10000000-0000-4000-8000-0000000000b1', '10000000-0000-4000-8000-0000000300b1',
   '00000000-0000-4000-8000-0000000a0002', 10, 'hoat_dong_duyet_10d')
ON CONFLICT (id) DO NOTHING;

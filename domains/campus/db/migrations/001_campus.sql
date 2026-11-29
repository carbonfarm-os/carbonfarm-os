-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
-- SPDX-License-Identifier: GPL-3.0-or-later
-- Miền Green Campus (Tầng 2): đơn vị, thành viên, chiến dịch, hệ số phát thải, hoạt động xanh, phê duyệt, điểm xanh.
-- Tách biệt hoàn toàn với miền carbon (Farm MRV): không chia sẻ bảng, không gộp tổng carbon.
-- Quyền bằng RLS (ENABLE + FORCE) theo nen_tang.nguoi_goi() và membership trong campus.thanh_vien.
-- Mã lỗi nghiệp vụ (SQLSTATE bắt đầu bằng U → PostGraphile trả nguyên thông báo tiếng Việt):
--   UCP01 không có quyền/không thuộc đơn vị     UCP02 quãng đường hoặc ngày không hợp lệ
--   UCP03 phương tiện hoặc chiến dịch không hợp lệ  UCP04 không được tự duyệt hoạt động của mình
--   UCP05 từ chối phải có lý do                 UCP06 hoạt động đã được duyệt/từ chối, không sửa được
--   UCP08 khóa chống trùng lặp (idempotency) trùng khóa nhưng khác nội dung (conflict)

CREATE SCHEMA campus;
COMMENT ON SCHEMA campus IS 'Miền Green Campus (Tầng 2) — tách biệt hoàn toàn với miền carbon (Farm MRV)';
GRANT USAGE ON SCHEMA campus TO vai_nguoi_dung, vai_quan_tri;

CREATE SCHEMA campus_noi_bo;
GRANT USAGE ON SCHEMA campus_noi_bo TO vai_nguoi_dung, vai_quan_tri;

-- 1. Đơn vị (tenant) và thành viên (membership server-side)
CREATE TABLE campus.don_vi (
  id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ma      text NOT NULL UNIQUE CHECK (ma ~ '^[A-Z0-9-]{3,32}$'),
  ten     text NOT NULL CHECK (length(btrim(ten)) BETWEEN 3 AND 200),
  loai    text NOT NULL DEFAULT 'khoa' CHECK (loai IN ('truong', 'khoa', 'clb', 'don_vi')),
  tao_luc timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE campus.don_vi IS E'@behavior -insert -update -delete\nĐơn vị tham gia Green Campus (tenant)';

CREATE TABLE campus.thanh_vien (
  don_vi_id uuid NOT NULL REFERENCES campus.don_vi (id),
  sub       text NOT NULL,
  ho_ten    text NOT NULL CHECK (length(btrim(ho_ten)) BETWEEN 2 AND 120),
  vai_tro   text NOT NULL DEFAULT 'thanh_vien' CHECK (vai_tro IN ('thanh_vien', 'nguoi_duyet')),
  tao_luc   timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (don_vi_id, sub)
);
COMMENT ON TABLE campus.thanh_vien IS E'@behavior -insert -update -delete\nThành viên thuộc đơn vị Green Campus; tenant và vai trò xác định server-side theo JWT sub';
COMMENT ON COLUMN campus.thanh_vien.sub IS E'@behavior -*\nKhông lộ sub qua API';

-- 2. Chiến dịch (tenant-aware FK)
CREATE TABLE campus.chien_dich (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  don_vi_id  uuid NOT NULL REFERENCES campus.don_vi (id),
  ma         text NOT NULL UNIQUE CHECK (ma ~ '^[A-Z0-9-]{3,40}$'),
  ten        text NOT NULL CHECK (length(btrim(ten)) BETWEEN 3 AND 200),
  mo_ta      text NOT NULL DEFAULT '',
  tu_ngay    date NOT NULL,
  den_ngay   date NOT NULL,
  trang_thai text NOT NULL DEFAULT 'dang_mo' CHECK (trang_thai IN ('dang_mo', 'da_dong')),
  tao_luc    timestamptz NOT NULL DEFAULT now(),
  CHECK (tu_ngay <= den_ngay),
  UNIQUE (don_vi_id, id)
);
CREATE INDEX ON campus.chien_dich (don_vi_id);
COMMENT ON TABLE campus.chien_dich IS E'@behavior -insert -update -delete\nChiến dịch hành động xanh theo đơn vị';

-- 3. Hệ số phát thải có phiên bản (cùng đơn vị kgCO2e/km)
CREATE TABLE campus.he_so_phat_thai (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ma               text NOT NULL,
  ten              text NOT NULL,
  he_so_kg_co2e_km numeric(10, 4) NOT NULL CHECK (he_so_kg_co2e_km >= 0),
  don_vi_do        text NOT NULL DEFAULT 'kgCO2e/km' CHECK (don_vi_do = 'kgCO2e/km'),
  phien_ban        text NOT NULL,
  nguon            text NOT NULL,
  nam              integer NOT NULL CHECK (nam BETWEEN 2000 AND 2100),
  pham_vi          text NOT NULL,
  la_fixture       boolean NOT NULL DEFAULT true,
  hieu_luc         boolean NOT NULL DEFAULT true,
  UNIQUE (ma, phien_ban)
);
COMMENT ON TABLE campus.he_so_phat_thai IS E'@behavior -insert -update -delete\nHệ số phát thải di chuyển theo phiên bản (kgCO2e/km); fixture dùng để kiểm thử và demo';

-- 4. Hoạt động xanh của thành viên
CREATE TABLE campus.hoat_dong (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  don_vi_id             uuid NOT NULL REFERENCES campus.don_vi (id),
  chien_dich_id         uuid NOT NULL,
  nguoi_gui_sub         text NOT NULL,
  nguoi_gui_ten         text NOT NULL,
  ngay_thuc_hien        date NOT NULL,
  phuong_tien_thuc_te   text NOT NULL,
  phuong_tien_thay_the  text,
  quang_duong_km        numeric(10, 2) NOT NULL CHECK (quang_duong_km > 0 AND quang_duong_km <= 500),
  nguon_du_lieu         text NOT NULL DEFAULT 'self_reported' CHECK (nguon_du_lieu IN ('self_reported', 'seed')),
  phien_ban_phuong_phap text NOT NULL,
  he_so_thuc_te_id      uuid NOT NULL REFERENCES campus.he_so_phat_thai (id),
  he_so_thay_the_id     uuid REFERENCES campus.he_so_phat_thai (id),
  he_so_thuc_te_kg      numeric(10, 4) NOT NULL,
  he_so_thay_the_kg     numeric(10, 4),
  avoided_kg            numeric(12, 4),
  trang_thai            text NOT NULL DEFAULT 'cho_duyet' CHECK (trang_thai IN ('cho_duyet', 'da_duyet', 'tu_choi')),
  ly_do_tu_choi         text,
  flow_run_id           uuid,
  workflow_trang_thai   text NOT NULL DEFAULT 'cho_chay' CHECK (workflow_trang_thai IN ('cho_chay', 'da_ghi_nhan', 'da_chot', 'loi')),
  tao_luc               timestamptz NOT NULL DEFAULT now(),
  cap_nhat_luc          timestamptz NOT NULL DEFAULT now(),
  UNIQUE (don_vi_id, id),
  FOREIGN KEY (don_vi_id, chien_dich_id) REFERENCES campus.chien_dich (don_vi_id, id)
);
CREATE INDEX ON campus.hoat_dong (don_vi_id, tao_luc DESC);
CREATE INDEX ON campus.hoat_dong (chien_dich_id);
CREATE INDEX ON campus.hoat_dong (trang_thai);
COMMENT ON TABLE campus.hoat_dong IS E'@behavior -insert -update -delete\nHoạt động xanh; gửi bằng campusGuiHoatDong, duyệt bằng campusDuyetHoatDongFn';
COMMENT ON COLUMN campus.hoat_dong.nguoi_gui_sub IS E'@behavior -*';

-- 5. Quyết định phê duyệt (mỗi hoạt động chỉ có tối đa một quyết định chốt — chống race)
CREATE TABLE campus.duyet_hoat_dong (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  don_vi_id       uuid NOT NULL,
  hoat_dong_id    uuid NOT NULL UNIQUE,
  nguoi_duyet_sub text NOT NULL,
  nguoi_duyet_ten text NOT NULL,
  quyet_dinh      text NOT NULL CHECK (quyet_dinh IN ('da_duyet', 'tu_choi')),
  ly_do           text,
  duyet_luc       timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (don_vi_id, hoat_dong_id) REFERENCES campus.hoat_dong (don_vi_id, id)
);
CREATE INDEX ON campus.duyet_hoat_dong (don_vi_id);
COMMENT ON TABLE campus.duyet_hoat_dong IS E'@behavior -insert -update -delete\nBản ghi phê duyệt hoạt động xanh (mỗi hoạt động tối đa một bản ghi)';
COMMENT ON COLUMN campus.duyet_hoat_dong.nguoi_duyet_sub IS E'@behavior -*';

-- 6. Sự kiện điểm xanh (độc lập hoàn toàn với kgCO2e, mỗi hoạt động đã duyệt chỉ cộng một lần)
CREATE TABLE campus.su_kien_diem (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  don_vi_id      uuid NOT NULL,
  hoat_dong_id   uuid NOT NULL UNIQUE,
  nguoi_nhan_sub text NOT NULL,
  diem           integer NOT NULL CHECK (diem > 0),
  quy_tac        text NOT NULL,
  tao_luc        timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (don_vi_id, hoat_dong_id) REFERENCES campus.hoat_dong (don_vi_id, id)
);
CREATE INDEX ON campus.su_kien_diem (don_vi_id);
COMMENT ON TABLE campus.su_kien_diem IS E'@behavior -insert -update -delete\nĐiểm xanh ghi nhận khi hoạt động được duyệt (độc lập với kgCO2e, không quy đổi tiền/tín chỉ)';
COMMENT ON COLUMN campus.su_kien_diem.nguoi_nhan_sub IS E'@behavior -*';

-- 7. Bảng chống ghi trùng lặp (idempotency) — nội bộ, không lộ qua GraphQL
CREATE TABLE campus_noi_bo.khoa_trung (
  don_vi_id      uuid NOT NULL,
  actor_sub      text NOT NULL,
  hanh_dong      text NOT NULL CHECK (hanh_dong IN ('gui_hoat_dong', 'duyet_hoat_dong')),
  khoa           text NOT NULL,
  payload_sha256 text NOT NULL,
  ket_qua_id     uuid NOT NULL,
  tao_luc        timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (don_vi_id, actor_sub, hanh_dong, khoa)
);

-- Hàm kiểm quyền nội bộ (SECURITY DEFINER để tránh vòng lặp RLS)
CREATE FUNCTION campus_noi_bo.don_vi_cua_toi() RETURNS SETOF uuid
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT don_vi_id FROM campus.thanh_vien WHERE sub = nen_tang.nguoi_goi()
$$;
REVOKE ALL ON FUNCTION campus_noi_bo.don_vi_cua_toi() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION campus_noi_bo.don_vi_cua_toi() TO vai_nguoi_dung, vai_quan_tri;

-- Cấp quyền đọc cho người dùng đã đăng nhập; mọi ghi đi qua hàm nghiệp vụ
GRANT SELECT ON campus.don_vi, campus.thanh_vien, campus.chien_dich, campus.he_so_phat_thai,
                campus.hoat_dong, campus.duyet_hoat_dong, campus.su_kien_diem
  TO vai_nguoi_dung, vai_quan_tri;

-- Bật và ép RLS trên toàn bộ bảng của miền campus
ALTER TABLE campus.don_vi ENABLE ROW LEVEL SECURITY;
ALTER TABLE campus.thanh_vien ENABLE ROW LEVEL SECURITY;
ALTER TABLE campus.chien_dich ENABLE ROW LEVEL SECURITY;
ALTER TABLE campus.he_so_phat_thai ENABLE ROW LEVEL SECURITY;
ALTER TABLE campus.hoat_dong ENABLE ROW LEVEL SECURITY;
ALTER TABLE campus.duyet_hoat_dong ENABLE ROW LEVEL SECURITY;
ALTER TABLE campus.su_kien_diem ENABLE ROW LEVEL SECURITY;

ALTER TABLE campus.don_vi FORCE ROW LEVEL SECURITY;
ALTER TABLE campus.thanh_vien FORCE ROW LEVEL SECURITY;
ALTER TABLE campus.chien_dich FORCE ROW LEVEL SECURITY;
ALTER TABLE campus.he_so_phat_thai FORCE ROW LEVEL SECURITY;
ALTER TABLE campus.hoat_dong FORCE ROW LEVEL SECURITY;
ALTER TABLE campus.duyet_hoat_dong FORCE ROW LEVEL SECURITY;
ALTER TABLE campus.su_kien_diem FORCE ROW LEVEL SECURITY;

-- Quản trị thấy tất cả
CREATE POLICY quan_tri ON campus.don_vi FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);
CREATE POLICY quan_tri ON campus.thanh_vien FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);
CREATE POLICY quan_tri ON campus.chien_dich FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);
CREATE POLICY quan_tri ON campus.he_so_phat_thai FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);
CREATE POLICY quan_tri ON campus.hoat_dong FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);
CREATE POLICY quan_tri ON campus.duyet_hoat_dong FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);
CREATE POLICY quan_tri ON campus.su_kien_diem FOR ALL TO vai_quan_tri USING (true) WITH CHECK (true);

-- Người dùng chỉ thấy đúng đơn vị mình là thành viên (A không thấy B, B thấy B)
CREATE POLICY xem_don_vi ON campus.don_vi FOR SELECT TO vai_nguoi_dung
  USING (id IN (SELECT campus_noi_bo.don_vi_cua_toi()));
CREATE POLICY xem_thanh_vien ON campus.thanh_vien FOR SELECT TO vai_nguoi_dung
  USING (don_vi_id IN (SELECT campus_noi_bo.don_vi_cua_toi()));
CREATE POLICY xem_chien_dich ON campus.chien_dich FOR SELECT TO vai_nguoi_dung
  USING (don_vi_id IN (SELECT campus_noi_bo.don_vi_cua_toi()));
CREATE POLICY xem_he_so ON campus.he_so_phat_thai FOR SELECT TO vai_nguoi_dung
  USING (hieu_luc = true);
CREATE POLICY xem_hoat_dong ON campus.hoat_dong FOR SELECT TO vai_nguoi_dung
  USING (don_vi_id IN (SELECT campus_noi_bo.don_vi_cua_toi()));
CREATE POLICY xem_duyet ON campus.duyet_hoat_dong FOR SELECT TO vai_nguoi_dung
  USING (don_vi_id IN (SELECT campus_noi_bo.don_vi_cua_toi()));
CREATE POLICY xem_diem ON campus.su_kien_diem FOR SELECT TO vai_nguoi_dung
  USING (don_vi_id IN (SELECT campus_noi_bo.don_vi_cua_toi()));

-- Trường tính toán trên hoat_dong: biết hoạt động có phải của chính người gọi không (ẩn sub)
CREATE FUNCTION campus.hoat_dong_la_cua_toi(h campus.hoat_dong) RETURNS boolean
LANGUAGE sql STABLE AS $$
  SELECT h.nguoi_gui_sub = nen_tang.nguoi_goi()
$$;
COMMENT ON FUNCTION campus.hoat_dong_la_cua_toi(campus.hoat_dong) IS 'True nếu hoạt động do chính người dùng hiện tại gửi';

-- Thông tin đơn vị & vai trò hiện tại của người gọi (suy ra từ JWT sub + membership)
CREATE FUNCTION campus.vai_tro_cua_toi() RETURNS json
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT coalesce(
    (SELECT json_build_object(
       'don_vi_id', tv.don_vi_id,
       'ma_don_vi', dv.ma,
       'ten_don_vi', dv.ten,
       'ho_ten', tv.ho_ten,
       'vai_tro', tv.vai_tro
     )
     FROM campus.thanh_vien tv
     JOIN campus.don_vi dv ON dv.id = tv.don_vi_id
     WHERE tv.sub = nen_tang.nguoi_goi()
     LIMIT 1),
    'null'::json
  )
$$;
GRANT EXECUTE ON FUNCTION campus.vai_tro_cua_toi() TO vai_nguoi_dung, vai_quan_tri;

-- Gửi hoạt động xanh (tính avoided_kg server-side bằng numeric, hỗ trợ idempotency key)
CREATE FUNCTION campus.gui_hoat_dong(
  chien_dich_id uuid,
  ngay_thuc_hien date,
  phuong_tien_thuc_te text,
  phuong_tien_thay_the text DEFAULT NULL,
  quang_duong_km numeric DEFAULT NULL,
  khoa_trung text DEFAULT NULL
) RETURNS uuid
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_sub text := nen_tang.nguoi_goi();
  v_cd record;
  v_tv record;
  v_hs_thuc record;
  v_hs_tt record;
  v_tt text := nullif(btrim(coalesce(phuong_tien_thay_the, '')), '');
  v_khoa text := nullif(btrim(coalesce(khoa_trung, '')), '');
  v_avoided numeric(12, 4);
  v_sha text;
  v_cu record;
  v_moi uuid;
BEGIN
  IF v_sub = '' THEN
    RAISE EXCEPTION 'Cần đăng nhập để gửi hoạt động xanh' USING ERRCODE = 'UCP01';
  END IF;
  IF gui_hoat_dong.chien_dich_id IS NULL THEN
    RAISE EXCEPTION 'Cần chọn chiến dịch hợp lệ' USING ERRCODE = 'UCP03';
  END IF;
  SELECT c.id, c.don_vi_id, c.tu_ngay, c.den_ngay, c.trang_thai INTO v_cd
    FROM campus.chien_dich c WHERE c.id = gui_hoat_dong.chien_dich_id;
  IF NOT FOUND OR v_cd.trang_thai <> 'dang_mo' THEN
    RAISE EXCEPTION 'Chiến dịch không tồn tại hoặc đã đóng' USING ERRCODE = 'UCP03';
  END IF;
  SELECT tv.don_vi_id, tv.ho_ten, tv.vai_tro INTO v_tv
    FROM campus.thanh_vien tv WHERE tv.don_vi_id = v_cd.don_vi_id AND tv.sub = v_sub;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Bạn không thuộc đơn vị của chiến dịch này' USING ERRCODE = 'UCP01';
  END IF;
  IF gui_hoat_dong.ngay_thuc_hien IS NULL
     OR gui_hoat_dong.ngay_thuc_hien > current_date
     OR gui_hoat_dong.ngay_thuc_hien < current_date - 365 THEN
    RAISE EXCEPTION 'Ngày thực hiện không hợp lệ (trong vòng 1 năm trở lại đây và không vượt hôm nay)' USING ERRCODE = 'UCP02';
  END IF;
  IF gui_hoat_dong.quang_duong_km IS NULL
     OR gui_hoat_dong.quang_duong_km <= 0
     OR gui_hoat_dong.quang_duong_km > 500 THEN
    RAISE EXCEPTION 'Quãng đường phải lớn hơn 0 và không vượt 500 km' USING ERRCODE = 'UCP02';
  END IF;
  SELECT h.id, h.ma, h.he_so_kg_co2e_km, h.phien_ban INTO v_hs_thuc
    FROM campus.he_so_phat_thai h
   WHERE h.ma = btrim(coalesce(gui_hoat_dong.phuong_tien_thuc_te, '')) AND h.hieu_luc = true
   ORDER BY h.nam DESC LIMIT 1;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Phương tiện thực tế không hợp lệ' USING ERRCODE = 'UCP03';
  END IF;
  IF v_tt IS NOT NULL THEN
    SELECT h.id, h.ma, h.he_so_kg_co2e_km, h.phien_ban INTO v_hs_tt
      FROM campus.he_so_phat_thai h
     WHERE h.ma = v_tt AND h.hieu_luc = true
     ORDER BY h.nam DESC LIMIT 1;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Phương tiện thay thế (baseline) không hợp lệ' USING ERRCODE = 'UCP03';
    END IF;
    -- Công thức: avoided_kg = distance_km * (baseline_factor - actual_factor), giữ giá trị âm nếu có
    v_avoided := round(gui_hoat_dong.quang_duong_km * (v_hs_tt.he_so_kg_co2e_km - v_hs_thuc.he_so_kg_co2e_km), 4);
  ELSE
    v_hs_tt := NULL;
    v_avoided := NULL;
  END IF;

  -- Idempotency theo (tenant, actor, operation, key) + fingerprint payload
  IF v_khoa IS NOT NULL THEN
    v_sha := encode(sha256(convert_to(
      json_build_object(
        'chien_dich_id', gui_hoat_dong.chien_dich_id,
        'ngay_thuc_hien', gui_hoat_dong.ngay_thuc_hien,
        'phuong_tien_thuc_te', v_hs_thuc.ma,
        'phuong_tien_thay_the', v_tt,
        'quang_duong_km', round(gui_hoat_dong.quang_duong_km, 2)
      )::text, 'UTF8')), 'hex');
    PERFORM pg_advisory_xact_lock(hashtext('campus.gui:' || v_cd.don_vi_id || ':' || v_sub || ':' || v_khoa));
    SELECT k.payload_sha256, k.ket_qua_id INTO v_cu
      FROM campus_noi_bo.khoa_trung k
     WHERE k.don_vi_id = v_cd.don_vi_id AND k.actor_sub = v_sub
       AND k.hanh_dong = 'gui_hoat_dong' AND k.khoa = v_khoa;
    IF FOUND THEN
      IF v_cu.payload_sha256 = v_sha THEN
        RETURN v_cu.ket_qua_id;
      END IF;
      RAISE EXCEPTION 'Khóa chống trùng lặp đã dùng với dữ liệu khác' USING ERRCODE = 'UCP08';
    END IF;
  END IF;

  INSERT INTO campus.hoat_dong (
    don_vi_id, chien_dich_id, nguoi_gui_sub, nguoi_gui_ten, ngay_thuc_hien,
    phuong_tien_thuc_te, phuong_tien_thay_the, quang_duong_km, nguon_du_lieu,
    phien_ban_phuong_phap, he_so_thuc_te_id, he_so_thay_the_id,
    he_so_thuc_te_kg, he_so_thay_the_kg, avoided_kg
  ) VALUES (
    v_cd.don_vi_id, v_cd.id, v_sub, v_tv.ho_ten, gui_hoat_dong.ngay_thuc_hien,
    v_hs_thuc.ma, v_tt, round(gui_hoat_dong.quang_duong_km, 2), 'self_reported',
    v_hs_thuc.phien_ban, v_hs_thuc.id, CASE WHEN v_tt IS NOT NULL THEN v_hs_tt.id ELSE NULL END,
    v_hs_thuc.he_so_kg_co2e_km, CASE WHEN v_tt IS NOT NULL THEN v_hs_tt.he_so_kg_co2e_km ELSE NULL END, v_avoided
  ) RETURNING id INTO v_moi;

  IF v_khoa IS NOT NULL THEN
    INSERT INTO campus_noi_bo.khoa_trung (don_vi_id, actor_sub, hanh_dong, khoa, payload_sha256, ket_qua_id)
    VALUES (v_cd.don_vi_id, v_sub, 'gui_hoat_dong', v_khoa, v_sha, v_moi);
  END IF;

  RETURN v_moi;
END;
$$;
GRANT EXECUTE ON FUNCTION campus.gui_hoat_dong(uuid, date, text, text, numeric, text) TO vai_nguoi_dung, vai_quan_tri;

-- Phê duyệt / từ chối hoạt động xanh (chống tự duyệt, chống race, idempotency, cộng đúng 10 điểm xanh)
CREATE FUNCTION campus.duyet_hoat_dong_fn(
  hoat_dong_id uuid,
  chap_nhan boolean,
  ly_do text DEFAULT NULL,
  khoa_trung text DEFAULT NULL
) RETURNS uuid
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  v_sub text := nen_tang.nguoi_goi();
  v_hd record;
  v_tv record;
  v_quyet text := CASE WHEN chap_nhan THEN 'da_duyet' ELSE 'tu_choi' END;
  v_ly_do text := nullif(btrim(coalesce(ly_do, '')), '');
  v_khoa text := nullif(btrim(coalesce(khoa_trung, '')), '');
  v_sha text;
  v_cu record;
  v_duyet_id uuid;
BEGIN
  IF v_sub = '' THEN
    RAISE EXCEPTION 'Cần đăng nhập để duyệt hoạt động' USING ERRCODE = 'UCP01';
  END IF;
  IF duyet_hoat_dong_fn.hoat_dong_id IS NULL OR duyet_hoat_dong_fn.chap_nhan IS NULL THEN
    RAISE EXCEPTION 'Thiếu thông tin hoạt động hoặc quyết định duyệt' USING ERRCODE = 'UCP02';
  END IF;

  -- Khóa theo hoạt động: hai người duyệt đồng thời xếp hàng, chỉ một giao dịch chốt
  PERFORM pg_advisory_xact_lock(hashtext('campus.duyet:' || duyet_hoat_dong_fn.hoat_dong_id));

  SELECT h.* INTO v_hd FROM campus.hoat_dong h WHERE h.id = duyet_hoat_dong_fn.hoat_dong_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Không tìm thấy hoạt động xanh' USING ERRCODE = 'UCP03';
  END IF;

  SELECT tv.don_vi_id, tv.ho_ten, tv.vai_tro INTO v_tv
    FROM campus.thanh_vien tv
   WHERE tv.don_vi_id = v_hd.don_vi_id AND tv.sub = v_sub AND tv.vai_tro = 'nguoi_duyet';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Chỉ người duyệt hợp lệ của đơn vị mới được phê duyệt hoạt động này' USING ERRCODE = 'UCP01';
  END IF;

  IF v_hd.nguoi_gui_sub = v_sub THEN
    RAISE EXCEPTION 'Không được tự duyệt hoạt động do chính mình gửi' USING ERRCODE = 'UCP04';
  END IF;

  IF NOT chap_nhan AND v_ly_do IS NULL THEN
    RAISE EXCEPTION 'Khi từ chối cần ghi rõ lý do' USING ERRCODE = 'UCP05';
  END IF;

  IF v_khoa IS NOT NULL THEN
    v_sha := encode(sha256(convert_to(
      json_build_object(
        'hoat_dong_id', duyet_hoat_dong_fn.hoat_dong_id,
        'quyet_dinh', v_quyet,
        'ly_do', coalesce(v_ly_do, '')
      )::text, 'UTF8')), 'hex');
    SELECT k.payload_sha256, k.ket_qua_id INTO v_cu
      FROM campus_noi_bo.khoa_trung k
     WHERE k.don_vi_id = v_hd.don_vi_id AND k.actor_sub = v_sub
       AND k.hanh_dong = 'duyet_hoat_dong' AND k.khoa = v_khoa;
    IF FOUND THEN
      IF v_cu.payload_sha256 = v_sha THEN
        RETURN v_cu.ket_qua_id;
      END IF;
      RAISE EXCEPTION 'Khóa chống trùng lặp đã dùng với quyết định khác' USING ERRCODE = 'UCP08';
    END IF;
  END IF;

  IF v_hd.trang_thai <> 'cho_duyet' THEN
    RAISE EXCEPTION 'Hoạt động đã được xử lý (%), không thể duyệt hoặc sửa lại', v_hd.trang_thai USING ERRCODE = 'UCP06';
  END IF;

  UPDATE campus.hoat_dong
     SET trang_thai = v_quyet,
         ly_do_tu_choi = CASE WHEN chap_nhan THEN NULL ELSE v_ly_do END,
         cap_nhat_luc = now()
   WHERE id = v_hd.id AND trang_thai = 'cho_duyet';

  INSERT INTO campus.duyet_hoat_dong (don_vi_id, hoat_dong_id, nguoi_duyet_sub, nguoi_duyet_ten, quyet_dinh, ly_do)
  VALUES (v_hd.don_vi_id, v_hd.id, v_sub, v_tv.ho_ten, v_quyet, v_ly_do)
  RETURNING id INTO v_duyet_id;

  -- Điểm xanh độc lập với kgCO2e: 10 điểm cho mỗi hoạt động hợp lệ đã duyệt (không quy đổi tiền/tín chỉ)
  IF chap_nhan THEN
    INSERT INTO campus.su_kien_diem (don_vi_id, hoat_dong_id, nguoi_nhan_sub, diem, quy_tac)
    VALUES (v_hd.don_vi_id, v_hd.id, v_hd.nguoi_gui_sub, 10, 'hoat_dong_duyet_10d')
    ON CONFLICT (hoat_dong_id) DO NOTHING;
  END IF;

  IF v_khoa IS NOT NULL THEN
    INSERT INTO campus_noi_bo.khoa_trung (don_vi_id, actor_sub, hanh_dong, khoa, payload_sha256, ket_qua_id)
    VALUES (v_hd.don_vi_id, v_sub, 'duyet_hoat_dong', v_khoa, v_sha, v_duyet_id);
  END IF;

  RETURN v_duyet_id;
END;
$$;
GRANT EXECUTE ON FUNCTION campus.duyet_hoat_dong_fn(uuid, boolean, text, text) TO vai_nguoi_dung, vai_quan_tri;

-- Tổng hợp theo đơn vị (chỉ tính hồ sơ da_duyet; tách biệt hoàn toàn với Farm MRV)
CREATE FUNCTION campus.tong_hop_don_vi() RETURNS json
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  WITH dv AS (
    SELECT tv.don_vi_id, d.ma, d.ten
      FROM campus.thanh_vien tv
      JOIN campus.don_vi d ON d.id = tv.don_vi_id
     WHERE tv.sub = nen_tang.nguoi_goi()
     LIMIT 1
  ),
  hd AS (
    SELECT h.* FROM campus.hoat_dong h JOIN dv ON dv.don_vi_id = h.don_vi_id
  ),
  diem AS (
    SELECT coalesce(sum(s.diem), 0) AS tong_diem
      FROM campus.su_kien_diem s JOIN dv ON dv.don_vi_id = s.don_vi_id
  )
  SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM dv) THEN 'null'::json ELSE (
    SELECT json_build_object(
      'don_vi_id', (SELECT don_vi_id FROM dv),
      'ma_don_vi', (SELECT ma FROM dv),
      'ten_don_vi', (SELECT ten FROM dv),
      'so_hoat_dong_duyet', (SELECT count(*) FROM hd WHERE trang_thai = 'da_duyet'),
      'so_cho_duyet', (SELECT count(*) FROM hd WHERE trang_thai = 'cho_duyet'),
      'so_tu_choi', (SELECT count(*) FROM hd WHERE trang_thai = 'tu_choi'),
      'so_co_uoc_tinh', (SELECT count(*) FROM hd WHERE trang_thai = 'da_duyet' AND avoided_kg IS NOT NULL),
      'so_thieu_baseline', (SELECT count(*) FROM hd WHERE trang_thai = 'da_duyet' AND avoided_kg IS NULL),
      'tong_avoided_kg', (SELECT coalesce(sum(avoided_kg), 0)::numeric(12, 4) FROM hd WHERE trang_thai = 'da_duyet' AND avoided_kg IS NOT NULL),
      'tong_diem_xanh', (SELECT tong_diem FROM diem)
    )
  ) END
$$;
GRANT EXECUTE ON FUNCTION campus.tong_hop_don_vi() TO vai_nguoi_dung, vai_quan_tri;

-- Hộ chiếu xanh cá nhân (chỉ tính hồ sơ da_duyet của chính người gọi)
CREATE FUNCTION campus.ho_chieu_cua_toi() RETURNS json
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  WITH hd AS (
    SELECT h.* FROM campus.hoat_dong h WHERE h.nguoi_gui_sub = nen_tang.nguoi_goi()
  ),
  diem AS (
    SELECT coalesce(sum(s.diem), 0) AS tong_diem
      FROM campus.su_kien_diem s WHERE s.nguoi_nhan_sub = nen_tang.nguoi_goi()
  )
  SELECT json_build_object(
    'so_hoat_dong_duyet', (SELECT count(*) FROM hd WHERE trang_thai = 'da_duyet'),
    'so_cho_duyet', (SELECT count(*) FROM hd WHERE trang_thai = 'cho_duyet'),
    'so_tu_choi', (SELECT count(*) FROM hd WHERE trang_thai = 'tu_choi'),
    'so_co_uoc_tinh', (SELECT count(*) FROM hd WHERE trang_thai = 'da_duyet' AND avoided_kg IS NOT NULL),
    'so_thieu_baseline', (SELECT count(*) FROM hd WHERE trang_thai = 'da_duyet' AND avoided_kg IS NULL),
    'tong_avoided_kg', (SELECT coalesce(sum(avoided_kg), 0)::numeric(12, 4) FROM hd WHERE trang_thai = 'da_duyet' AND avoided_kg IS NOT NULL),
    'tong_diem_xanh', (SELECT tong_diem FROM diem)
  )
$$;
GRANT EXECUTE ON FUNCTION campus.ho_chieu_cua_toi() TO vai_nguoi_dung, vai_quan_tri;

-- Vai cho tiến trình Prefect workflow của miền campus (chỉ ghi flow_run_id và workflow_trang_thai)
CREATE ROLE campus_workflow LOGIN;
GRANT USAGE ON SCHEMA campus TO campus_workflow;
GRANT SELECT ON campus.hoat_dong, campus.don_vi, campus.chien_dich TO campus_workflow;
GRANT UPDATE (flow_run_id, workflow_trang_thai, cap_nhat_luc) ON campus.hoat_dong TO campus_workflow;
CREATE POLICY workflow_doc ON campus.hoat_dong FOR SELECT TO campus_workflow USING (true);
CREATE POLICY workflow_ghi ON campus.hoat_dong FOR UPDATE TO campus_workflow USING (true) WITH CHECK (true);
CREATE POLICY workflow_dv ON campus.don_vi FOR SELECT TO campus_workflow USING (true);
CREATE POLICY workflow_cd ON campus.chien_dich FOR SELECT TO campus_workflow USING (true);

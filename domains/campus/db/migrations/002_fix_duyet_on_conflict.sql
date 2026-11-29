-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
-- SPDX-License-Identifier: GPL-3.0-or-later
-- Sửa lỗi mơ hồ tên cột `hoat_dong_id` trong ON CONFLICT của campus.duyet_hoat_dong_fn.

CREATE OR REPLACE FUNCTION campus.duyet_hoat_dong_fn(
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

  IF chap_nhan THEN
    INSERT INTO campus.su_kien_diem (don_vi_id, hoat_dong_id, nguoi_nhan_sub, diem, quy_tac)
    VALUES (v_hd.don_vi_id, v_hd.id, v_hd.nguoi_gui_sub, 10, 'hoat_dong_duyet_10d')
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_khoa IS NOT NULL THEN
    INSERT INTO campus_noi_bo.khoa_trung (don_vi_id, actor_sub, hanh_dong, khoa, payload_sha256, ket_qua_id)
    VALUES (v_hd.don_vi_id, v_sub, 'duyet_hoat_dong', v_khoa, v_sha, v_duyet_id);
  END IF;

  RETURN v_duyet_id;
END;
$$;

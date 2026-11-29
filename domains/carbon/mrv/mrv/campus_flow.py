# SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Luồng Prefect cho miền Green Campus: tạo flow_run_id và nhật ký thực thi bền vững, không giữ worker chờ vô hạn.

Logic nghiệp vụ (tính avoided_kg, kiểm quyền, chống tự duyệt, idempotency, cộng điểm) nằm trong transaction
PostgreSQL (campus.gui_hoat_dong / campus.duyet_hoat_dong_fn). Flow này chỉ ghi nhận sự kiện trên engine Prefect
của Tầng 1 và cập nhật trạng thái đồng bộ `workflow_trang_thai` (an toàn khi retry, không cộng trùng).
Nếu miền campus chưa được cắm (chưa có bí mật /run/bimat/db-campus-workflow), cầu nối tự bỏ qua.
"""
from __future__ import annotations

import logging
from pathlib import Path

import psycopg
from prefect import flow, get_run_logger
from prefect.deployments import run_deployment
from psycopg.rows import dict_row

log = logging.getLogger("mrv.campus_flow")
BIMAT = Path("/run/bimat")
TEN_BI_MAT = "db-campus-workflow"
DEPLOYMENT = "campus-hoat-dong/campus"


def co_mien_campus() -> bool:
    return (BIMAT / TEN_BI_MAT).is_file()


def csdl_campus() -> psycopg.Connection:
    mk = (BIMAT / TEN_BI_MAT).read_text().strip()
    return psycopg.connect(
        host="postgres",
        dbname="nen_tang",
        user="campus_workflow",
        password=mk,
        row_factory=dict_row,
        autocommit=True,
    )


@flow(name="campus-hoat-dong", retries=2, retry_delay_seconds=5)
def campus_hoat_dong(hoat_dong_id: str) -> dict:
    """Ghi nhận và xác nhận trạng thái thực thi của một hoạt động xanh trên Prefect (idempotent)."""
    logger = get_run_logger()
    with csdl_campus() as c:
        dong = c.execute(
            "SELECT h.id::text, d.ma AS ma_don_vi, c2.ma AS ma_chien_dich, h.trang_thai, "
            "       h.phuong_tien_thuc_te, h.phuong_tien_thay_the, h.quang_duong_km, "
            "       h.avoided_kg, h.phien_ban_phuong_phap "
            "FROM campus.hoat_dong h "
            "JOIN campus.don_vi d ON d.id = h.don_vi_id "
            "JOIN campus.chien_dich c2 ON c2.id = h.chien_dich_id "
            "WHERE h.id = %s",
            (hoat_dong_id,),
        ).fetchone()
        if not dong:
            logger.warning("Không thấy hoạt động campus %s", hoat_dong_id)
            return {"hoat_dong_id": hoat_dong_id, "trang_thai": "khong_thay"}
        wf_moi = "da_chot" if dong["trang_thai"] in ("da_duyet", "tu_choi") else "da_ghi_nhan"
        c.execute(
            "UPDATE campus.hoat_dong SET workflow_trang_thai = %s, cap_nhat_luc = now() WHERE id = %s",
            (wf_moi, hoat_dong_id),
        )
        logger.info(
            "campus hoat_dong=%s don_vi=%s chien_dich=%s trang_thai=%s avoided_kg=%s -> workflow=%s",
            hoat_dong_id,
            dong["ma_don_vi"],
            dong["ma_chien_dich"],
            dong["trang_thai"],
            dong["avoided_kg"],
            wf_moi,
        )
        return {
            "hoat_dong_id": hoat_dong_id,
            "ma_don_vi": dong["ma_don_vi"],
            "trang_thai": dong["trang_thai"],
            "workflow_trang_thai": wf_moi,
        }


def vong_campus() -> None:
    if not co_mien_campus():
        return
    with csdl_campus() as c:
        ds = c.execute(
            "SELECT id::text, trang_thai, flow_run_id "
            "FROM campus.hoat_dong "
            "WHERE flow_run_id IS NULL "
            "   OR (trang_thai IN ('da_duyet', 'tu_choi') AND workflow_trang_thai <> 'da_chot') "
            "ORDER BY tao_luc LIMIT 20"
        ).fetchall()
        for dong in ds:
            lr = run_deployment(DEPLOYMENT, parameters={"hoat_dong_id": dong["id"]}, timeout=0)
            wf_tam = "da_chot" if dong["trang_thai"] in ("da_duyet", "tu_choi") else "da_ghi_nhan"
            c.execute(
                "UPDATE campus.hoat_dong SET flow_run_id = %s, workflow_trang_thai = %s, cap_nhat_luc = now() "
                "WHERE id = %s",
                (lr.id, wf_tam, dong["id"]),
            )
            log.info("campus %s (%s) -> flow_run %s", dong["id"], dong["trang_thai"], lr.id)

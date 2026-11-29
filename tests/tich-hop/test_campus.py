# SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Kiểm thử tích hợp Green Campus (C01–C13 + H01) qua API GraphQL thật trên gateway APISIX.

Chạy khi hệ thống đang lên (đặt CAMPUS_GATEWAY_URL hoặc mặc định http://localhost:9080).
Nếu chưa có biến môi trường mật khẩu seed (CAMPUS_MK_XV1, CAMPUS_MK_CB1, CAMPUS_MK_XV2, CAMPUS_MK_CB2),
bộ test tự skip thay vì giả lập kết quả.
"""
from __future__ import annotations

import concurrent.futures
import datetime
import html
import http.cookiejar
import json
import os
import re
import unittest
import urllib.error
import urllib.parse
import urllib.request
import uuid

GW = os.environ.get("CAMPUS_GATEWAY_URL", "http://localhost:9080").rstrip("/")
UA = {"User-Agent": "carbonfarm-campus-test/1.0"}
CD_A = "10000000-0000-4000-8000-0000000100a1"
CD_B = "10000000-0000-4000-8000-0000000100b1"
SEED_B_HD = "10000000-0000-4000-8000-0000000300b1"
TODAY = datetime.date.today().isoformat()
PKCE_VERIFIER = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
PKCE_CHALLENGE = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"


class _KhongChuyenHuong(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def lay_token(user: str, password: str) -> str:
    """Đăng nhập OIDC Authorization Code + PKCE thật qua Keycloak (client web không bật direct grant)."""
    redirect_uri = f"{GW}/dang-nhap/xong"
    cj = http.cookiejar.CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj), _KhongChuyenHuong())
    auth_url = (
        f"{GW}/auth/realms/dxos/protocol/openid-connect/auth?"
        + urllib.parse.urlencode({
            "client_id": "web",
            "response_type": "code",
            "scope": "openid",
            "redirect_uri": redirect_uri,
            "code_challenge": PKCE_CHALLENGE,
            "code_challenge_method": "S256",
        })
    )
    with opener.open(urllib.request.Request(auth_url, headers=UA), timeout=20) as r:
        trang = r.read().decode("utf-8", errors="replace")
    m = re.search(r'<form[^>]+id="kc-form-login"[^>]+action="([^"]+)"', trang)
    if not m:
        raise RuntimeError(f"Không tìm thấy form đăng nhập Keycloak cho {user}")
    action = html.unescape(m.group(1))
    form = urllib.parse.urlencode({"username": user, "password": password}).encode()
    try:
        opener.open(urllib.request.Request(action, data=form, headers=UA), timeout=20)
        raise RuntimeError(f"Đăng nhập Keycloak không chuyển hướng (sai mật khẩu?) cho {user}")
    except urllib.error.HTTPError as e:
        if e.code not in (302, 303):
            raise
        loc = e.headers.get("Location", "")
    cm = re.search(r"[?&]code=([^&]+)", loc)
    if not cm:
        raise RuntimeError(f"Không lấy được authorization code từ Location={loc}")
    tok_data = urllib.parse.urlencode({
        "grant_type": "authorization_code",
        "client_id": "web",
        "code": cm.group(1),
        "redirect_uri": redirect_uri,
        "code_verifier": PKCE_VERIFIER,
    }).encode()
    req = urllib.request.Request(f"{GW}/auth/realms/dxos/protocol/openid-connect/token", data=tok_data, headers=UA)
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.loads(r.read())["access_token"]


def gql(token: str | None, query: str, variables: dict | None = None) -> tuple[int, dict]:
    headers = {**UA, "Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    body = json.dumps({"query": query, "variables": variables or {}}).encode()
    req = urllib.request.Request(f"{GW}/graphql", data=body, method="POST", headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", errors="replace")
        try:
            parsed = json.loads(raw)
        except ValueError:
            parsed = {"raw": raw}
        return e.code, parsed


class TestCampus(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        mk_xv1 = os.environ.get("CAMPUS_MK_XV1")
        mk_cb1 = os.environ.get("CAMPUS_MK_CB1")
        mk_xv2 = os.environ.get("CAMPUS_MK_XV2")
        mk_cb2 = os.environ.get("CAMPUS_MK_CB2")
        if not all((mk_xv1, mk_cb1, mk_xv2, mk_cb2)):
            raise unittest.SkipTest("Thiếu biến môi trường CAMPUS_MK_* để chạy kiểm thử trực tiếp với gateway")
        cls.tk_a = lay_token("xavien-mau-1", mk_xv1)
        cls.tk_cb_a = lay_token("canbo-htx-mau", mk_cb1)
        cls.tk_b = lay_token("xavien-mau-2", mk_xv2)
        cls.tk_cb_b = lay_token("canbo-htx-mau-2", mk_cb2)

    def _gui(
        self, tk: str, cd: str, thuc: str, thay: str | None, km: float, khoa: str | None = None, ngay: str = TODAY
    ):
        m = """mutation($cd: UUID, $ngay: Date, $t: String, $tt: String, $km: BigFloat, $k: String) {
          campusGuiHoatDong(input: {
            chienDichId: $cd, ngayThucHien: $ngay, phuongTienThucTe: $t,
            phuongTienThayThe: $tt, quangDuongKm: $km, khoaTrung: $k
          }) { result }
        }"""
        return gql(tk, m, {"cd": cd, "ngay": ngay, "t": thuc, "tt": thay, "km": km, "k": khoa})

    def _duyet(self, tk: str, hd_id: str, chap_nhan: bool, ly_do: str | None = None, khoa: str | None = None):
        m = """mutation($id: UUID, $ok: Boolean, $ld: String, $k: String) {
          campusDuyetHoatDongFn(input: { hoatDongId: $id, chapNhan: $ok, lyDo: $ld, khoaTrung: $k }) { result }
        }"""
        return gql(tk, m, {"id": hd_id, "ok": chap_nhan, "ld": ly_do, "k": khoa})

    def _lay_hd(self, tk: str, hd_id: str) -> dict | None:
        q = """query($id: UUID!) {
          campusHoatDongByRowId(rowId: $id) { rowId avoidedKg trangThai lyDoTuChoi flowRunId workflowTrangThai }
        }"""
        _, res = gql(tk, q, {"id": hd_id})
        self.assertFalse(res.get("errors"), res)
        return res["data"]["campusHoatDongByRowId"]

    def _tong_hop(self, tk: str) -> dict:
        _, res = gql(tk, "{ campusTongHopDonVi }")
        self.assertFalse(res.get("errors"), res)
        return res["data"]["campusTongHopDonVi"]

    def test_c01_c02_c03_c04_calculator_va_validate(self) -> None:
        # C01: 5 * (0.10 - 0.00) = +0.50
        st, r1 = self._gui(self.tk_a, CD_A, "xe_dap", "xe_may", 5.0)
        self.assertEqual(st, 200)
        self.assertFalse(r1.get("errors"), r1)
        hd1 = self._lay_hd(self.tk_a, r1["data"]["campusGuiHoatDong"]["result"])
        self.assertAlmostEqual(float(hd1["avoidedKg"]), 0.50, places=4)
        self.assertEqual(hd1["trangThai"], "cho_duyet")

        # C02: 5 * (0.10 - 0.15) = -0.25 (không cắt về 0)
        st, r2 = self._gui(self.tk_a, CD_A, "o_to", "xe_may", 5.0)
        self.assertEqual(st, 200)
        hd2 = self._lay_hd(self.tk_a, r2["data"]["campusGuiHoatDong"]["result"])
        self.assertAlmostEqual(float(hd2["avoidedKg"]), -0.25, places=4)

        # C03: baseline null -> avoidedKg is None (không gán 0)
        st, r3 = self._gui(self.tk_a, CD_A, "xe_dap", None, 5.0)
        self.assertEqual(st, 200)
        hd3 = self._lay_hd(self.tk_a, r3["data"]["campusGuiHoatDong"]["result"])
        self.assertIsNone(hd3["avoidedKg"])

        # C04: km <= 0 hoặc mode không hợp lệ bị từ chối rõ ràng
        _, bad_km = self._gui(self.tk_a, CD_A, "xe_dap", "xe_may", -3.0)
        self.assertEqual(bad_km["errors"][0]["extensions"]["code"], "UCP02")
        _, bad_mode = self._gui(self.tk_a, CD_A, "tau_vu_tru", "xe_may", 5.0)
        self.assertEqual(bad_mode["errors"][0]["extensions"]["code"], "UCP03")

    def test_c05_c06_c07_c08_c09_workflow_duyet_idempotency_race(self) -> None:
        truoc = self._tong_hop(self.tk_a)
        k_gui = f"test-gui-{uuid.uuid4()}"
        _, r = self._gui(self.tk_a, CD_A, "xe_dap", "xe_may", 5.0, khoa=k_gui)
        self.assertFalse(r.get("errors"), r)
        hd_id = r["data"]["campusGuiHoatDong"]["result"]

        # C05: Pending chưa đóng góp tổng approved
        giua = self._tong_hop(self.tk_a)
        self.assertEqual(giua["so_hoat_dong_duyet"], truoc["so_hoat_dong_duyet"])
        self.assertEqual(giua["tong_diem_xanh"], truoc["tong_diem_xanh"])

        # C08 (submit): retry cùng key + cùng payload -> cùng ID; khác payload -> UCP08
        _, r_retry = self._gui(self.tk_a, CD_A, "xe_dap", "xe_may", 5.0, khoa=k_gui)
        self.assertEqual(r_retry["data"]["campusGuiHoatDong"]["result"], hd_id)
        _, r_conf = self._gui(self.tk_a, CD_A, "xe_dap", "xe_may", 9.0, khoa=k_gui)
        self.assertEqual(r_conf["errors"][0]["extensions"]["code"], "UCP08")

        # C07: Tự duyệt / thiếu quyền / khác đơn vị bị chặn server-side
        _, self_app = self._duyet(self.tk_a, hd_id, True)
        self.assertIn(self_app["errors"][0]["extensions"]["code"], ("UCP01", "UCP04"))
        _, cross_app = self._duyet(self.tk_cb_b, hd_id, True)
        self.assertEqual(cross_app["errors"][0]["extensions"]["code"], "UCP01")

        # C07 (chính reviewer tự gửi rồi tự duyệt -> UCP04)
        _, r_self = self._gui(self.tk_cb_a, CD_A, "xe_dap", "xe_may", 2.0)
        self_hd = r_self["data"]["campusGuiHoatDong"]["result"]
        _, err_self = self._duyet(self.tk_cb_a, self_hd, True)
        self.assertEqual(err_self["errors"][0]["extensions"]["code"], "UCP04")

        # C06 + C08 + C09: Duyệt đồng thời (2 luồng) + retry cùng key -> chỉ tăng đúng 1 lần (+0.50kg, +10đ)
        k_duyet = f"test-duyet-{uuid.uuid4()}"
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
            f1 = ex.submit(self._duyet, self.tk_cb_a, hd_id, True, "OK", k_duyet)
            f2 = ex.submit(self._duyet, self.tk_cb_a, hd_id, True, "OK", f"race-{uuid.uuid4()}")
            res1, res2 = f1.result()[1], f2.result()[1]
        ok_count = int(not res1.get("errors")) + int(not res2.get("errors"))
        self.assertEqual(ok_count, 1, f"Phải có đúng 1 giao dịch duyệt thành công: {res1} vs {res2}")

        sau = self._tong_hop(self.tk_a)
        self.assertEqual(sau["so_hoat_dong_duyet"], truoc["so_hoat_dong_duyet"] + 1)
        self.assertEqual(sau["tong_diem_xanh"], truoc["tong_diem_xanh"] + 10)
        self.assertAlmostEqual(float(sau["tong_avoided_kg"]) - float(truoc["tong_avoided_kg"]), 0.50, places=4)

        # Retry lại bằng khóa đã thắng (nếu f1 thắng) không cộng thêm
        if not res1.get("errors"):
            _, r_dup = self._duyet(self.tk_cb_a, hd_id, True, "OK", k_duyet)
            self.assertFalse(r_dup.get("errors"), r_dup)
            _, r_dup_conf = self._duyet(self.tk_cb_a, hd_id, False, "Đổi ý", k_duyet)
            self.assertEqual(r_dup_conf["errors"][0]["extensions"]["code"], "UCP08")
            sau2 = self._tong_hop(self.tk_a)
            self.assertEqual(sau2["tong_diem_xanh"], sau["tong_diem_xanh"])

    def test_c10_c11_c12_h01_rls_ab_va_headless_farm_campus(self) -> None:
        # C10: Positive control — B tự đọc được dữ liệu seed của B
        hd_b = self._lay_hd(self.tk_b, SEED_B_HD)
        self.assertIsNotNone(hd_b)
        self.assertEqual(hd_b["trangThai"], "da_duyet")

        # C11: Negative control — A không đọc được B và không ghi được vào chiến dịch của B
        self.assertIsNone(self._lay_hd(self.tk_a, SEED_B_HD))
        _, ghi_b = self._gui(self.tk_a, CD_B, "xe_dap", "xe_may", 3.0)
        self.assertEqual(ghi_b["errors"][0]["extensions"]["code"], "UCP01")

        # C12: JWT không hợp lệ bị gateway chặn (HTTP != 200)
        st_bad, _ = gql("invalid.jwt.token", "{ campusVaiTroCuaToi }")
        self.assertNotEqual(st_bad, 200)

        # H01: Headless cùng issuer/gateway truy vấn đồng thời cả Farm (`carbon`) và Campus (`campus`)
        st_h, res_h = gql(
            self.tk_a,
            "{ allCarbonLoDats { totalCount } allCampusDonVis { nodes { ma ten } } campusTongHopDonVi }",
        )
        self.assertEqual(st_h, 200)
        self.assertFalse(res_h.get("errors"), res_h)
        self.assertGreaterEqual(res_h["data"]["allCarbonLoDats"]["totalCount"], 1)
        self.assertEqual(res_h["data"]["allCampusDonVis"]["nodes"][0]["ma"], "CAMPUS-CNTT")


if __name__ == "__main__":
    unittest.main()

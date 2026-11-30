# SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
# SPDX-License-Identifier: GPL-3.0-or-later
# Kiểm thử E2E miền Green Campus (H01 + C10 + C11 + C12) qua cùng gateway APISIX & Keycloak PKCE với Farm MRV.
#   - JWT không hợp lệ -> gateway chặn 401 (C12)
#   - xavien-mau-1 (Đơn vị A): truy vấn đồng thời Farm (allCarbonLoDats) và Campus (allCampusDonVis, campusTongHopDonVi) -> H01
#   - xavien-mau-1 không thấy bản ghi seed của Đơn vị B (C11)
#   - xavien-mau-2 (Đơn vị B): thấy bản ghi seed của Đơn vị B (C10 positive control)

# --- C12: JWT không hợp lệ bị gateway chặn ---
POST {{gateway}}/graphql
Authorization: Bearer khong.hop.le
Content-Type: application/json
{"query": "{ campusVaiTroCuaToi }"}
HTTP 401

# --- Đăng nhập xavien-mau-1 (Đơn vị A) ---
GET {{gateway}}/auth/realms/dxos/protocol/openid-connect/auth?client_id=web&response_type=code&scope=openid&state=campus-a&redirect_uri=http%3A%2F%2Flocalhost%3A9080%2Fdang-nhap%2Fxong&code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM&code_challenge_method=S256
HTTP 200
[Captures]
action_a: xpath "string(//form[@id='kc-form-login']/@action)"

POST {{action_a}}
[FormParams]
username: xavien-mau-1
password: {{bm_mk_xavien_mau_1}}
HTTP 302
[Captures]
code_a: header "Location" regex "[?&]code=([^&]+)"

POST {{gateway}}/auth/realms/dxos/protocol/openid-connect/token
[FormParams]
grant_type: authorization_code
client_id: web
code: {{code_a}}
redirect_uri: http://localhost:9080/dang-nhap/xong
code_verifier: dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk
HTTP 200
[Captures]
tk_a: jsonpath "$.access_token"
id_a: jsonpath "$.id_token"

# --- H01 + C11: Cùng gateway truy vấn Farm + Campus; A chỉ thấy CAMPUS-CNTT, không thấy bản ghi Đơn vị B ---
POST {{gateway}}/graphql
Authorization: Bearer {{tk_a}}
Content-Type: application/json
{
  "query": "{ allCarbonLoDats { totalCount } allCampusDonVis { nodes { ma } } campusHoatDongByRowId(rowId: \"10000000-0000-4000-8000-0000000300b1\") { rowId } }"
}
HTTP 200
[Asserts]
jsonpath "$.errors" not exists
jsonpath "$.data.allCarbonLoDats.totalCount" >= 1
jsonpath "$.data.allCampusDonVis.nodes[0].ma" == "CAMPUS-CNTT"
jsonpath "$.data.campusHoatDongByRowId" == null

# Đăng xuất OIDC trước khi đổi sang xavien-mau-2
GET {{gateway}}/auth/realms/dxos/protocol/openid-connect/logout?id_token_hint={{id_a}}&post_logout_redirect_uri=http%3A%2F%2Flocalhost%3A9080%2F
HTTP 302

# --- Đăng nhập xavien-mau-2 (Đơn vị B) ---
GET {{gateway}}/auth/realms/dxos/protocol/openid-connect/auth?client_id=web&response_type=code&scope=openid&state=campus-b&redirect_uri=http%3A%2F%2Flocalhost%3A9080%2Fdang-nhap%2Fxong&code_challenge=E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM&code_challenge_method=S256
HTTP 200
[Captures]
action_b: xpath "string(//form[@id='kc-form-login']/@action)"

POST {{action_b}}
[FormParams]
username: xavien-mau-2
password: {{bm_mk_xavien_mau_2}}
HTTP 302
[Captures]
code_b: header "Location" regex "[?&]code=([^&]+)"

POST {{gateway}}/auth/realms/dxos/protocol/openid-connect/token
[FormParams]
grant_type: authorization_code
client_id: web
code: {{code_b}}
redirect_uri: http://localhost:9080/dang-nhap/xong
code_verifier: dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk
HTTP 200
[Captures]
tk_b: jsonpath "$.access_token"

# --- C10: Positive control — B tự đọc được bản ghi seed của Đơn vị B ---
POST {{gateway}}/graphql
Authorization: Bearer {{tk_b}}
Content-Type: application/json
{
  "query": "{ allCampusDonVis { nodes { ma } } campusHoatDongByRowId(rowId: \"10000000-0000-4000-8000-0000000300b1\") { rowId trangThai } }"
}
HTTP 200
[Asserts]
jsonpath "$.errors" not exists
jsonpath "$.data.allCampusDonVis.nodes[0].ma" == "CAMPUS-MT"
jsonpath "$.data.campusHoatDongByRowId.trangThai" == "da_duyet"

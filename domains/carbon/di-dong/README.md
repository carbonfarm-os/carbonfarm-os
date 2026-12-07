<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# App di động CarbonFarm

App Flutter (Android + iOS) cho CarbonFarm OS (Tầng 2), đồng bộ cả hai miền **Farm MRV** và **Green Campus**. App chỉ gọi API có sẵn của gateway và không có backend riêng. Lý do chọn Flutter và phạm vi: [ADR 0009](../../../docs/adr/0009-app-di-dong-flutter.md).

| Màn hình (3 thẻ) | Ai dùng | API |
|---|---|---|
| **Hợp tác xã**: ví tín chỉ (đã cấp, đã bán, trong ví), danh sách lô đất, chi tiết lô và các kỳ đo MRV | Cán bộ hợp tác xã (xã viên chỉ xem) | `POST /graphql` với token Keycloak; quyền theo RLS (`carbon`) |
| **Campus**: Hộ chiếu Xanh, ghi nhận hành trình xanh, lọc lịch sử và phê duyệt chéo `+10 điểm` đồng bộ với web `/campus` | Thành viên & Người duyệt đơn vị (`CAMPUS-CNTT` / `CAMPUS-MT`) | `POST /graphql` với token Keycloak; quyền theo FORCE RLS (`campus`) |
| **Kiểm chứng**: gõ sê-ri hoặc quét QR, xem chuỗi bản ghi sổ cái và SHA-256 khớp hay không | Ai cũng dùng được, không cần đăng nhập | `GET /kiem-chung/api/seri/...` |

Đăng nhập dùng OIDC Authorization Code + PKCE qua trình duyệt hệ thống, trang Keycloak tiếng Việt, client công khai `carbon-di-dong` (`domains/carbon/keycloak/client-di-dong.json`). App không thấy mật khẩu.

## Ảnh màn hình
Chụp trên iOS Simulator (iPhone), stack cục bộ dựng theo [`docs/demo/huong-dan-demo.md`](../../../docs/demo/huong-dan-demo.md), dữ liệu giả.

<table>
  <tr>
    <td width="25%"><img src="../../../docs/images/di-dong/01-mo-dau.webp" alt="Màn mở đầu của app"><br>1. Màn mở đầu, chưa đăng nhập</td>
    <td width="25%"><img src="../../../docs/images/di-dong/02-dang-nhap-keycloak.webp" alt="Trang đăng nhập Keycloak tiếng Việt"><br>2. Đăng nhập Keycloak tiếng Việt</td>
    <td width="25%"><img src="../../../docs/images/di-dong/03-vi-tin-chi.webp" alt="Ví tín chỉ của hợp tác xã"><br>3. Ví tín chỉ: đã cấp, đã bán, trong ví</td>
    <td width="25%"><img src="../../../docs/images/di-dong/04-danh-sach-lo.webp" alt="Danh sách lô đất"><br>4. Danh sách lô đất</td>
  </tr>
  <tr>
    <td width="25%"><img src="../../../docs/images/di-dong/05-chi-tiet-lo.webp" alt="Chi tiết lô và các kỳ đo carbon"><br>5. Chi tiết lô và các kỳ đo</td>
    <td width="25%"><img src="../../../docs/images/di-dong/06-kiem-chung-hop-le.webp" alt="Kiểm chứng sê-ri hợp lệ"><br>6. Kiểm chứng sê-ri: "Toàn vẹn."</td>
    <td width="25%"><img src="../../../docs/images/di-dong/07-kiem-chung-seri-sai.webp" alt="Kiểm chứng sê-ri giả"><br>7. Sê-ri giả: "Không có bản ghi."</td>
    <td width="25%"><img src="../../../docs/images/di-dong/08-quet-qr.webp" alt="Màn quét mã QR"><br>8. Quét mã QR</td>
  </tr>
</table>

<p align="center"><img src="../../../docs/images/di-dong/demo-app.gif" alt="Luồng app di động: đăng nhập, ví tín chỉ, lô đất, kiểm chứng" width="300"></p>

## Chuẩn bị
- Flutter 3.50 trở lên (`brew install --cask flutter`), kiểm bằng `flutter doctor`.
- Android: Android SDK (Android Studio hoặc command-line tools), JDK 21 (lint của Gradle khi build release cần JDK 21).
- iOS: Xcode 27, chỉ trên macOS.

```bash
cd domains/carbon/di-dong
flutter pub get
```

## Chạy
Mặc định app nối tới bản demo công khai https://carbonfarm.dzfullstack.com:

```bash
flutter run
```

Chạy với stack cục bộ của đội (`task up` ở thư mục gốc repo, gateway ở cổng 9080):

```bash
# iOS Simulator: localhost của máy Mac
flutter run --dart-define=API_URL=http://localhost:9080
# Máy ảo Android: chuyển cổng 9080 của máy ảo về máy thật trước (Keycloak cấp token cho đúng địa chỉ localhost:9080)
adb reverse tcp:9080 tcp:9080
flutter run --dart-define=API_URL=http://localhost:9080
```

Tài khoản mẫu và cách lấy mật khẩu (do OpenBao sinh): [`docs/thu-nghiem.md`](../../../docs/thu-nghiem.md). App chỉ cho HTTP thường với `localhost`; mọi địa chỉ khác phải là HTTPS.

## Kiểm thử và build
```bash
flutter analyze
flutter test                                   # API với HTTP giả, màn kiểm chứng và hợp tác xã
flutter build apk --release                    # build/app/outputs/flutter-apk/app-release.apk
flutter build ios --release --no-codesign      # chỉ trên macOS
```

Muốn APK hay bản iOS trỏ tới gateway khác thì thêm `--dart-define=API_URL=https://...` vào lệnh build.

- Không có Android SDK trên máy cũng được: CI (job `di-dong`) build APK ở mọi PR, tải từ mục Artifacts (`carbonfarm-apk`) của lần chạy. Mỗi bản phát hành có sẵn `carbonfarm-X.Y.Z.apk` trong GitHub Release, mã băm ghi trong `SHA256SUMS`.
- APK release đang ký bằng khóa debug: cài thử được, chưa lên được Google Play.
- Lên TestFlight cần đặt DEVELOPMENT_TEAM của đội trong Xcode; trong repo để trống.

## Cấu trúc
```text
lib/
├── main.dart              # app, ba thẻ: Hợp tác xã · Campus · Kiểm chứng
├── cau_hinh.dart          # API_URL, client Keycloak, đường quay về
├── dang_nhap.dart         # phiên Keycloak (AppAuth), token, đăng xuất
├── giao_dien.dart         # màu thương hiệu #0b6351, chữ to, khung báo lỗi
├── api/                   # graphql.dart, hop_tac_xa.dart, campus.dart, kiem_chung.dart, loi.dart
└── man_hinh/              # hop_tac_xa.dart, chi_tiet_lo.dart, campus.dart, kiem_chung.dart, quet_qr.dart
test/                      # api_test.dart, man_hinh_test.dart, du_lieu_gia.dart
```

- Biểu tượng app sinh từ logo đội: `dart run flutter_launcher_icons`, ảnh nguồn `assets/icon-app.png` (1024×1024, nền trắng, không kênh alpha).
- Giấy phép thư viện: mục "App di động" trong [`DEPENDENCIES.md`](../../../DEPENDENCIES.md).

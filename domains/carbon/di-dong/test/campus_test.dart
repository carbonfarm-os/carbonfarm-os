// SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:convert';

import 'package:carbonfarm/api/campus.dart';
import 'package:carbonfarm/api/graphql.dart';
import 'package:carbonfarm/giao_dien.dart';
import 'package:carbonfarm/man_hinh/campus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'du_lieu_gia.dart';

Map<String, dynamic> _duLieuCampusMau({String vaiTro = 'nguoi_duyet'}) => {
  'data': {
    'campusVaiTroCuaToi': {
      'don_vi_id': '00000000-0000-4000-8000-00000000d001',
      'ma_don_vi': 'CAMPUS-CNTT',
      'ten_don_vi': 'Khoa Công nghệ Thông tin',
      'ho_ten': 'Cán bộ duyệt Mẫu A',
      'vai_tro': vaiTro,
    },
    'campusTongHopDonVi': {
      'ma_don_vi': 'CAMPUS-CNTT',
      'ten_don_vi': 'Khoa Công nghệ Thông tin',
      'so_hoat_dong_duyet': 3,
      'so_cho_duyet': 2,
      'so_tu_choi': 0,
      'so_co_uoc_tinh': 3,
      'so_thieu_baseline': 0,
      'tong_avoided_kg': 2.45,
      'tong_diem_xanh': 30,
    },
    'campusHoChieuCuaToi': {
      'ma_don_vi': 'CAMPUS-CNTT',
      'ten_don_vi': 'Khoa Công nghệ Thông tin',
      'so_hoat_dong_duyet': 2,
      'so_cho_duyet': 1,
      'so_tu_choi': 0,
      'so_co_uoc_tinh': 2,
      'so_thieu_baseline': 0,
      'tong_avoided_kg': 1.5,
      'tong_diem_xanh': 20,
    },
    'allCampusChienDiches': {
      'nodes': [
        {
          'rowId': '00000000-0000-4000-8000-00000000c001',
          'ma': 'CD-2026-Q4',
          'ten': 'Tháng đi xe đạp xanh',
          'moTa': 'Khuyến khích đạp xe đến trường',
          'tuNgay': '2026-10-01',
          'denNgay': '2026-12-31',
          'trangThai': 'dang_mo',
        },
      ],
    },
    'allCampusHeSoPhatThais': {
      'nodes': [
        {
          'rowId': 'h1',
          'ma': 'xe_dap',
          'ten': 'Xe đạp',
          'heSoKgCo2EKm': '0',
          'donViDo': 'kgCO2e/km',
          'phienBan': 'v1',
          'nguon': 'fixture',
          'laFixture': true,
        },
        {
          'rowId': 'h2',
          'ma': 'xe_may',
          'ten': 'Xe máy',
          'heSoKgCo2EKm': '0.103',
          'donViDo': 'kgCO2e/km',
          'phienBan': 'v1',
          'nguon': 'fixture',
          'laFixture': true,
        },
      ],
    },
    'allCampusHoatDongs': {
      'nodes': [
        {
          'rowId': '00000000-0000-4000-8000-00000000f001',
          'chienDichId': '00000000-0000-4000-8000-00000000c001',
          'nguoiGuiTen': 'Sinh viên Mẫu Một',
          'ngayThucHien': '2026-12-05',
          'phuongTienThucTe': 'xe_dap',
          'phuongTienThayThe': 'xe_may',
          'quangDuongKm': '5',
          'nguonDuLieu': 'mobile',
          'phienBanPhuongPhap': 'v1',
          'avoidedKg': '0.515',
          'trangThai': 'cho_duyet',
          'lyDoTuChoi': null,
          'flowRunId': 'flow-1234567890ab',
          'workflowTrangThai': 'COMPLETED',
          'taoLuc': '2026-12-05T08:00:00Z',
          'laCuaToi': false,
        },
        {
          'rowId': '00000000-0000-4000-8000-00000000f002',
          'chienDichId': '00000000-0000-4000-8000-00000000c001',
          'nguoiGuiTen': 'Cán bộ duyệt Mẫu A',
          'ngayThucHien': '2026-12-04',
          'phuongTienThucTe': 'xe_dap',
          'phuongTienThayThe': 'xe_may',
          'quangDuongKm': '4',
          'nguonDuLieu': 'mobile',
          'phienBanPhuongPhap': 'v1',
          'avoidedKg': '0.412',
          'trangThai': 'cho_duyet',
          'lyDoTuChoi': null,
          'flowRunId': null,
          'workflowTrangThai': '',
          'taoLuc': '2026-12-04T08:00:00Z',
          'laCuaToi': true,
        },
      ],
    },
  },
};

void main() {
  test('tinhUocTinhAvoidedKg tính đúng và giữ null khi thiếu baseline', () {
    const dap = HeSoPhatThaiCampus(
      rowId: '1',
      ma: 'xe_dap',
      ten: 'Xe đạp',
      heSoKgCo2EKm: 0,
      donViDo: 'kgCO2e/km',
      phienBan: 'v1',
      nguon: 'fixture',
      laFixture: true,
    );
    const may = HeSoPhatThaiCampus(
      rowId: '2',
      ma: 'xe_may',
      ten: 'Xe máy',
      heSoKgCo2EKm: 0.103,
      donViDo: 'kgCO2e/km',
      phienBan: 'v1',
      nguon: 'fixture',
      laFixture: true,
    );
    expect(tinhUocTinhAvoidedKg(km: 5, thucTe: dap, thayThe: may), 0.515);
    expect(tinhUocTinhAvoidedKg(km: 5, thucTe: dap, thayThe: null), isNull);
    expect(tinhUocTinhAvoidedKg(km: 0, thucTe: dap, thayThe: may), isNull);
  });

  testWidgets('Màn Campus chưa đăng nhập hiện nút đăng nhập', (tester) async {
    final phien = PhienGia(daDangNhap: false);
    final api = CampusApi(
      GraphqlClient(
        goc: 'https://test.invalid',
        layToken: phien.layToken,
        client: MockClient((_) async => json(_duLieuCampusMau())),
      ),
    );
    await tester.pumpWidget(
      ungDungCarbonFarm(
        home: ManCampus(phien: phien, api: api),
      ),
    );
    expect(find.text('Green Campus'), findsOneWidget);
    expect(find.text('Đăng nhập Green Campus'), findsOneWidget);
  });

  testWidgets('Màn Campus người duyệt tải hộ chiếu, gửi hành động và duyệt chéo', (tester) async {
    final phien = PhienGia(daDangNhap: true);
    var daGui = false;
    var daDuyet = false;
    final api = CampusApi(
      GraphqlClient(
        goc: 'https://test.invalid',
        layToken: phien.layToken,
        client: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final q = '${body['query']}';
          if (q.contains('campusGuiHoatDong')) {
            daGui = true;
            return json({
              'data': {
                'campusGuiHoatDong': {'result': '11111111-2222-3333-4444-555555555555'},
              },
            });
          }
          if (q.contains('campusDuyetHoatDongFn')) {
            daDuyet = true;
            return json({
              'data': {
                'campusDuyetHoatDongFn': {'result': 'ok'},
              },
            });
          }
          return json(_duLieuCampusMau());
        }),
      ),
    );

    await tester.pumpWidget(
      ungDungCarbonFarm(
        home: ManCampus(phien: phien, api: api),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('20 điểm'), findsOneWidget);
    expect(find.text('★ Hạng Bạc'), findsOneWidget);
    expect(find.text('Duyệt (2)'), findsOneWidget);

    // Gửi hành động xanh (cuộn xuống trong ListView trước khi bấm)
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gửi hành động xanh'));
    await tester.pumpAndSettle();
    expect(daGui, isTrue);

    // Cuộn lên lại rồi chuyển sang tab Duyệt
    await tester.drag(find.byType(ListView), const Offset(0, 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duyệt (2)'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chặn tự duyệt'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, 200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duyệt (+10đ)'));
    await tester.pumpAndSettle();
    expect(daDuyet, isTrue);
  });
}

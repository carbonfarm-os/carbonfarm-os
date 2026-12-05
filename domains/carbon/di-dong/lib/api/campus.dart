// SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
// API GraphQL của miền Green Campus (schema `campus` trên cùng PostGraphile v5).
// Dùng chung GraphqlClient và phiên đăng nhập Keycloak SSO với Hợp tác xã; tách biệt hoàn toàn với tín chỉ Farm MRV.
import 'graphql.dart';

class VaiTroCampus {
  const VaiTroCampus({
    required this.donViId,
    required this.maDonVi,
    required this.tenDonVi,
    required this.hoTen,
    required this.vaiTro,
  });

  final String donViId;
  final String maDonVi;
  final String tenDonVi;
  final String hoTen;
  final String vaiTro;

  bool get laNguoiDuyet => vaiTro == 'nguoi_duyet';

  factory VaiTroCampus.tuJson(Map<String, dynamic> j) => VaiTroCampus(
    donViId: '${j['don_vi_id'] ?? ''}',
    maDonVi: '${j['ma_don_vi'] ?? ''}',
    tenDonVi: '${j['ten_don_vi'] ?? ''}',
    hoTen: '${j['ho_ten'] ?? ''}',
    vaiTro: '${j['vai_tro'] ?? 'thanh_vien'}',
  );
}

class TongHopCampus {
  const TongHopCampus({
    required this.maDonVi,
    required this.tenDonVi,
    required this.soHoatDongDuyet,
    required this.soChoDuyet,
    required this.soTuChoi,
    required this.soCoUocTinh,
    required this.soThieuBaseline,
    required this.tongAvoidedKg,
    required this.tongDiemXanh,
  });

  final String maDonVi;
  final String tenDonVi;
  final int soHoatDongDuyet;
  final int soChoDuyet;
  final int soTuChoi;
  final int soCoUocTinh;
  final int soThieuBaseline;
  final double tongAvoidedKg;
  final int tongDiemXanh;

  factory TongHopCampus.tuJson(Map<String, dynamic> j) => TongHopCampus(
    maDonVi: '${j['ma_don_vi'] ?? ''}',
    tenDonVi: '${j['ten_don_vi'] ?? ''}',
    soHoatDongDuyet: _soNguyen(j['so_hoat_dong_duyet']),
    soChoDuyet: _soNguyen(j['so_cho_duyet']),
    soTuChoi: _soNguyen(j['so_tu_choi']),
    soCoUocTinh: _soNguyen(j['so_co_uoc_tinh']),
    soThieuBaseline: _soNguyen(j['so_thieu_baseline']),
    tongAvoidedKg: _soThuc(j['tong_avoided_kg']) ?? 0,
    tongDiemXanh: _soNguyen(j['tong_diem_xanh']),
  );
}

class ChienDichCampus {
  const ChienDichCampus({
    required this.rowId,
    required this.ma,
    required this.ten,
    required this.moTa,
    required this.tuNgay,
    required this.denNgay,
    required this.trangThai,
  });

  final String rowId;
  final String ma;
  final String ten;
  final String moTa;
  final String tuNgay;
  final String denNgay;
  final String trangThai;

  bool get dangMo => trangThai == 'dang_mo';

  factory ChienDichCampus.tuJson(Map<String, dynamic> j) => ChienDichCampus(
    rowId: '${j['rowId'] ?? ''}',
    ma: '${j['ma'] ?? ''}',
    ten: '${j['ten'] ?? ''}',
    moTa: '${j['moTa'] ?? ''}',
    tuNgay: '${j['tuNgay'] ?? ''}',
    denNgay: '${j['denNgay'] ?? ''}',
    trangThai: '${j['trangThai'] ?? ''}',
  );
}

class HeSoPhatThaiCampus {
  const HeSoPhatThaiCampus({
    required this.rowId,
    required this.ma,
    required this.ten,
    required this.heSoKgCo2EKm,
    required this.donViDo,
    required this.phienBan,
    required this.nguon,
    required this.laFixture,
  });

  final String rowId;
  final String ma;
  final String ten;
  final double heSoKgCo2EKm;
  final String donViDo;
  final String phienBan;
  final String nguon;
  final bool laFixture;

  factory HeSoPhatThaiCampus.tuJson(Map<String, dynamic> j) => HeSoPhatThaiCampus(
    rowId: '${j['rowId'] ?? ''}',
    ma: '${j['ma'] ?? ''}',
    ten: '${j['ten'] ?? ''}',
    heSoKgCo2EKm: _soThuc(j['heSoKgCo2EKm']) ?? 0,
    donViDo: '${j['donViDo'] ?? 'kgCO2e/km'}',
    phienBan: '${j['phienBan'] ?? ''}',
    nguon: '${j['nguon'] ?? ''}',
    laFixture: j['laFixture'] == true,
  );
}

class HoatDongCampus {
  const HoatDongCampus({
    required this.rowId,
    required this.chienDichId,
    required this.nguoiGuiTen,
    required this.ngayThucHien,
    required this.phuongTienThucTe,
    required this.phuongTienThayThe,
    required this.quangDuongKm,
    required this.nguonDuLieu,
    required this.phienBanPhuongPhap,
    required this.avoidedKg,
    required this.trangThai,
    required this.lyDoTuChoi,
    required this.flowRunId,
    required this.workflowTrangThai,
    required this.taoLuc,
    required this.laCuaToi,
  });

  final String rowId;
  final String chienDichId;
  final String nguoiGuiTen;
  final String ngayThucHien;
  final String phuongTienThucTe;
  final String? phuongTienThayThe;
  final double quangDuongKm;
  final String nguonDuLieu;
  final String phienBanPhuongPhap;
  final double? avoidedKg;
  final String trangThai;
  final String? lyDoTuChoi;
  final String? flowRunId;
  final String workflowTrangThai;
  final String taoLuc;
  final bool laCuaToi;

  bool get choDuyet => trangThai == 'cho_duyet';
  bool get daDuyet => trangThai == 'da_duyet';
  bool get tuChoi => trangThai == 'tu_choi';

  factory HoatDongCampus.tuJson(Map<String, dynamic> j) => HoatDongCampus(
    rowId: '${j['rowId'] ?? ''}',
    chienDichId: '${j['chienDichId'] ?? ''}',
    nguoiGuiTen: '${j['nguoiGuiTen'] ?? ''}',
    ngayThucHien: '${j['ngayThucHien'] ?? ''}',
    phuongTienThucTe: '${j['phuongTienThucTe'] ?? ''}',
    phuongTienThayThe: j['phuongTienThayThe'] as String?,
    quangDuongKm: _soThuc(j['quangDuongKm']) ?? 0,
    nguonDuLieu: '${j['nguonDuLieu'] ?? ''}',
    phienBanPhuongPhap: '${j['phienBanPhuongPhap'] ?? ''}',
    avoidedKg: _soThuc(j['avoidedKg']),
    trangThai: '${j['trangThai'] ?? 'cho_duyet'}',
    lyDoTuChoi: j['lyDoTuChoi'] as String?,
    flowRunId: j['flowRunId'] as String?,
    workflowTrangThai: '${j['workflowTrangThai'] ?? ''}',
    taoLuc: '${j['taoLuc'] ?? ''}',
    laCuaToi: j['laCuaToi'] == true,
  );
}

class DuLieuCampus {
  const DuLieuCampus({
    required this.vaiTro,
    required this.tongHop,
    required this.hoChieu,
    required this.chienDich,
    required this.heSo,
    required this.hoatDong,
  });

  final VaiTroCampus? vaiTro;
  final TongHopCampus? tongHop;
  final TongHopCampus? hoChieu;
  final List<ChienDichCampus> chienDich;
  final List<HeSoPhatThaiCampus> heSo;
  final List<HoatDongCampus> hoatDong;

  List<HoatDongCampus> get dsSapXep => [...hoatDong]..sort((a, b) => b.taoLuc.compareTo(a.taoLuc));
  List<HoatDongCampus> get dsChoDuyet => dsSapXep.where((h) => h.choDuyet).toList();
}

/// Ước tính nhanh avoided_kg = km × (baseline − actual), trả null nếu thiếu baseline (không gán 0).
double? tinhUocTinhAvoidedKg({
  required double? km,
  required HeSoPhatThaiCampus? thucTe,
  required HeSoPhatThaiCampus? thayThe,
}) {
  if (km == null || !km.isFinite || km <= 0 || thucTe == null || thayThe == null) return null;
  return ((km * (thayThe.heSoKgCo2EKm - thucTe.heSoKgCo2EKm)) * 10000).round() / 10000;
}

class CampusApi {
  const CampusApi(this._gql);

  final GraphqlClient _gql;

  static const _truyVanCampus = '''
    {
      campusVaiTroCuaToi
      campusTongHopDonVi
      campusHoChieuCuaToi
      allCampusChienDiches {
        nodes { rowId ma ten moTa tuNgay denNgay trangThai }
      }
      allCampusHeSoPhatThais {
        nodes { rowId ma ten heSoKgCo2EKm donViDo phienBan nguon laFixture }
      }
      allCampusHoatDongs {
        nodes {
          rowId chienDichId nguoiGuiTen ngayThucHien phuongTienThucTe phuongTienThayThe
          quangDuongKm nguonDuLieu phienBanPhuongPhap avoidedKg trangThai lyDoTuChoi
          flowRunId workflowTrangThai taoLuc laCuaToi
        }
      }
    }
  ''';

  static const _guiHoatDong = r'''
    mutation($cd: UUID, $ngay: Date, $thucTe: String, $thayThe: String, $km: BigFloat, $khoa: String) {
      campusGuiHoatDong(input: {
        chienDichId: $cd
        ngayThucHien: $ngay
        phuongTienThucTe: $thucTe
        phuongTienThayThe: $thayThe
        quangDuongKm: $km
        khoaTrung: $khoa
      }) { result }
    }
  ''';

  static const _duyetHoatDong = r'''
    mutation($id: UUID, $chapNhan: Boolean, $lyDo: String, $khoa: String) {
      campusDuyetHoatDongFn(input: {
        hoatDongId: $id
        chapNhan: $chapNhan
        lyDo: $lyDo
        khoaTrung: $khoa
      }) { result }
    }
  ''';

  Future<DuLieuCampus> taiDuLieu() async {
    final d = await _gql.truyVan(_truyVanCampus);
    final vtJson = d['campusVaiTroCuaToi'];
    final thJson = d['campusTongHopDonVi'];
    final hcJson = d['campusHoChieuCuaToi'];
    return DuLieuCampus(
      vaiTro: vtJson is Map<String, dynamic> ? VaiTroCampus.tuJson(vtJson) : null,
      tongHop: thJson is Map<String, dynamic> ? TongHopCampus.tuJson(thJson) : null,
      hoChieu: hcJson is Map<String, dynamic> ? TongHopCampus.tuJson(hcJson) : null,
      chienDich: _nodes(d['allCampusChienDiches']).map(ChienDichCampus.tuJson).toList(),
      heSo: _nodes(d['allCampusHeSoPhatThais']).map(HeSoPhatThaiCampus.tuJson).toList(),
      hoatDong: _nodes(d['allCampusHoatDongs']).map(HoatDongCampus.tuJson).toList(),
    );
  }

  Future<String> guiHoatDong({
    required String chienDichId,
    required String ngayThucHien,
    required String phuongTienThucTe,
    String? phuongTienThayThe,
    required double quangDuongKm,
    required String khoaTrung,
  }) async {
    final d = await _gql.truyVan(_guiHoatDong, {
      'cd': chienDichId,
      'ngay': ngayThucHien,
      'thucTe': phuongTienThucTe,
      'thayThe': (phuongTienThayThe == null || phuongTienThayThe.isEmpty) ? null : phuongTienThayThe,
      'km': quangDuongKm,
      'khoa': khoaTrung,
    });
    final kq = d['campusGuiHoatDong'] as Map<String, dynamic>?;
    return '${kq?['result'] ?? ''}';
  }

  Future<void> duyetHoatDong({
    required String hoatDongId,
    required bool chapNhan,
    String? lyDo,
    required String khoaTrung,
  }) async {
    await _gql.truyVan(_duyetHoatDong, {
      'id': hoatDongId,
      'chapNhan': chapNhan,
      'lyDo': (lyDo == null || lyDo.trim().isEmpty) ? null : lyDo.trim(),
      'khoa': khoaTrung,
    });
  }
}

List<Map<String, dynamic>> _nodes(Object? raw) {
  if (raw is! Map<String, dynamic>) return const [];
  final n = raw['nodes'];
  if (n is! List) return const [];
  return n.whereType<Map<String, dynamic>>().toList();
}

int _soNguyen(Object? v) => v is num ? v.toInt() : (int.tryParse('$v') ?? 0);

double? _soThuc(Object? v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse('$v');
}

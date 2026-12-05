// SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors
// SPDX-License-Identifier: GPL-3.0-or-later
// Màn hình Green Campus trên app di động: đồng bộ đầy đủ với trang /campus trên web
// (Hộ chiếu Xanh, Gửi hành động xanh, Lịch sử & lọc trạng thái, và Duyệt chéo cho Người duyệt).
import 'dart:math';

import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api/campus.dart';
import '../api/loi.dart';
import '../dang_nhap.dart';
import '../giao_dien.dart';

class ManCampus extends StatefulWidget {
  const ManCampus({super.key, required this.phien, required this.api});

  final PhienDangNhap phien;
  final CampusApi api;

  @override
  State<ManCampus> createState() => _ManCampusState();
}

enum _TabCampus { gui, hoChieu, duyet }

class _ManCampusState extends State<ManCampus> {
  DuLieuCampus? _du;
  bool _dangTai = false;
  Object? _loi;
  bool _dangDangNhap = false;
  String? _loiDangNhap;

  _TabCampus _tab = _TabCampus.gui;
  String _locTrangThai = 'tat_ca';

  // Form gửi hành động
  String _chienDichId = '';
  late String _ngayThucHien;
  String _phuongTienThucTe = 'xe_dap';
  String _phuongTienThayThe = 'xe_may';
  final _kmCtrl = TextEditingController(text: '5');
  late String _khoaGui;
  bool _dangGui = false;
  String? _loiGui;
  String? _thanhCongGui;

  // Duyệt chéo
  final Map<String, TextEditingController> _lyDoCtrl = {};
  String? _dangDuyetId;
  String? _loiDuyet;
  String? _thanhCongDuyet;

  @override
  void initState() {
    super.initState();
    _ngayThucHien = _homNayIso();
    _khoaGui = _taoKhoa();
    widget.phien.addListener(_khiDoiPhien);
    if (widget.phien.daDangNhap) _tai();
  }

  @override
  void dispose() {
    widget.phien.removeListener(_khiDoiPhien);
    _kmCtrl.dispose();
    for (final c in _lyDoCtrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _homNayIso() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _taoKhoa() {
    final r = Random.secure();
    final hex = List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
    return 'mob-${DateTime.now().millisecondsSinceEpoch}-$hex';
  }

  TextEditingController _ctrlLyDo(String id) => _lyDoCtrl.putIfAbsent(id, TextEditingController.new);

  void _khiDoiPhien() {
    if (!mounted) return;
    if (widget.phien.daDangNhap) {
      _loiDangNhap = null;
      if (_du == null && !_dangTai) _tai();
    } else {
      _du = null;
      _loi = null;
    }
    setState(() {});
  }

  Future<void> _tai() async {
    setState(() {
      _dangTai = true;
      _loi = null;
    });
    try {
      final d = await widget.api.taiDuLieu();
      if (!mounted) return;
      if (_chienDichId.isEmpty && d.chienDich.isNotEmpty) {
        final mo = d.chienDich.where((c) => c.dangMo).firstOrNull ?? d.chienDich.first;
        _chienDichId = mo.rowId;
      }
      setState(() => _du = d);
    } on LoiHetPhien {
      _loiDangNhap = const LoiHetPhien().toString();
      await widget.phien.huyPhien();
    } catch (e) {
      if (mounted) setState(() => _loi = e);
    } finally {
      if (mounted) setState(() => _dangTai = false);
    }
  }

  Future<void> _dangNhap() async {
    setState(() {
      _dangDangNhap = true;
      _loiDangNhap = null;
    });
    try {
      await widget.phien.dangNhap();
    } on FlutterAppAuthUserCancelledException {
      // Người dùng đóng trang đăng nhập: không coi là lỗi.
    } catch (_) {
      _loiDangNhap = 'Không mở được trang đăng nhập. Kiểm tra mạng rồi thử lại.';
    } finally {
      if (mounted) setState(() => _dangDangNhap = false);
    }
  }

  Future<void> _chonNgay() async {
    final hienTai = DateTime.tryParse(_ngayThucHien) ?? DateTime.now();
    final chon = await showDatePicker(
      context: context,
      initialDate: hienTai,
      firstDate: DateTime(2025),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (chon != null && mounted) {
      final y = chon.year.toString().padLeft(4, '0');
      final m = chon.month.toString().padLeft(2, '0');
      final d = chon.day.toString().padLeft(2, '0');
      setState(() => _ngayThucHien = '$y-$m-$d');
    }
  }

  Future<void> _guiHoatDong() async {
    setState(() {
      _loiGui = null;
      _thanhCongGui = null;
    });
    if (_chienDichId.isEmpty) {
      setState(() => _loiGui = 'Vui lòng chọn chiến dịch.');
      return;
    }
    final km = double.tryParse(_kmCtrl.text.trim().replaceAll(',', '.'));
    if (km == null || !km.isFinite || km <= 0 || km > 500) {
      setState(() => _loiGui = 'Quãng đường phải lớn hơn 0 và không vượt 500 km.');
      return;
    }
    setState(() => _dangGui = true);
    try {
      final id = await widget.api.guiHoatDong(
        chienDichId: _chienDichId,
        ngayThucHien: _ngayThucHien,
        phuongTienThucTe: _phuongTienThucTe,
        phuongTienThayThe: _phuongTienThayThe.isEmpty ? null : _phuongTienThayThe,
        quangDuongKm: km,
        khoaTrung: _khoaGui,
      );
      if (!mounted) return;
      final ngan = id.length > 8 ? '${id.substring(0, 8)}…' : id;
      setState(() {
        _thanhCongGui = 'Đã gửi hoạt động ($ngan) ở trạng thái Chờ duyệt.';
        _khoaGui = _taoKhoa();
      });
      await _tai();
    } on LoiHetPhien {
      _loiDangNhap = const LoiHetPhien().toString();
      await widget.phien.huyPhien();
    } catch (e) {
      if (mounted) setState(() => _loiGui = '$e');
    } finally {
      if (mounted) setState(() => _dangGui = false);
    }
  }

  Future<void> _xuLyDuyet(String id, bool chapNhan) async {
    setState(() {
      _loiDuyet = null;
      _thanhCongDuyet = null;
    });
    final lyDo = _ctrlLyDo(id).text.trim();
    if (!chapNhan && lyDo.isEmpty) {
      setState(() => _loiDuyet = 'Vui lòng nhập lý do trước khi từ chối.');
      return;
    }
    setState(() => _dangDuyetId = id);
    try {
      await widget.api.duyetHoatDong(
        hoatDongId: id,
        chapNhan: chapNhan,
        lyDo: lyDo.isEmpty ? null : lyDo,
        khoaTrung: _taoKhoa(),
      );
      if (!mounted) return;
      _ctrlLyDo(id).clear();
      setState(() {
        _thanhCongDuyet = chapNhan ? 'Đã duyệt hoạt động và cộng +10 điểm xanh.' : 'Đã từ chối hoạt động kèm lý do.';
      });
      await _tai();
    } on LoiHetPhien {
      _loiDangNhap = const LoiHetPhien().toString();
      await widget.phien.huyPhien();
    } catch (e) {
      if (mounted) setState(() => _loiDuyet = '$e');
    } finally {
      if (mounted) setState(() => _dangDuyetId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nd = widget.phien.nguoiDung;
    if (nd == null) {
      return _ManMoDauCampus(dangMo: _dangDangNhap, loi: _loiDangNhap, onDangNhap: _dangNhap);
    }
    final vt = _du?.vaiTro;
    return Material(
      color: mauNen,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FHeader(
              title: Text(
                'Green Campus',
                style: context.chu.display.lg.copyWith(fontWeight: FontWeight.w700, color: mauChu, height: 1.2),
              ),
              suffixes: [
                FHeaderAction(icon: const Icon(FLucideIcons.refreshCw), onPress: _dangTai ? null : _tai),
                FHeaderAction(icon: const Icon(FLucideIcons.logOut), onPress: () => widget.phien.dangXuat()),
              ],
            ),
            if (vt != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  '${vt.tenDonVi} · ${vt.laNguoiDuyet ? "Người duyệt" : "Thành viên"} (${vt.hoTen})',
                  style: context.chu.body.sm.copyWith(color: mauChuPhu),
                ),
              ),
            Expanded(child: _noiDung()),
          ],
        ),
      ),
    );
  }

  Widget _noiDung() {
    if (_dangTai && _du == null) {
      return const Center(child: CircularProgressIndicator(color: mauChinh));
    }
    if (_loi != null && _du == null) {
      return KhungThongBao(
        icon: FLucideIcons.wifiOff,
        tieuDe: 'Không tải được Green Campus',
        noiDung: '$_loi',
        nut: 'Thử lại',
        onNhan: _tai,
      );
    }
    final d = _du;
    if (d == null) return const SizedBox.shrink();

    final hsMap = {for (final h in d.heSo) h.ma: h};
    final cdMap = {for (final c in d.chienDich) c.rowId: c};
    final choDuyetCount = d.dsChoDuyet.length;

    return RefreshIndicator(
      color: mauChinh,
      onRefresh: _tai,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          _TheHoChieu(vaiTro: d.vaiTro, tongHop: d.tongHop, hoChieu: d.hoChieu),
          const SizedBox(height: 14),
          _ThanhTabCampus(tab: _tab, soChoDuyet: choDuyetCount, onChon: (t) => setState(() => _tab = t)),
          const SizedBox(height: 14),
          if (_tab == _TabCampus.gui) _phanGui(d, hsMap),
          if (_tab == _TabCampus.hoChieu) _phanHoChieu(d, hsMap, cdMap),
          if (_tab == _TabCampus.duyet) _phanDuyet(d, hsMap, cdMap),
        ],
      ),
    );
  }

  Widget _phanGui(DuLieuCampus d, Map<String, HeSoPhatThaiCampus> hsMap) {
    final chu = context.chu;
    final km = double.tryParse(_kmCtrl.text.trim().replaceAll(',', '.'));
    final uocTinh = tinhUocTinhAvoidedKg(
      km: km,
      thucTe: hsMap[_phuongTienThucTe],
      thayThe: _phuongTienThayThe.isEmpty ? null : hsMap[_phuongTienThayThe],
    );

    return TheNoiDung(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Ghi nhận hành động xanh',
            style: chu.display.md.copyWith(fontWeight: FontWeight.w700, color: mauChu),
          ),
          const SizedBox(height: 4),
          Text(
            'Điểm xanh (+10) được cộng sau khi Người duyệt phê duyệt. Dữ liệu tách biệt với tín chỉ Farm MRV.',
            style: chu.body.xs.copyWith(color: mauChuPhu),
          ),
          const SizedBox(height: 14),
          if (_loiGui != null) ...[_HopThongBao(noiDung: _loiGui!, laLoi: true), const SizedBox(height: 12)],
          if (_thanhCongGui != null) ...[
            _HopThongBao(noiDung: _thanhCongGui!, laLoi: false),
            const SizedBox(height: 12),
          ],

          // Chiến dịch
          Text(
            'Chiến dịch',
            style: chu.body.sm.copyWith(fontWeight: FontWeight.w600, color: mauChu),
          ),
          const SizedBox(height: 6),
          if (d.chienDich.isEmpty)
            Text('Chưa có chiến dịch nào.', style: chu.body.sm.copyWith(color: mauChuPhu))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in d.chienDich)
                  _NutChip(
                    nhan: '${c.ten}${c.dangMo ? "" : " (đóng)"}',
                    dangChon: _chienDichId == c.rowId,
                    onNhan: () => setState(() => _chienDichId = c.rowId),
                  ),
              ],
            ),
          const SizedBox(height: 14),

          // Ngày thực hiện & Quãng đường
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ngày thực hiện',
                      style: chu.body.sm.copyWith(fontWeight: FontWeight.w600, color: mauChu),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _chonNgay,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: mauNen,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: mauVien),
                        ),
                        child: Row(
                          children: [
                            const Icon(FLucideIcons.calendar, size: 16, color: mauChinh),
                            const SizedBox(width: 8),
                            Text(ngayVn(_ngayThucHien), style: chu.body.sm.copyWith(color: mauChu)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quãng đường (km)',
                      style: chu.body.sm.copyWith(fontWeight: FontWeight.w600, color: mauChu),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _kmCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: mauNen,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: mauVien),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: mauVien),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Phương tiện thực tế
          Text(
            'Phương tiện thực tế',
            style: chu.body.sm.copyWith(fontWeight: FontWeight.w600, color: mauChu),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final h in d.heSo)
                _NutChip(
                  nhan: h.ten,
                  dangChon: _phuongTienThucTe == h.ma,
                  onNhan: () => setState(() => _phuongTienThucTe = h.ma),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Phương tiện thay thế (baseline)
          Text(
            'Phương tiện thay thế (baseline)',
            style: chu.body.sm.copyWith(fontWeight: FontWeight.w600, color: mauChu),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _NutChip(
                nhan: 'Không chọn (thiếu baseline)',
                dangChon: _phuongTienThayThe.isEmpty,
                onNhan: () => setState(() => _phuongTienThayThe = ''),
              ),
              for (final h in d.heSo)
                _NutChip(
                  nhan: h.ten,
                  dangChon: _phuongTienThayThe == h.ma,
                  onNhan: () => setState(() => _phuongTienThayThe = h.ma),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Ước tính avoided_kg
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: mauNhat,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: mauVien),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ước tính CO₂ tránh phát thải',
                  style: chu.body.xs.copyWith(fontWeight: FontWeight.w600, color: mauChinhDam),
                ),
                const SizedBox(height: 4),
                if (_phuongTienThayThe.isEmpty)
                  Text(
                    'Thiếu baseline — hệ thống giữ trống (không gán 0), vẫn tính +10 điểm khi được duyệt.',
                    style: chu.body.xs.copyWith(color: mauChuPhu),
                  )
                else if (uocTinh == null)
                  Text('Nhập quãng đường hợp lệ (> 0 km).', style: chu.body.xs.copyWith(color: mauXau))
                else
                  Text(
                    '${uocTinh > 0 ? "+" : ""}${soVn(uocTinh, le: 4)} kgCO₂e',
                    style: chu.display.md.copyWith(fontWeight: FontWeight.w700, color: uocTinh < 0 ? mauXau : mauChinh),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          FButton(onPress: _dangGui ? null : _guiHoatDong, child: Text(_dangGui ? 'Đang gửi…' : 'Gửi hành động xanh')),
        ],
      ),
    );
  }

  Widget _phanHoChieu(DuLieuCampus d, Map<String, HeSoPhatThaiCampus> hsMap, Map<String, ChienDichCampus> cdMap) {
    final chu = context.chu;
    final ds = _locTrangThai == 'tat_ca' ? d.dsSapXep : d.dsSapXep.where((h) => h.trangThai == _locTrangThai).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _NutChip(
              nhan: 'Tất cả (${d.hoatDong.length})',
              dangChon: _locTrangThai == 'tat_ca',
              onNhan: () => setState(() => _locTrangThai = 'tat_ca'),
            ),
            _NutChip(
              nhan: 'Đã duyệt',
              dangChon: _locTrangThai == 'da_duyet',
              onNhan: () => setState(() => _locTrangThai = 'da_duyet'),
            ),
            _NutChip(
              nhan: 'Chờ duyệt',
              dangChon: _locTrangThai == 'cho_duyet',
              onNhan: () => setState(() => _locTrangThai = 'cho_duyet'),
            ),
            _NutChip(
              nhan: 'Từ chối',
              dangChon: _locTrangThai == 'tu_choi',
              onNhan: () => setState(() => _locTrangThai = 'tu_choi'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (ds.isEmpty)
          TheNoiDung(
            child: Text(
              'Chưa có hoạt động nào trong bộ lọc này.',
              style: chu.body.sm.copyWith(color: mauChuPhu),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final h in ds) ...[_TheHoatDong(h: h, hsMap: hsMap, cdMap: cdMap), const SizedBox(height: 10)],
      ],
    );
  }

  Widget _phanDuyet(DuLieuCampus d, Map<String, HeSoPhatThaiCampus> hsMap, Map<String, ChienDichCampus> cdMap) {
    final chu = context.chu;
    final laNguoiDuyet = d.vaiTro?.laNguoiDuyet ?? false;
    final ds = d.dsChoDuyet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!laNguoiDuyet) ...[
          const _HopThongBao(
            noiDung: 'Tài khoản hiện tại có vai trò Thành viên. Chỉ Người duyệt của đơn vị mới phê duyệt/từ chối được.',
            laLoi: false,
          ),
          const SizedBox(height: 12),
        ],
        if (_loiDuyet != null) ...[_HopThongBao(noiDung: _loiDuyet!, laLoi: true), const SizedBox(height: 12)],
        if (_thanhCongDuyet != null) ...[
          _HopThongBao(noiDung: _thanhCongDuyet!, laLoi: false),
          const SizedBox(height: 12),
        ],
        if (ds.isEmpty)
          TheNoiDung(
            child: Text(
              'Không có hoạt động nào đang chờ duyệt.',
              style: chu.body.sm.copyWith(color: mauChuPhu),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final h in ds) ...[
            _TheHoatDong(
              h: h,
              hsMap: hsMap,
              cdMap: cdMap,
              khungDuyet: laNguoiDuyet
                  ? (h.laCuaToi
                        ? Text(
                            'Chặn tự duyệt: cần Người duyệt khác trong đơn vị xác nhận.',
                            style: chu.body.xs.copyWith(color: mauChuPhu, fontStyle: FontStyle.italic),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _ctrlLyDo(h.rowId),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Lý do từ chối (bắt buộc nếu từ chối)',
                                  filled: true,
                                  fillColor: mauNen,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(color: mauVien),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(color: mauVien),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: FButton(
                                      onPress: _dangDuyetId == h.rowId ? null : () => _xuLyDuyet(h.rowId, true),
                                      child: Text(_dangDuyetId == h.rowId ? 'Đang xử lý…' : 'Duyệt (+10đ)'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FButton(
                                      variant: FButtonVariant.destructive,
                                      onPress: _dangDuyetId == h.rowId ? null : () => _xuLyDuyet(h.rowId, false),
                                      child: const Text('Từ chối'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ))
                  : null,
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _TheHoChieu extends StatelessWidget {
  const _TheHoChieu({required this.vaiTro, required this.tongHop, required this.hoChieu});

  final VaiTroCampus? vaiTro;
  final TongHopCampus? tongHop;
  final TongHopCampus? hoChieu;

  @override
  Widget build(BuildContext context) {
    final chu = context.chu;
    final diem = hoChieu?.tongDiemXanh ?? 0;
    final hang = diem >= 50 ? 'Hạng Vàng' : (diem >= 20 ? 'Hạng Bạc' : 'Hạng Đồng');
    final co2 = tongHop?.tongAvoidedKg ?? 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [mauChinh, mauChinhDam],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  vaiTro == null ? 'HỘ CHIẾU XANH' : 'HỘ CHIẾU XANH · ${vaiTro!.maDonVi}',
                  style: chu.body.xs.copyWith(color: const Color(0xFFD6EFE6), fontWeight: FontWeight.w600),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(99)),
                child: Text(
                  '★ $hang',
                  style: chu.body.xs.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Điểm xanh của tôi', style: chu.body.xs.copyWith(color: const Color(0xFFD6EFE6))),
                    const SizedBox(height: 2),
                    Text(
                      '$diem điểm',
                      style: chu.display.xl.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CO₂ tránh phát thải (đơn vị)', style: chu.body.xs.copyWith(color: const Color(0xFFD6EFE6))),
                    const SizedBox(height: 2),
                    Text(
                      '${co2 > 0 ? "+" : ""}${soVn(co2, le: 2)} kg',
                      style: chu.display.xl.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _PillTrangThai('Đã duyệt: ${tongHop?.soHoatDongDuyet ?? 0}'),
              const SizedBox(width: 8),
              _PillTrangThai('Chờ duyệt: ${tongHop?.soChoDuyet ?? 0}'),
              const SizedBox(width: 8),
              _PillTrangThai('Từ chối: ${tongHop?.soTuChoi ?? 0}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillTrangThai extends StatelessWidget {
  const _PillTrangThai(this.nhan);
  final String nhan;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(8)),
    child: Text(nhan, style: context.chu.body.xs.copyWith(color: Colors.white)),
  );
}

class _ThanhTabCampus extends StatelessWidget {
  const _ThanhTabCampus({required this.tab, required this.soChoDuyet, required this.onChon});

  final _TabCampus tab;
  final int soChoDuyet;
  final ValueChanged<_TabCampus> onChon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: mauVien),
    ),
    child: Row(
      children: [
        _o(context, _TabCampus.gui, 'Gửi hành động'),
        _o(context, _TabCampus.hoChieu, 'Hộ chiếu'),
        _o(context, _TabCampus.duyet, soChoDuyet > 0 ? 'Duyệt ($soChoDuyet)' : 'Duyệt'),
      ],
    ),
  );

  Widget _o(BuildContext context, _TabCampus giaTri, String nhan) {
    final chon = tab == giaTri;
    return Expanded(
      child: InkWell(
        onTap: () => onChon(giaTri),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: chon ? mauChinh : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            nhan,
            textAlign: TextAlign.center,
            style: context.chu.body.xs.copyWith(
              color: chon ? Colors.white : mauChuPhu,
              fontWeight: chon ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _TheHoatDong extends StatelessWidget {
  const _TheHoatDong({required this.h, required this.hsMap, required this.cdMap, this.khungDuyet});

  final HoatDongCampus h;
  final Map<String, HeSoPhatThaiCampus> hsMap;
  final Map<String, ChienDichCampus> cdMap;
  final Widget? khungDuyet;

  @override
  Widget build(BuildContext context) {
    final chu = context.chu;
    final tenThucTe = hsMap[h.phuongTienThucTe]?.ten ?? h.phuongTienThucTe;
    final tenThayThe = h.phuongTienThayThe == null
        ? 'Thiếu baseline'
        : (hsMap[h.phuongTienThayThe!]?.ten ?? h.phuongTienThayThe!);
    final tenCd = cdMap[h.chienDichId]?.ten ?? '';
    final nhanTt = h.daDuyet ? 'Đã duyệt' : (h.tuChoi ? 'Từ chối' : 'Chờ duyệt');
    final mauNenTt = h.daDuyet ? mauNhat : (h.tuChoi ? mauXauNhat : const Color(0xFFFFF4DE));
    final mauChuTt = h.daDuyet ? mauChinhDam : (h.tuChoi ? mauXau : const Color(0xFF9A5B00));

    return TheNoiDung(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$tenThucTe · ${soVn(h.quangDuongKm, le: 1)} km',
                  style: chu.body.md.copyWith(fontWeight: FontWeight.w700, color: mauChu),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: mauNenTt, borderRadius: BorderRadius.circular(99)),
                child: Text(
                  nhanTt,
                  style: chu.body.xs.copyWith(color: mauChuTt, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${ngayVn(h.ngayThucHien)} · ${h.nguoiGuiTen}${h.laCuaToi ? " (của tôi)" : ""}',
            style: chu.body.xs.copyWith(color: mauChuPhu),
          ),
          if (tenCd.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Chiến dịch: $tenCd', style: chu.body.xs.copyWith(color: mauChuPhu)),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text('Thay thế: $tenThayThe', style: chu.body.xs.copyWith(color: mauChuPhu)),
              ),
              Text(
                h.avoidedKg == null
                    ? 'Chưa ước tính'
                    : '${h.avoidedKg! > 0 ? "+" : ""}${soVn(h.avoidedKg!, le: 2)} kgCO₂e',
                style: chu.body.sm.copyWith(
                  fontWeight: FontWeight.w700,
                  color: h.avoidedKg == null ? mauChuPhu : mauChinh,
                ),
              ),
            ],
          ),
          if (h.lyDoTuChoi != null && h.lyDoTuChoi!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Lý do từ chối: ${h.lyDoTuChoi}', style: chu.body.xs.copyWith(color: mauXau)),
          ],
          if (h.flowRunId != null && h.flowRunId!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Prefect: ${h.flowRunId!.length > 10 ? "${h.flowRunId!.substring(0, 10)}…" : h.flowRunId} (${h.workflowTrangThai})',
              style: chu.body.xs.copyWith(color: mauChuPhu),
            ),
          ],
          if (khungDuyet != null) ...[const SizedBox(height: 10), khungDuyet!],
        ],
      ),
    );
  }
}

class _NutChip extends StatelessWidget {
  const _NutChip({required this.nhan, required this.dangChon, required this.onNhan});

  final String nhan;
  final bool dangChon;
  final VoidCallback onNhan;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onNhan,
    borderRadius: BorderRadius.circular(99),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: dangChon ? mauChinh : mauNen,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: dangChon ? mauChinh : mauVien),
      ),
      child: Text(
        nhan,
        style: context.chu.body.xs.copyWith(
          color: dangChon ? Colors.white : mauChu,
          fontWeight: dangChon ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
  );
}

class _HopThongBao extends StatelessWidget {
  const _HopThongBao({required this.noiDung, required this.laLoi});

  final String noiDung;
  final bool laLoi;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: laLoi ? mauXauNhat : mauNhat,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: laLoi ? mauXau : mauVien),
    ),
    child: Text(
      noiDung,
      style: context.chu.body.xs.copyWith(color: laLoi ? mauXau : mauChinhDam, fontWeight: FontWeight.w500),
    ),
  );
}

class _ManMoDauCampus extends StatelessWidget {
  const _ManMoDauCampus({required this.dangMo, required this.loi, required this.onDangNhap});

  final bool dangMo;
  final String? loi;
  final VoidCallback onDangNhap;

  @override
  Widget build(BuildContext context) {
    final chu = context.chu;
    return Material(
      color: mauNen,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: mauNhat, shape: BoxShape.circle),
                child: const Icon(FLucideIcons.graduationCap, size: 36, color: mauChinh),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Green Campus',
              style: chu.display.xl.copyWith(fontWeight: FontWeight.w700, color: mauChu),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Hộ chiếu hành động xanh — ghi nhận di chuyển xanh, tích lũy +10 điểm mỗi lần duyệt chéo, tách biệt với tín chỉ Farm MRV.',
              style: chu.body.sm.copyWith(color: mauChuPhu),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (loi != null) ...[_HopThongBao(noiDung: loi!, laLoi: true), const SizedBox(height: 14)],
            FButton(
              onPress: dangMo ? null : onDangNhap,
              child: Text(dangMo ? 'Đang mở trang đăng nhập…' : 'Đăng nhập Green Campus'),
            ),
          ],
        ),
      ),
    );
  }
}

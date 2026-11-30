<!-- SPDX-FileCopyrightText: 2026 CarbonFarm OS contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!--
	Miền Green Campus trên cùng lõi DX-OS (Keycloak SSO + APISIX + PostGraphile GraphQL + PostgreSQL RLS + Prefect).
	Dữ liệu nằm hoàn toàn trong schema `campus`, tách biệt với miền Farm MRV (`carbon`).
-->
<script lang="ts">
	import { onMount } from 'svelte';
	import { batDauDangNhap, nguoiDung, tokenHienTai } from '#lib/dang-nhap.ts';
	import { goiGraphql, LoiNghiepVu } from '#lib/graphql.ts';
	import ThanhDieuHuong from '#lib/ThanhDieuHuong.svelte';

	type VaiTro = {
		don_vi_id: string;
		ma_don_vi: string;
		ten_don_vi: string;
		ho_ten: string;
		vai_tro: 'thanh_vien' | 'nguoi_duyet';
	};
	type ChienDich = {
		rowId: string;
		ma: string;
		ten: string;
		moTa: string;
		tuNgay: string;
		denNgay: string;
		trangThai: string;
	};
	type HeSo = {
		rowId: string;
		ma: string;
		ten: string;
		heSoKgCo2EKm: string;
		donViDo: string;
		phienBan: string;
		nguon: string;
		laFixture: boolean;
	};
	type HoatDong = {
		rowId: string;
		chienDichId: string;
		nguoiGuiTen: string;
		ngayThucHien: string;
		phuongTienThucTe: string;
		phuongTienThayThe: string | null;
		quangDuongKm: string;
		nguonDuLieu: string;
		phienBanPhuongPhap: string;
		avoidedKg: string | null;
		trangThai: 'cho_duyet' | 'da_duyet' | 'tu_choi';
		lyDoTuChoi: string | null;
		flowRunId: string | null;
		workflowTrangThai: string;
		taoLuc: string;
		laCuaToi: boolean;
	};
	type TongHop = {
		ma_don_vi?: string;
		ten_don_vi?: string;
		so_hoat_dong_duyet: number;
		so_cho_duyet: number;
		so_tu_choi: number;
		so_co_uoc_tinh: number;
		so_thieu_baseline: number;
		tong_avoided_kg: number;
		tong_diem_xanh: number;
	};

	const NHOM_TAI_KHOAN = [
		{
			maDonVi: 'CAMPUS-CNTT',
			tenDonVi: 'Đơn vị A · Khoa Công nghệ Thông tin',
			moTa: 'Tenant A — Dùng để gửi hành trình, duyệt chéo và kiểm chứng cách ly dữ liệu.',
			taiKhoan: [
				{ ten: 'xavien-mau-1', nhan: 'Sinh viên Mẫu Một', vai: 'Thành viên', laDuyet: false, viec: 'Gửi hành động xanh, xem hộ chiếu xanh và xuất CSV' },
				{ ten: 'canbo-htx-mau', nhan: 'Cán bộ duyệt Mẫu A', vai: 'Người duyệt', laDuyet: true, viec: 'Phê duyệt / từ chối hoạt động của Đơn vị A (chặn tự duyệt)' }
			]
		},
		{
			maDonVi: 'CAMPUS-MT',
			tenDonVi: 'Đơn vị B · Khoa Môi trường & Sinh học',
			moTa: 'Tenant B — Đối chứng RLS: không thấy và không ghi chéo được vào Đơn vị A.',
			taiKhoan: [
				{ ten: 'xavien-mau-2', nhan: 'Sinh viên Mẫu Hai', vai: 'Thành viên', laDuyet: false, viec: 'Đối chứng positive/negative control của Tenant B' },
				{ ten: 'canbo-htx-mau-2', nhan: 'Cán bộ duyệt Mẫu B', vai: 'Người duyệt', laDuyet: true, viec: 'Phê duyệt độc lập trong phạm vi Đơn vị B' }
			]
		}
	] as const;

	const QUY_TRINH = [
		{ buoc: '01', ten: 'Ghi nhận hành trình', moTa: 'Chọn phương tiện thực tế, baseline & quãng đường; tính avoided_kg phía máy chủ.' },
		{ buoc: '02', ten: 'Prefect điều phối', moTa: 'Luồng campus-hoat-dong tạo flow_run_id thật và log bền vững, không giữ worker.' },
		{ buoc: '03', ten: 'Duyệt chéo 2 người', moTa: 'Người duyệt cùng đơn vị khác người gửi chốt quyết định; chặn tự duyệt & race.' },
		{ buoc: '04', ten: 'Hộ chiếu & +10 điểm', moTa: 'Cộng điểm xanh độc lập với kgCO₂e; chỉ tính hồ sơ đã duyệt, tách biệt Farm.' }
	] as const;

	const TRUY_VAN_CAMPUS = `{
		campusVaiTroCuaToi
		campusTongHopDonVi
		campusHoChieuCuaToi
		allCampusChienDiches { nodes { rowId ma ten moTa tuNgay denNgay trangThai } }
		allCampusHeSoPhatThais { nodes { rowId ma ten heSoKgCo2EKm donViDo phienBan nguon laFixture } }
		allCampusHoatDongs {
			nodes {
				rowId chienDichId nguoiGuiTen ngayThucHien phuongTienThucTe phuongTienThayThe
				quangDuongKm nguonDuLieu phienBanPhuongPhap avoidedKg trangThai lyDoTuChoi
				flowRunId workflowTrangThai taoLuc laCuaToi
			}
		}
	}`;

	const GUI_HOAT_DONG = `mutation(
		$cd: UUID, $ngay: Date, $thucTe: String, $thayThe: String, $km: BigFloat, $khoa: String
	) {
		campusGuiHoatDong(input: {
			chienDichId: $cd
			ngayThucHien: $ngay
			phuongTienThucTe: $thucTe
			phuongTienThayThe: $thayThe
			quangDuongKm: $km
			khoaTrung: $khoa
		}) { result }
	}`;

	const DUYET_HOAT_DONG = `mutation($id: UUID, $chapNhan: Boolean, $lyDo: String, $khoa: String) {
		campusDuyetHoatDongFn(input: {
			hoatDongId: $id
			chapNhan: $chapNhan
			lyDo: $lyDo
			khoaTrung: $khoa
		}) { result }
	}`;

	const token = tokenHienTai();
	const nd = token ? nguoiDung(token) : null;
	const homNay = new Date().toISOString().slice(0, 10);

	let dangTai = $state(false);
	let loiTai = $state('');
	let tab = $state<'gui' | 'ho-chieu' | 'duyet'>('gui');
	let locTrangThai = $state<'tat_ca' | 'da_duyet' | 'cho_duyet' | 'tu_choi'>('tat_ca');

	let vaiTro = $state<VaiTro | null>(null);
	let tongHop = $state<TongHop | null>(null);
	let hoChieu = $state<TongHop | null>(null);
	let chienDich = $state<ChienDich[]>([]);
	let heSo = $state<HeSo[]>([]);
	let hoatDong = $state<HoatDong[]>([]);

	let form = $state({
		chienDichId: '',
		ngayThucHien: homNay,
		phuongTienThucTe: 'xe_dap',
		phuongTienThayThe: 'xe_may',
		quangDuongKm: '5'
	});
	let khoaGui = $state(taoKhoa());
	let dangGui = $state(false);
	let loiGui = $state('');
	let thanhCongGui = $state('');

	let lyDoMap = $state<Record<string, string>>({});
	let dangDuyetId = $state<string | null>(null);
	let loiDuyet = $state('');
	let thanhCongDuyet = $state('');
	let toast = $state<{ loai: 'ok' | 'loi'; noiDung: string } | null>(null);
	let henToast: ReturnType<typeof setTimeout> | undefined;

	function hienToast(noiDung: string, loai: 'ok' | 'loi' = 'ok') {
		clearTimeout(henToast);
		toast = { loai, noiDung };
		henToast = setTimeout(() => {
			toast = null;
		}, 4000);
	}

	function taoKhoa() {
		return typeof crypto !== 'undefined' && 'randomUUID' in crypto
			? crypto.randomUUID()
			: `k-${Date.now()}-${Math.random().toString(16).slice(2)}`;
	}

	const hsMap = $derived(Object.fromEntries(heSo.map((h) => [h.ma, h])));
	const cdMap = $derived(Object.fromEntries(chienDich.map((c) => [c.rowId, c])));
	const uocTinh = $derived.by(() => {
		const km = Number(form.quangDuongKm);
		const thuc = hsMap[form.phuongTienThucTe];
		if (!thuc || !Number.isFinite(km) || km <= 0) {
			return { hopLe: false, kieu: 'loi' as const, giaTri: null as number | null, lyDo: 'Nhập quãng đường hợp lệ (> 0 km).' };
		}
		if (!form.phuongTienThayThe) {
			return {
				hopLe: true,
				kieu: 'thieu' as const,
				giaTri: null as number | null,
				lyDo: 'Chưa đủ điều kiện ước tính (thiếu phương tiện thay thế / baseline) — hệ thống giữ trống, không gán 0.'
			};
		}
		const tt = hsMap[form.phuongTienThayThe];
		if (!tt) return { hopLe: false, kieu: 'loi' as const, giaTri: null as number | null, lyDo: 'Chọn phương tiện thay thế hợp lệ.' };
		const val = Math.round(km * (Number(tt.heSoKgCo2EKm) - Number(thuc.heSoKgCo2EKm)) * 10000) / 10000;
		return { hopLe: true, kieu: val < 0 ? ('am' as const) : ('duong' as const), giaTri: val, lyDo: '' };
	});

	const dsChoDuyet = $derived(hoatDong.filter((h) => h.trangThai === 'cho_duyet'));
	const dsSapXep = $derived([...hoatDong].sort((a, b) => b.taoLuc.localeCompare(a.taoLuc)));
	const dsLoc = $derived(locTrangThai === 'tat_ca' ? dsSapXep : dsSapXep.filter((h) => h.trangThai === locTrangThai));
	const dsCuaToi = $derived(dsSapXep.filter((h) => h.laCuaToi));

	const tyLeBieuDo = $derived.by(() => {
		const d = tongHop?.so_hoat_dong_duyet ?? 0;
		const c = tongHop?.so_cho_duyet ?? 0;
		const t = tongHop?.so_tu_choi ?? 0;
		const tong = d + c + t;
		if (!tong) return { tong: 0, duyet: 0, cho: 0, tuChoi: 0 };
		return {
			tong,
			duyet: Math.round((d / tong) * 100),
			cho: Math.round((c / tong) * 100),
			tuChoi: Math.max(0, 100 - Math.round((d / tong) * 100) - Math.round((c / tong) * 100))
		};
	});

	function dinhDangSo(v: number | string | null | undefined, n = 2) {
		if (v === null || v === undefined || v === '') return '–';
		const num = Number(v);
		if (!Number.isFinite(num)) return '–';
		const dau = num > 0 ? '+' : '';
		return `${dau}${num.toLocaleString('vi-VN', { minimumFractionDigits: n, maximumFractionDigits: n })}`;
	}

	function dinhDangKm(v: number | string | null | undefined) {
		const num = Number(v);
		return Number.isFinite(num) ? num.toLocaleString('vi-VN', { minimumFractionDigits: 1, maximumFractionDigits: 2 }) : '–';
	}

	function nhanTrangThai(t: HoatDong['trangThai']) {
		if (t === 'da_duyet') return 'Đã duyệt';
		if (t === 'tu_choi') return 'Từ chối';
		return 'Chờ duyệt';
	}

	function bieuTuongPhuongTien(ma: string): string {
		if (ma === 'di_bo') return 'M10 3a1.5 1.5 0 1 0 0 3 1.5 1.5 0 0 0 0-3Zm-2 5 2-1 2 2 2 1M9 12l-2 5m4-5 2 5';
		if (ma === 'xe_dap') return 'M5 14a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm10 0a3 3 0 1 0 0-6 3 3 0 0 0 0 6ZM5 11l4-5h4l2 5M9 6l2 5';
		if (ma === 'xe_buyt') return 'M4 5.5A2.5 2.5 0 0 1 6.5 3h7A2.5 2.5 0 0 1 16 5.5V14a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V5.5ZM4 9.5h12M6.5 15v2m7-2v2';
		if (ma === 'xe_may') return 'M4.5 14a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Zm11 0a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5ZM7 11.5h5l2-4h-3';
		return 'M3.5 11.5 5 7h10l1.5 4.5V15h-13v-3.5ZM5.5 15v1.5m9-1.5v1.5M5 11.5h10';
	}

	function xuatCsvHoChieu() {
		const tieuDe = ['ngay_thuc_hien', 'chien_dich', 'phuong_tien_thuc_te', 'phuong_tien_thay_the', 'quang_duong_km', 'avoided_kg', 'trang_thai', 'flow_run_id'];
		const dong = dsCuaToi.map((h) => [
			h.ngayThucHien,
			cdMap[h.chienDichId]?.ma ?? '',
			h.phuongTienThucTe,
			h.phuongTienThayThe ?? '',
			Number(h.quangDuongKm).toFixed(2),
			h.avoidedKg === null ? '' : Number(h.avoidedKg).toFixed(4),
			h.trangThai,
			h.flowRunId ?? ''
		]);
		const csv = [tieuDe, ...dong].map((r) => r.map((c) => `"${String(c).replace(/"/g, '""')}"`).join(',')).join('\n');
		const blob = new Blob([`\uFEFF${csv}`], { type: 'text/csv;charset=utf-8;' });
		const url = URL.createObjectURL(blob);
		const a = document.createElement('a');
		a.href = url;
		a.download = `ho-chieu-xanh-${vaiTro?.ma_don_vi?.toLowerCase() ?? 'campus'}-${homNay}.csv`;
		a.click();
		URL.revokeObjectURL(url);
		hienToast(`Đã xuất CSV hộ chiếu (${dsCuaToi.length} bản ghi).`);
	}

	async function taiDuLieu() {
		if (!token) return;
		dangTai = true;
		loiTai = '';
		try {
			const d = await goiGraphql<{
				campusVaiTroCuaToi: VaiTro | null;
				campusTongHopDonVi: TongHop | null;
				campusHoChieuCuaToi: TongHop | null;
				allCampusChienDiches: { nodes: ChienDich[] };
				allCampusHeSoPhatThais: { nodes: HeSo[] };
				allCampusHoatDongs: { nodes: HoatDong[] };
			}>(token, TRUY_VAN_CAMPUS);
			vaiTro = d.campusVaiTroCuaToi;
			tongHop = d.campusTongHopDonVi;
			hoChieu = d.campusHoChieuCuaToi;
			chienDich = d.allCampusChienDiches?.nodes ?? [];
			heSo = d.allCampusHeSoPhatThais?.nodes ?? [];
			hoatDong = d.allCampusHoatDongs?.nodes ?? [];
			if (!form.chienDichId) {
				const mo = chienDich.find((c) => c.trangThai === 'dang_mo');
				if (mo) form.chienDichId = mo.rowId;
			}
		} catch (e) {
			loiTai = e instanceof Error ? e.message : 'Không tải được dữ liệu Green Campus.';
		} finally {
			dangTai = false;
		}
	}

	async function guiHoatDong(e: SubmitEvent) {
		e.preventDefault();
		if (!token) return;
		loiGui = '';
		thanhCongGui = '';
		const km = Number(form.quangDuongKm);
		if (!form.chienDichId) {
			loiGui = 'Vui lòng chọn chiến dịch.';
			return;
		}
		if (!Number.isFinite(km) || km <= 0 || km > 500) {
			loiGui = 'Quãng đường phải lớn hơn 0 và không vượt 500 km.';
			return;
		}
		dangGui = true;
		try {
			const res = await goiGraphql<{ campusGuiHoatDong: { result: string } }>(token, GUI_HOAT_DONG, {
				cd: form.chienDichId,
				ngay: form.ngayThucHien,
				thucTe: form.phuongTienThucTe,
				thayThe: form.phuongTienThayThe || null,
				km,
				khoa: khoaGui
			});
			thanhCongGui = `Đã gửi hoạt động (${res.campusGuiHoatDong.result.slice(0, 8)}…) ở trạng thái Chờ duyệt.`;
			hienToast(thanhCongGui);
			khoaGui = taoKhoa();
			await taiDuLieu();
		} catch (err) {
			loiGui = err instanceof LoiNghiepVu ? `${err.message} (${err.ma})` : err instanceof Error ? err.message : 'Gửi thất bại.';
		} finally {
			dangGui = false;
		}
	}

	async function xuLyDuyet(id: string, chapNhan: boolean) {
		if (!token) return;
		loiDuyet = '';
		thanhCongDuyet = '';
		const lyDo = (lyDoMap[id] ?? '').trim();
		if (!chapNhan && !lyDo) {
			loiDuyet = 'Vui lòng nhập lý do trước khi từ chối.';
			return;
		}
		dangDuyetId = id;
		try {
			await goiGraphql(token, DUYET_HOAT_DONG, {
				id,
				chapNhan,
				lyDo: lyDo || null,
				khoa: taoKhoa()
			});
			thanhCongDuyet = chapNhan ? 'Đã duyệt hoạt động và cộng +10 điểm xanh.' : 'Đã từ chối hoạt động kèm lý do.';
			hienToast(thanhCongDuyet);
			await taiDuLieu();
		} catch (err) {
			loiDuyet = err instanceof LoiNghiepVu ? `${err.message} (${err.ma})` : err instanceof Error ? err.message : 'Không xử lý được.';
		} finally {
			dangDuyetId = null;
		}
	}

	onMount(() => {
		if (token) void taiDuLieu();
	});
</script>

<svelte:head>
	<title>Green Campus · CarbonFarm OS</title>
</svelte:head>

<div class="trang">
	<ThanhDieuHuong
		trang="campus"
		nguoiDungTen={nd?.ten ?? null}
		vaiNhan={vaiTro ? `${vaiTro.ma_don_vi} · ${vaiTro.vai_tro === 'nguoi_duyet' ? 'Người duyệt' : 'Thành viên'}` : ''}
	/>

	<main class="noi-dung">
		<section class="hero-campus">
			<div class="hero-trai">
				<div class="huy-hieu-chinh">
					<span class="cham-xanh"></span>
					<span>Một lõi mở · Nhiều cộng đồng xanh</span>
				</div>
				<h1>Green Campus —<br /><span class="nhan-xanh">Hộ chiếu hành động xanh</span></h1>
				<p class="mo-ta">
					Ghi nhận việc giảm phát thải đi lại hàng ngày của sinh viên và cán bộ, tích lũy điểm xanh đổi quyền lợi học đường.
					Dữ liệu độc lập trong schema <code>campus</code>, <strong>tách biệt hoàn toàn với tín chỉ thương mại Farm MRV</strong>.
				</p>
				<details class="chi-tiet-ha-tang">
					<summary>Kiến trúc kỹ thuật nền tảng (Audit & Open-Core)</summary>
					<div class="dai-pill">
						<span>Keycloak SSO (OIDC PKCE)</span>
						<span>PostGraphile v5 GraphQL</span>
						<span>PostgreSQL FORCE RLS</span>
						<span>Prefect 3 Workflow</span>
					</div>
				</details>
			</div>

			<aside class="the-ho-chieu" aria-label="Thẻ Hộ chiếu Xanh">
				<div class="hc-dau">
					<div>
						<span class="hc-eyebrow">{vaiTro ? `HỘ CHIẾU XANH · ${vaiTro.ho_ten.toLocaleUpperCase('vi')}` : 'GREEN CAMPUS PASSPORT'}</span>
						<strong>{vaiTro ? vaiTro.ten_don_vi : 'Mô hình Hộ chiếu Xanh · ĐH Duy Tân'}</strong>
					</div>
					<div class="hc-huy-hieu-hang">
						<span class="hang-sao">★</span>
						<span>{vaiTro && (hoChieu?.tong_diem_xanh ?? 0) >= 50 ? 'Hạng Vàng' : vaiTro && (hoChieu?.tong_diem_xanh ?? 0) >= 20 ? 'Hạng Bạc' : 'Hạng Đồng'}</span>
					</div>
				</div>

				<div class="hc-so">
					<div class="so-diem-noi-bat">
						<span>Điểm xanh tích lũy</span>
						<strong>{vaiTro ? (hoChieu?.tong_diem_xanh ?? 0) : '+10'} <small>điểm</small></strong>
					</div>
					<div>
						<span>CO₂ tránh phát thải</span>
						<strong>{vaiTro ? dinhDangSo(tongHop?.tong_avoided_kg, 2) : '+0,50'} <small>kgCO₂e</small></strong>
					</div>
				</div>

				<div class="hc-cong-thuc">
					<code>avoided_kg = km × (baseline − actual)</code>
					<span>Tự động tính theo quãng đường thực tế · +10 điểm cho mỗi hành động được duyệt</span>
				</div>
			</aside>
		</section>

		{#if !token}
			<section class="dai-buoc" aria-label="Quy trình hoạt động Green Campus">
				{#each QUY_TRINH as q}
					<div class="the-buoc">
						<span class="so-buoc">{q.buoc}</span>
						<strong>{q.ten}</strong>
						<p>{q.moTa}</p>
					</div>
				{/each}
			</section>

			<section class="khoi-dang-nhap">
				<div class="dau-khoi">
					<div>
						<h2>Trải nghiệm với tài khoản mẫu (dữ liệu giả · quyền thấp)</h2>
						<p>Chọn tài khoản ở Đơn vị A hoặc Đơn vị B để kiểm chứng trực tiếp phân tách RLS, chống tự duyệt và luồng Prefect.</p>
					</div>
					<span class="nhan-an-toan">Không cần quyền quản trị · OIDC PKCE</span>
				</div>

				<div class="luoi-don-vi">
					{#each NHOM_TAI_KHOAN as nhom}
						<div class="hop-don-vi">
							<div class="dv-dau">
								<span class="ma-dv">{nhom.maDonVi}</span>
								<h3>{nhom.tenDonVi}</h3>
								<p>{nhom.moTa}</p>
							</div>
							<div class="ds-tk-dv">
								{#each nhom.taiKhoan as tk}
									<div class="the-tk">
										<div class="tk-dau">
											<strong>{tk.nhan}</strong>
											<span class="tag-vai" class:duyet={tk.laDuyet}>{tk.vai}</span>
										</div>
										<code class="tk-user">{tk.ten}</code>
										<p>{tk.viec}</p>
										<button type="button" class="nut nho rong" onclick={() => batDauDangNhap(tk.ten)}>
											Đăng nhập →
										</button>
									</div>
								{/each}
							</div>
						</div>
					{/each}
				</div>
			</section>
		{:else if dangTai && !vaiTro}
			<div class="khung-cho" role="status" aria-label="Đang tải dữ liệu Green Campus">
				<div class="xuong-dong dai"></div>
				<div class="luoi-xuong">
					<div class="the-xuong"></div>
					<div class="the-xuong"></div>
					<div class="the-xuong"></div>
				</div>
			</div>
		{:else if loiTai}
			<div class="canh-bao-loi" role="alert">
				<strong>Không tải được dữ liệu:</strong> {loiTai}
				<button type="button" class="nut nhat nho" onclick={taiDuLieu}>Thử lại</button>
			</div>
		{:else if !vaiTro}
			<div class="canh-bao-loi" role="alert">
				Tài khoản hiện tại chưa được gắn vào đơn vị Green Campus nào (kiểm tra membership trong <code>campus.thanh_vien</code>).
			</div>
		{:else}
			<div class="thanh-tab" role="tablist" aria-label="Chức năng Green Campus">
				<button type="button" role="tab" aria-selected={tab === 'gui'} class:chon={tab === 'gui'} onclick={() => (tab = 'gui')}>
					Ghi nhận hành động
				</button>
				<button type="button" role="tab" aria-selected={tab === 'ho-chieu'} class:chon={tab === 'ho-chieu'} onclick={() => (tab = 'ho-chieu')}>
					Hộ chiếu & Tổng hợp đơn vị
				</button>
				{#if vaiTro.vai_tro === 'nguoi_duyet'}
					<button type="button" role="tab" aria-selected={tab === 'duyet'} class:chon={tab === 'duyet'} onclick={() => (tab = 'duyet')}>
						Phê duyệt <span class="dem-tab">{dsChoDuyet.length}</span>
					</button>
				{/if}
				<button type="button" class="nut-lam-moi" onclick={taiDuLieu} disabled={dangTai}>
					{dangTai ? 'Đang đồng bộ…' : 'Làm mới dữ liệu'}
				</button>
			</div>

			{#if tab === 'gui'}
				<section class="khoi-hai-cot">
					<form class="the-form" onsubmit={guiHoatDong}>
						<div class="dau-form">
							<h2>Ghi nhận hành trình xanh</h2>
							<span class="ghi-chu-nho">Khóa chống trùng: <code>{khoaGui.slice(0, 8)}…</code></span>
						</div>

						<div class="hang-2">
							<label>
								<span>Chiến dịch đơn vị</span>
								<select bind:value={form.chienDichId} required>
									{#each chienDich.filter((c) => c.trangThai === 'dang_mo') as c}
										<option value={c.rowId}>{c.ten} ({c.ma})</option>
									{/each}
								</select>
							</label>
							<label>
								<span>Ngày thực hiện</span>
								<input type="date" bind:value={form.ngayThucHien} max={homNay} required />
							</label>
						</div>

						<div class="nhom-chon">
							<span class="nhan-nhom">Phương tiện thực tế đã sử dụng</span>
							<div class="luoi-phuong-tien">
								{#each heSo as h}
									<button
										type="button"
										class="the-pt"
										class:chon={form.phuongTienThucTe === h.ma}
										onclick={() => (form.phuongTienThucTe = h.ma)}
									>
										<svg viewBox="0 0 20 20" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true">
											<path d={bieuTuongPhuongTien(h.ma)} stroke-linecap="round" stroke-linejoin="round" />
										</svg>
										<strong>{h.ten}</strong>
										<small>{Number(h.heSoKgCo2EKm).toLocaleString('vi-VN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })} kg/km</small>
									</button>
								{/each}
							</div>
						</div>

						<div class="nhom-chon">
							<span class="nhan-nhom">Phương tiện thay thế (baseline so sánh)</span>
							<div class="luoi-phuong-tien sau-muc">
								<button
									type="button"
									class="the-pt"
									class:chon={form.phuongTienThayThe === ''}
									onclick={() => (form.phuongTienThayThe = '')}
								>
									<svg viewBox="0 0 20 20" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true">
										<circle cx="10" cy="10" r="7" />
										<path d="M7 10h6" stroke-linecap="round" />
									</svg>
									<strong>Không baseline</strong>
									<small>Để trống (NULL)</small>
								</button>
								{#each heSo as h}
									<button
										type="button"
										class="the-pt"
										class:chon={form.phuongTienThayThe === h.ma}
										onclick={() => (form.phuongTienThayThe = h.ma)}
									>
										<svg viewBox="0 0 20 20" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.6" aria-hidden="true">
											<path d={bieuTuongPhuongTien(h.ma)} stroke-linecap="round" stroke-linejoin="round" />
										</svg>
										<strong>{h.ten}</strong>
										<small>{Number(h.heSoKgCo2EKm).toLocaleString('vi-VN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })} kg/km</small>
									</button>
								{/each}
							</div>
						</div>

						<div class="hang-km">
							<label>
								<span>Quãng đường (km)</span>
								<input type="number" step="0.1" min="0.1" max="500" bind:value={form.quangDuongKm} required />
							</label>
							<div class="hop-uoc-tinh" class:am={uocTinh.kieu === 'am'} class:thieu={uocTinh.kieu === 'thieu'}>
								<span class="nhan-nho">Ước tính trước khi gửi (hệ số fixture)</span>
								{#if uocTinh.giaTri !== null}
									<strong>{dinhDangSo(uocTinh.giaTri, 2)} kgCO₂e</strong>
									{#if uocTinh.giaTri < 0}
										<small>Giữ nguyên giá trị âm (không cắt về 0).</small>
									{/if}
								{:else}
									<p>{uocTinh.lyDo}</p>
								{/if}
							</div>
						</div>

						{#if loiGui}<p class="loi-form" role="alert">{loiGui}</p>{/if}
						{#if thanhCongGui}<p class="ok-form" role="status">{thanhCongGui}</p>{/if}

						<button class="nut" type="submit" disabled={dangGui}>
							{dangGui ? 'Đang gửi lên GraphQL…' : 'Gửi hoạt động chờ duyệt'}
						</button>
					</form>

					<aside class="the-huong-dan">
						<h3>Quy tắc tính & kiểm soát server-side</h3>
						<ul>
							<li>Công thức: <code>avoided_kg = km × (baseline − actual)</code> tính bằng <code>numeric</code> trên PostgreSQL.</li>
							<li>Hồ sơ <b>Chờ duyệt</b> hoặc <b>Từ chối</b> chưa đóng góp tổng đơn vị và chưa cộng điểm xanh.</li>
							<li>Chống tự duyệt (<code>UCP04</code>), bắt buộc lý do từ chối (<code>UCP05</code>), khóa sửa sau duyệt (<code>UCP06</code>), chống trùng khóa khác dữ liệu (<code>UCP08</code>).</li>
							<li><b>Điểm xanh:</b> +10 điểm cho mỗi hoạt động đã duyệt — độc lập hoàn toàn với <code>kgCO₂e</code>.</li>
							<li>Không thu GPS thô, ảnh hay PII không cần thiết.</li>
						</ul>
					</aside>
				</section>
			{/if}

			{#if tab === 'ho-chieu'}
				<section class="luoi-chi-so">
					<div class="the-so">
						<span>Hộ chiếu của tôi · Đã duyệt</span>
						<strong>{hoChieu?.so_hoat_dong_duyet ?? 0} hoạt động</strong>
						<small>Chờ duyệt: {hoChieu?.so_cho_duyet ?? 0} · Từ chối: {hoChieu?.so_tu_choi ?? 0}</small>
					</div>
					<div class="the-so nhan-manh">
						<span>Hộ chiếu của tôi · Điểm xanh</span>
						<strong>{hoChieu?.tong_diem_xanh ?? 0} điểm</strong>
						<small>Độc lập với kgCO₂e (10đ/hoạt động duyệt)</small>
					</div>
					<div class="the-so">
						<span>Tổng đơn vị ({tongHop?.ma_don_vi ?? ''}) · Đã duyệt</span>
						<strong>{dinhDangSo(tongHop?.tong_avoided_kg, 2)} kgCO₂e</strong>
						<small>{tongHop?.so_hoat_dong_duyet ?? 0} duyệt · Thiếu baseline: {tongHop?.so_thieu_baseline ?? 0}</small>
					</div>
					<div class="the-so">
						<span>Tổng đơn vị · Điểm xanh</span>
						<strong>{tongHop?.tong_diem_xanh ?? 0} điểm</strong>
						<small>Tách biệt hoàn toàn với Farm MRV & Scope 1/2</small>
					</div>
				</section>

				<section class="the-bieu-do" aria-label="Tỷ lệ trạng thái hoạt động đơn vị">
					<div class="bd-dau">
						<strong>Phân bổ trạng thái hoạt động đơn vị ({tyLeBieuDo.tong} bản ghi)</strong>
						<div class="chu-thich-bd">
							<span><i class="dot tot"></i> Đã duyệt ({tongHop?.so_hoat_dong_duyet ?? 0})</span>
							<span><i class="dot cho"></i> Chờ duyệt ({tongHop?.so_cho_duyet ?? 0})</span>
							<span><i class="dot xau"></i> Từ chối ({tongHop?.so_tu_choi ?? 0})</span>
						</div>
					</div>
					<svg class="thanh-ty-le" viewBox="0 0 100 6" preserveAspectRatio="none" aria-hidden="true">
						<rect x="0" y="0" width="100" height="6" rx="3" fill="#e7f0eb" />
						{#if tyLeBieuDo.tong > 0}
							<rect x="0" y="0" width={tyLeBieuDo.duyet} height="6" rx="3" fill="#0b6351" />
							<rect x={tyLeBieuDo.duyet} y="0" width={tyLeBieuDo.cho} height="6" fill="#d97706" />
							<rect x={tyLeBieuDo.duyet + tyLeBieuDo.cho} y="0" width={tyLeBieuDo.tuChoi} height="6" fill="#dc2626" />
						{/if}
					</svg>
				</section>

				<section class="the-bang">
					<div class="dau-bang">
						<div>
							<h2>Nhật ký hoạt động của đơn vị ({dsLoc.length})</h2>
							<div class="bo-loc" role="group" aria-label="Lọc theo trạng thái">
								{#each [
									{ ma: 'tat_ca', nhan: 'Tất cả' },
									{ ma: 'da_duyet', nhan: 'Đã duyệt' },
									{ ma: 'cho_duyet', nhan: 'Chờ duyệt' },
									{ ma: 'tu_choi', nhan: 'Từ chối' }
								] as m}
									<button
										type="button"
										class="chip-loc"
										class:chon={locTrangThai === m.ma}
										onclick={() => (locTrangThai = m.ma as typeof locTrangThai)}
									>
										{m.nhan}
									</button>
								{/each}
							</div>
						</div>
						<button type="button" class="nut nhat nho" disabled={dsCuaToi.length === 0} onclick={xuatCsvHoChieu}>
							Xuất CSV hộ chiếu của tôi ({dsCuaToi.length})
						</button>
					</div>

					{#if dsLoc.length === 0}
						<p class="trong">Không có hoạt động nào khớp bộ lọc hiện tại.</p>
					{:else}
						<div class="cuon-bang">
							<table>
								<thead>
									<tr>
										<th>Ngày</th>
										<th>Người gửi</th>
										<th>Chiến dịch</th>
										<th>Hành trình</th>
										<th>Ước tính CO₂e</th>
										<th>Trạng thái</th>
										<th>Prefect run</th>
									</tr>
								</thead>
								<tbody>
									{#each dsLoc as h}
										<tr>
											<td>{h.ngayThucHien}</td>
											<td>{h.nguoiGuiTen} {#if h.laCuaToi}<span class="tag-nho">Bạn</span>{/if}</td>
											<td><code>{cdMap[h.chienDichId]?.ma ?? '–'}</code></td>
											<td>
												{hsMap[h.phuongTienThucTe]?.ten ?? h.phuongTienThucTe}
												{#if h.phuongTienThayThe}
													<small>thay {hsMap[h.phuongTienThayThe]?.ten ?? h.phuongTienThayThe}</small>
												{:else}
													<small>không có baseline</small>
												{/if}
												· <b>{dinhDangKm(h.quangDuongKm)}&nbsp;km</b>
											</td>
											<td>
												{#if h.avoidedKg === null}
													<span class="thieu-base">Chưa đủ ĐK ước tính</span>
												{:else}
													<strong class:so-am={Number(h.avoidedKg) < 0}>{dinhDangSo(h.avoidedKg, 2)} kg</strong>
												{/if}
											</td>
											<td>
												<span class="tt tt-{h.trangThai}">{nhanTrangThai(h.trangThai)}</span>
												{#if h.lyDoTuChoi}<small class="ly-do">{h.lyDoTuChoi}</small>{/if}
											</td>
											<td>
												{#if h.flowRunId}
													<code>{h.flowRunId.slice(0, 8)}</code>
													<small>{h.workflowTrangThai}</small>
												{:else}
													<small>{h.workflowTrangThai}</small>
												{/if}
											</td>
										</tr>
									{/each}
								</tbody>
							</table>
						</div>
					{/if}
				</section>
			{/if}

			{#if tab === 'duyet' && vaiTro.vai_tro === 'nguoi_duyet'}
				<section class="the-bang">
					<h2>Hàng chờ phê duyệt ({dsChoDuyet.length})</h2>
					{#if loiDuyet}<p class="loi-form" role="alert">{loiDuyet}</p>{/if}
					{#if thanhCongDuyet}<p class="ok-form" role="status">{thanhCongDuyet}</p>{/if}
					{#if dsChoDuyet.length === 0}
						<p class="trong">Không có hoạt động nào đang chờ duyệt trong đơn vị của bạn.</p>
					{:else}
						<div class="ds-duyet">
							{#each dsChoDuyet as h}
								<article class="muc-duyet">
									<div class="duyet-dau">
										<span class="avt-duyet">{h.nguoiGuiTen.trim().charAt(0).toLocaleUpperCase('vi')}</span>
										<div>
											<strong>{h.nguoiGuiTen}</strong> · <span>{h.ngayThucHien}</span>
											<p>
												{hsMap[h.phuongTienThucTe]?.ten ?? h.phuongTienThucTe}
												({dinhDangKm(h.quangDuongKm)}&nbsp;km)
												{#if h.phuongTienThayThe}
													thay cho {hsMap[h.phuongTienThayThe]?.ten ?? h.phuongTienThayThe}
													→ <b class:so-am={Number(h.avoidedKg) < 0}>{dinhDangSo(h.avoidedKg, 2)} kgCO₂e</b>
												{:else}
													→ <em>Thiếu baseline (chưa đủ điều kiện ước tính)</em>
												{/if}
											</p>
										</div>
									</div>
									{#if h.laCuaToi}
										<p class="tu-duyet">Hoạt động do chính bạn gửi — không thể tự duyệt (chặn cả server-side `UCP04`).</p>
									{:else}
										<div class="hanh-dong-duyet">
											<input
												type="text"
												placeholder="Lý do (bắt buộc nếu từ chối)…"
												value={lyDoMap[h.rowId] ?? ''}
												oninput={(e) => (lyDoMap[h.rowId] = (e.currentTarget as HTMLInputElement).value)}
											/>
											<button type="button" class="nut nho" disabled={dangDuyetId === h.rowId} onclick={() => xuLyDuyet(h.rowId, true)}>
												{dangDuyetId === h.rowId ? 'Đang xử lý…' : 'Duyệt (+10đ)'}
											</button>
											<button type="button" class="nut-do nho" disabled={dangDuyetId === h.rowId} onclick={() => xuLyDuyet(h.rowId, false)}>
												Từ chối
											</button>
										</div>
									{/if}
								</article>
							{/each}
						</div>
					{/if}
				</section>
			{/if}
		{/if}
	</main>

	{#if toast}
		<div class="toast-noi" class:loi={toast.loai === 'loi'} role="status" aria-live="polite">
			<span class="toast-cham" aria-hidden="true"></span>
			<span>{toast.noiDung}</span>
			<button type="button" class="toast-dong" aria-label="Đóng thông báo" onclick={() => (toast = null)}>×</button>
		</div>
	{/if}
</div>

<style>
	.trang { max-width: 1200px; margin: 0 auto; padding: 0 var(--le) 72px; color: var(--than); }
	.hero-campus {
		display: grid;
		grid-template-columns: minmax(0, 1.15fr) minmax(320px, 0.85fr);
		gap: clamp(22px, 3.5vw, 44px);
		align-items: center;
		padding: clamp(24px, 4vw, 42px) 0 28px;
		border-bottom: 1px solid var(--ke);
	}
	@media (max-width: 880px) { .hero-campus { grid-template-columns: 1fr; } }
	.huy-hieu-chinh {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		margin-bottom: 14px;
		padding: 5px 14px;
		border-radius: 999px;
		border: 1px solid var(--teal-vien);
		background: var(--teal-nhat);
		color: var(--teal-dam);
		font-size: 0.8rem;
		font-weight: 600;
	}
	.cham-xanh { width: 8px; height: 8px; border-radius: 50%; background: var(--teal); box-shadow: 0 0 0 3px rgb(11 99 81 / 0.2); }
	h1 { margin: 0 0 12px; font: 700 clamp(1.7rem, 3.2vw, 2.45rem) var(--serif); line-height: 1.12; color: var(--muc); }
	.nhan-xanh { color: var(--teal); }
	.mo-ta { margin: 0 0 16px; color: var(--mo); line-height: 1.6; max-width: 60ch; }
	.chi-tiet-ha-tang {
		margin-top: 8px;
		font-size: 0.82rem;
		color: var(--mo);
	}
	.chi-tiet-ha-tang summary {
		cursor: pointer;
		font-weight: 600;
		color: var(--teal);
		padding: 4px 0;
	}
	.chi-tiet-ha-tang summary:hover { text-decoration: underline; }
	.dai-pill { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 8px; }
	.dai-pill span {
		padding: 4px 11px;
		border-radius: 999px;
		border: 1px solid var(--ke);
		background: var(--tam);
		font-size: 0.78rem;
		font-weight: 600;
		color: var(--than);
	}

	/* Thẻ Hộ chiếu Xanh */
	.the-ho-chieu {
		padding: 22px 24px;
		border-radius: var(--bo-the);
		background: linear-gradient(145deg, #07473a 0%, #0b6351 58%, #0f766e 100%);
		color: #ecfdf5;
		box-shadow: var(--bong-noi);
		display: flex;
		flex-direction: column;
		gap: 18px;
		position: relative;
		overflow: hidden;
	}
	.the-ho-chieu::after {
		content: '';
		position: absolute;
		right: -36px;
		top: -36px;
		width: 150px;
		height: 150px;
		border-radius: 50%;
		background: radial-gradient(circle, rgb(255 255 255 / 0.14), transparent 70%);
		pointer-events: none;
	}
	.hc-dau { display: flex; justify-content: space-between; align-items: flex-start; gap: 12px; }
	.hc-eyebrow { display: block; font-size: 0.7rem; font-weight: 700; letter-spacing: 0.12em; color: #a7f3d0; margin-bottom: 4px; }
	.hc-dau strong { font-size: 1rem; color: #fff; }
	.hc-huy-hieu-hang {
		display: inline-flex;
		align-items: center;
		gap: 4px;
		padding: 4px 10px;
		border-radius: 999px;
		background: linear-gradient(135deg, #f59e0b, #d97706);
		color: #fff;
		font-size: 0.75rem;
		font-weight: 700;
		box-shadow: 0 2px 6px rgb(217 119 6 / 0.4);
		white-space: nowrap;
	}
	.hang-sao { color: #fef3c7; font-size: 0.85rem; }
	.hc-badge {
		padding: 3px 9px;
		border-radius: 999px;
		background: rgb(255 255 255 / 0.14);
		border: 1px solid rgb(255 255 255 / 0.22);
		font-size: 0.72rem;
		font-weight: 700;
		white-space: nowrap;
	}
	.hc-so {
		display: grid;
		grid-template-columns: 1fr 1fr;
		gap: 14px;
		padding: 14px 0;
		border-top: 1px solid rgb(255 255 255 / 0.16);
		border-bottom: 1px solid rgb(255 255 255 / 0.16);
	}
	.hc-so span { display: block; font-size: 0.76rem; color: #bbf7d0; margin-bottom: 4px; }
	.hc-so strong { font-size: 1.55rem; font-variant-numeric: tabular-nums; color: #fff; }
	.so-diem-noi-bat strong { font-size: 1.85rem; color: #fef08a; }
	.hc-so small { font-size: 0.8rem; font-weight: 500; color: #d1fae5; }
	.hc-cong-thuc { display: flex; flex-direction: column; gap: 4px; font-size: 0.78rem; color: #d1fae5; }
	.hc-cong-thuc code { color: #fef3c7; background: rgb(0 0 0 / 0.22); padding: 4px 8px; border-radius: 6px; width: fit-content; }

	/* Dải quy trình 4 bước */
	.dai-buoc {
		display: grid;
		grid-template-columns: repeat(4, minmax(0, 1fr));
		gap: 14px;
		margin-top: 24px;
	}
	@media (max-width: 900px) { .dai-buoc { grid-template-columns: repeat(2, minmax(0, 1fr)); } }
	@media (max-width: 520px) { .dai-buoc { grid-template-columns: 1fr; } }
	.the-buoc {
		padding: 16px;
		border-radius: 14px;
		border: 1px solid var(--ke);
		background: var(--tam);
		box-shadow: var(--bong-the);
		display: flex;
		flex-direction: column;
		gap: 6px;
	}
	.so-buoc { font: 700 0.75rem var(--mono); color: var(--teal); background: var(--teal-nhat); padding: 2px 8px; border-radius: 999px; width: fit-content; }
	.the-buoc strong { font-size: 0.96rem; color: var(--muc); }
	.the-buoc p { margin: 0; font-size: 0.84rem; color: var(--mo); line-height: 1.5; }

	/* Khối đăng nhập theo 2 đơn vị A/B */
	.khoi-dang-nhap { margin-top: 26px; padding: 24px; border: 1px solid var(--ke); border-radius: var(--bo-the); background: var(--tam); box-shadow: var(--bong-the); }
	.dau-khoi { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-start; gap: 12px; margin-bottom: 18px; }
	.dau-khoi h2 { margin: 0 0 4px; font-size: 1.3rem; }
	.dau-khoi p { margin: 0; font-size: 0.9rem; color: var(--mo); }
	.nhan-an-toan { padding: 5px 12px; border-radius: 999px; background: var(--nen-phu); border: 1px solid var(--ke); font-size: 0.78rem; font-weight: 600; color: var(--teal-dam); }
	.luoi-don-vi { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 18px; }
	@media (max-width: 820px) { .luoi-don-vi { grid-template-columns: 1fr; } }
	.hop-don-vi { min-width: 0; padding: 18px; border-radius: 14px; border: 1px solid var(--ke); background: var(--nen-mem); display: flex; flex-direction: column; gap: 14px; }
	.dv-dau h3 { margin: 6px 0 4px; font-size: 1.05rem; }
	.dv-dau p { margin: 0; font-size: 0.84rem; color: var(--mo); }
	.ma-dv { display: inline-block; font: 700 0.72rem var(--mono); padding: 2px 8px; border-radius: 6px; background: var(--tam); border: 1px solid var(--teal-vien); color: var(--teal-dam); }
	.ds-tk-dv { display: grid; grid-template-columns: 1fr; gap: 12px; }
	.the-tk { min-width: 0; padding: 14px 16px; border-radius: 12px; border: 1px solid var(--ke); background: var(--tam); display: flex; flex-direction: column; gap: 7px; }
	.tk-dau { display: flex; justify-content: space-between; align-items: center; gap: 6px; flex-wrap: wrap; }
	.tk-dau strong { font-size: 0.92rem; color: var(--muc); }
	.tag-vai { font-size: 0.7rem; font-weight: 700; padding: 2px 8px; border-radius: 999px; background: var(--teal-nhat); color: var(--teal-dam); }
	.tag-vai.duyet { background: var(--amber-nhat); color: var(--amber-chu); }
	.tk-user { font-size: 0.8rem; color: var(--mo); }
	.the-tk p { margin: 0; font-size: 0.82rem; color: var(--mo); flex: 1; line-height: 1.45; }

	/* Tabs & Form sau đăng nhập */
	.thanh-tab { display: flex; flex-wrap: wrap; gap: 8px; margin: 22px 0 18px; align-items: center; }
	.thanh-tab button[role='tab'] {
		display: inline-flex;
		align-items: center;
		gap: 6px;
		padding: 9px 16px;
		border-radius: 999px;
		border: 1px solid var(--ke);
		background: var(--tam);
		color: var(--than);
		font-weight: 600;
		cursor: pointer;
	}
	.thanh-tab button[role='tab'].chon { background: var(--teal); color: #fff; border-color: var(--teal); }
	.dem-tab { padding: 1px 7px; border-radius: 999px; background: rgb(255 255 255 / 0.22); font-size: 0.78rem; }
	.nut-lam-moi { margin-left: auto; padding: 8px 14px; border-radius: 999px; border: 1px solid var(--ke); background: var(--tam); font-weight: 600; color: var(--mo); cursor: pointer; }
	.khoi-hai-cot { display: grid; grid-template-columns: minmax(0, 1.4fr) minmax(260px, 0.75fr); gap: 20px; align-items: start; }
	@media (max-width: 860px) { .khoi-hai-cot { grid-template-columns: 1fr; } }
	.the-form, .the-huong-dan, .the-bang, .the-bieu-do {
		padding: 22px;
		border: 1px solid var(--ke);
		border-radius: var(--bo-the);
		background: var(--tam);
		box-shadow: var(--bong-the);
	}
	.the-form { display: flex; flex-direction: column; gap: 16px; }
	.dau-form { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 8px; }
	.the-form h2, .the-bang h2 { margin: 0; font-size: 1.2rem; }
	.the-form label { display: flex; flex-direction: column; gap: 5px; font-size: 0.88rem; font-weight: 600; color: var(--than); }
	.the-form input, .the-form select { padding: 10px 12px; border: 1px solid var(--ke); border-radius: 10px; font: inherit; background: var(--tam); }
	.hang-2 { display: grid; grid-template-columns: 1.4fr 0.8fr; gap: 12px; }
	@media (max-width: 560px) { .hang-2 { grid-template-columns: 1fr; } }
	.nhom-chon { display: flex; flex-direction: column; gap: 8px; }
	.nhan-nhom { font-size: 0.88rem; font-weight: 600; color: var(--than); }
	.luoi-phuong-tien { display: grid; grid-template-columns: repeat(auto-fit, minmax(118px, 1fr)); gap: 8px; }
	.luoi-phuong-tien.sau-muc { grid-template-columns: repeat(3, minmax(0, 1fr)); }
	@media (max-width: 560px) { .luoi-phuong-tien.sau-muc { grid-template-columns: repeat(2, minmax(0, 1fr)); } }
	.khung-cho { margin-top: 22px; display: flex; flex-direction: column; gap: 14px; }
	.luoi-xuong { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 14px; }
	@media (max-width: 720px) { .luoi-xuong { grid-template-columns: 1fr; } }
	.xuong-dong, .the-xuong {
		border-radius: 14px;
		background: linear-gradient(90deg, #e8efec 25%, #f3f7f5 50%, #e8efec 75%);
		background-size: 200% 100%;
		animation: lap-lanh 1.4s ease-in-out infinite;
	}
	.xuong-dong.dai { height: 42px; width: 100%; }
	.the-xuong { height: 112px; }
	@keyframes lap-lanh { 0% { background-position: 200% 0; } 100% { background-position: -200% 0; } }
	.toast-noi {
		position: fixed;
		right: 20px;
		bottom: 20px;
		z-index: 60;
		display: inline-flex;
		align-items: center;
		gap: 10px;
		max-width: min(420px, calc(100vw - 32px));
		padding: 12px 16px;
		border-radius: 14px;
		background: #0a3c32;
		color: #ecfdf5;
		font-size: 0.88rem;
		font-weight: 500;
		box-shadow: 0 14px 32px rgb(6 40 34 / 0.28);
	}
	.toast-noi.loi { background: #7f1d1d; color: #fef2f2; }
	.toast-cham { width: 8px; height: 8px; border-radius: 50%; background: #34d399; flex-shrink: 0; }
	.toast-noi.loi .toast-cham { background: #fca5a5; }
	.toast-dong { border: 0; background: transparent; color: inherit; font-size: 1.15rem; line-height: 1; cursor: pointer; opacity: 0.8; padding: 0 2px; }
	.toast-dong:hover { opacity: 1; }
	.the-pt {
		padding: 10px 8px;
		border-radius: 12px;
		border: 1.5px solid var(--ke);
		background: var(--nen-mem);
		color: var(--than);
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 3px;
		cursor: pointer;
		transition: border-color 0.15s var(--de), background 0.15s var(--de);
	}
	.the-pt strong { font-size: 0.84rem; }
	.the-pt small { font-size: 0.72rem; color: var(--mo); font-variant-numeric: tabular-nums; }
	.the-pt.chon { border-color: var(--teal); background: var(--teal-nhat); color: var(--teal-dam); }
	.hang-km { display: grid; grid-template-columns: minmax(140px, 0.45fr) 1fr; gap: 12px; align-items: stretch; }
	@media (max-width: 600px) { .hang-km { grid-template-columns: 1fr; } }
	.hop-uoc-tinh { padding: 12px 14px; border-radius: 12px; background: var(--teal-nhat); border: 1px dashed var(--teal-vien); display: flex; flex-direction: column; justify-content: center; gap: 3px; }
	.hop-uoc-tinh.am { background: #fef2f2; border-color: #fca5a5; }
	.hop-uoc-tinh.thieu { background: var(--amber-nhat); border-color: var(--amber-vien); }
	.hop-uoc-tinh strong { font-size: 1.35rem; color: var(--teal-dam); font-variant-numeric: tabular-nums; }
	.hop-uoc-tinh.am strong { color: var(--xau); }
	.hop-uoc-tinh p, .hop-uoc-tinh small { margin: 0; font-size: 0.82rem; color: var(--than); }
	.nhan-nho { font-size: 0.74rem; color: var(--mo); font-weight: 600; }
	.ghi-chu-nho { font-size: 0.8rem; color: var(--mo); }
	.the-huong-dan h3 { margin: 0 0 10px; font-size: 1rem; }
	.the-huong-dan ul { margin: 0; padding-left: 18px; display: flex; flex-direction: column; gap: 9px; font-size: 0.86rem; color: var(--mo); line-height: 1.5; }

	/* Hộ chiếu, Biểu đồ & Bảng */
	.luoi-chi-so { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 14px; margin-bottom: 16px; }
	.the-so { padding: 18px; border: 1px solid var(--ke); border-radius: 14px; background: var(--tam); box-shadow: var(--bong-the); display: flex; flex-direction: column; gap: 4px; }
	.the-so.nhan-manh { border-color: var(--teal-vien); background: var(--teal-nhat); }
	.the-so span { font-size: 0.8rem; color: var(--mo); font-weight: 600; }
	.the-so strong { font-size: 1.45rem; color: var(--teal-dam); font-variant-numeric: tabular-nums; }
	.the-so small { font-size: 0.78rem; color: var(--mo); }
	.the-bieu-do { margin-bottom: 16px; display: flex; flex-direction: column; gap: 10px; }
	.bd-dau { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 8px; font-size: 0.88rem; }
	.chu-thich-bd { display: flex; flex-wrap: wrap; gap: 14px; font-size: 0.8rem; color: var(--mo); }
	.dot { display: inline-block; width: 9px; height: 9px; border-radius: 50%; margin-right: 4px; }
	.dot.tot { background: #0b6351; }
	.dot.cho { background: #d97706; }
	.dot.xau { background: #dc2626; }
	.thanh-ty-le { width: 100%; height: 10px; border-radius: 999px; overflow: hidden; }
	.dau-bang { display: flex; flex-wrap: wrap; justify-content: space-between; align-items: flex-end; gap: 12px; margin-bottom: 14px; }
	.bo-loc { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 8px; }
	.chip-loc { padding: 5px 12px; border-radius: 999px; border: 1px solid var(--ke); background: var(--nen-mem); font-size: 0.8rem; font-weight: 600; color: var(--mo); cursor: pointer; }
	.chip-loc.chon { background: var(--teal); color: #fff; border-color: var(--teal); }
	.cuon-bang { overflow-x: auto; }
	table { width: 100%; border-collapse: collapse; font-size: 0.87rem; }
	th, td { padding: 11px 8px; border-bottom: 1px solid var(--ke-mem); text-align: left; vertical-align: top; }
	th { font-size: 0.75rem; text-transform: uppercase; letter-spacing: 0.05em; color: var(--mo); }
	td small { display: block; color: var(--mo); font-size: 0.76rem; }
	.tag-nho { font-size: 0.7rem; padding: 1px 6px; border-radius: 999px; background: var(--teal-nhat); color: var(--teal-dam); margin-left: 4px; font-weight: 600; }
	.thieu-base { font-size: 0.78rem; color: var(--amber-chu); background: var(--amber-nhat); padding: 2px 8px; border-radius: 6px; }
	.so-am { color: var(--xau); }
	.tt { display: inline-block; padding: 2px 9px; border-radius: 999px; font-size: 0.76rem; font-weight: 600; }
	.tt-da_duyet { background: var(--tot-nen); color: #166534; }
	.tt-cho_duyet { background: var(--amber-nhat); color: var(--amber-chu); }
	.tt-tu_choi { background: var(--xau-nen); color: var(--xau); }

	/* Duyệt */
	.ds-duyet { display: flex; flex-direction: column; gap: 12px; margin-top: 12px; }
	.muc-duyet { padding: 16px; border: 1px solid var(--ke); border-radius: 14px; background: var(--nen-mem); display: flex; flex-direction: column; gap: 12px; }
	.duyet-dau { display: flex; gap: 12px; align-items: flex-start; }
	.avt-duyet { display: grid; place-items: center; width: 36px; height: 36px; border-radius: 50%; background: var(--teal); color: #fff; font-weight: 700; flex-shrink: 0; }
	.duyet-dau p { margin: 4px 0 0; font-size: 0.88rem; }
	.hanh-dong-duyet { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
	.hanh-dong-duyet input { flex: 1 1 220px; padding: 8px 12px; border: 1px solid var(--ke); border-radius: 10px; font: inherit; background: var(--tam); }
	.tu-duyet { margin: 0; font-size: 0.84rem; color: var(--amber-chu); }
	.nut-do { padding: 9px 14px; border: 1px solid var(--xau); border-radius: 10px; background: var(--tam); color: var(--xau); font-weight: 600; cursor: pointer; }
	.loi-form, .canh-bao-loi { margin: 8px 0; padding: 10px 14px; border-radius: 10px; background: var(--xau-nen); color: var(--xau); border: 1px solid var(--xau-vien); font-size: 0.88rem; }
	.ok-form { margin: 8px 0; padding: 10px 14px; border-radius: 10px; background: var(--tot-nen); color: #065f46; border: 1px solid var(--tot-vien); font-size: 0.88rem; }
	.thong-bao, .trong { color: var(--mo); margin: 16px 0; }
</style>

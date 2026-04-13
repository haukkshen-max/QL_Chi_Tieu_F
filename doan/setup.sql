-- ĐỒ ÁN CƠ SỞ: HỆ THỐNG QUẢN LÝ CHI TIÊU
-- Database: QLChiTieu


-- Tạo database
CREATE DATABASE IF NOT EXISTS QLChiTieu CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE QLChiTieu;

-- 1. BẢNG NGƯỜI DÙNG (GỒM CẢ ADMIN VÀ USER)

CREATE TABLE nguoi_dung (
    ma_nguoi_dung INT AUTO_INCREMENT PRIMARY KEY,
    so_tai_khoan VARCHAR(10) NOT NULL UNIQUE, 
    ten_dang_nhap VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    mat_khau VARCHAR(255) NOT NULL,
    ho_ten VARCHAR(100),
    so_du DECIMAL(15, 2) DEFAULT 0, 
    so_du_tien_mat DECIMAL(15, 2) DEFAULT 0, 
    vai_tro VARCHAR(20) DEFAULT 'nguoi_dung', 
    trang_thai VARCHAR(20) DEFAULT 'hoat_dong', 
    ly_do_khoa VARCHAR(500) DEFAULT NULL,       
    thoi_gian_mo_khoa DATETIME DEFAULT NULL,    
    lan_dang_nhap_cuoi DATETIME NULL,
    ngay_tao DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;


-- 2. BẢNG DANH MỤC (PHÂN LOẠI GIAO DỊCH)

CREATE TABLE danh_muc (
    id INT PRIMARY KEY AUTO_INCREMENT,
    ten_danh_muc VARCHAR(100) NOT NULL,
    mo_ta TEXT,
    loai VARCHAR(10) DEFAULT 'chi',        
    so_tai_khoan VARCHAR(10) DEFAULT NULL,  
    parent_id INT DEFAULT NULL,             
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (parent_id) REFERENCES danh_muc(id) ON DELETE SET NULL,
    FOREIGN KEY (so_tai_khoan) REFERENCES nguoi_dung(so_tai_khoan) ON DELETE CASCADE
) ENGINE=InnoDB;


-- 3. BẢNG GIAO DỊCH (CHUYỂN TIỀN)

CREATE TABLE giao_dich (
    ma_giao_dich INT AUTO_INCREMENT PRIMARY KEY,
    so_tai_khoan_gui VARCHAR(20) NOT NULL, 
    so_tai_khoan_nhan VARCHAR(20) NOT NULL, 
    so_tien DECIMAL(15, 2) NOT NULL,
    noi_dung TEXT,
    danh_muc_chi_id INT DEFAULT NULL,
    danh_muc_thu_id INT DEFAULT NULL, 
    ngay_giao_dich DATETIME DEFAULT CURRENT_TIMESTAMP,
    trang_thai VARCHAR(20) DEFAULT 'thanh_cong', 
    FOREIGN KEY (so_tai_khoan_gui) REFERENCES nguoi_dung(so_tai_khoan),
    FOREIGN KEY (so_tai_khoan_nhan) REFERENCES nguoi_dung(so_tai_khoan),
    FOREIGN KEY (danh_muc_chi_id) REFERENCES danh_muc(id) ON DELETE SET NULL,
    FOREIGN KEY (danh_muc_thu_id) REFERENCES danh_muc(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- 4. BẢNG NGÂN SÁCH (QUẢN LÝ CHI TIÊU)

CREATE TABLE ngan_sach (
    id INT PRIMARY KEY AUTO_INCREMENT,
    danh_muc_id INT NOT NULL,
    so_tai_khoan VARCHAR(20) NOT NULL,
    gioi_han DECIMAL(15,2) NOT NULL,  
    thang INT NOT NULL,                
    nam INT NOT NULL,                  
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (danh_muc_id) REFERENCES danh_muc(id) ON DELETE CASCADE,
    FOREIGN KEY (so_tai_khoan) REFERENCES nguoi_dung(so_tai_khoan) ON DELETE CASCADE,
    UNIQUE KEY unique_budget (danh_muc_id, so_tai_khoan, thang, nam)
) ENGINE=InnoDB;




CREATE INDEX idx_giao_dich_danh_muc_chi ON giao_dich(danh_muc_chi_id);
CREATE INDEX idx_giao_dich_danh_muc_thu ON giao_dich(danh_muc_thu_id);
CREATE INDEX idx_giao_dich_ngay ON giao_dich(ngay_giao_dich);
CREATE INDEX idx_ngan_sach_thang_nam ON ngan_sach(thang, nam);
CREATE INDEX idx_danh_muc_parent ON danh_muc(parent_id);


-- DỮ LIỆU MẶC ĐỊNH

-- 1. Tài khoản 
-- Admin - Username: admin | Password: admin123 (MD5: 0192023a7bbd73250516f069df18b500)
INSERT INTO nguoi_dung (so_tai_khoan, ten_dang_nhap, email, mat_khau, ho_ten, so_du, so_du_tien_mat, vai_tro, trang_thai) 
VALUES ('101', 'admin', 'admin@qlchitieu.com', '0192023a7bbd73250516f069df18b500', 'Quản Trị Viên',  0, 0, 'quan_ly', 'hoat_dong');

-- User mẫu
-- nguyenvana - Password: 123456 (MD5: e10adc3949ba59abbe56e057f20f883e)
-- tranthib - Password: 123456 (MD5: e10adc3949ba59abbe56e057f20f883e)
INSERT INTO nguoi_dung (so_tai_khoan, ten_dang_nhap, email, mat_khau, ho_ten, so_du, so_du_tien_mat, vai_tro, trang_thai) 
VALUES 
('102', 'nguyenvana', 'nguyenvana@email.com', 'e10adc3949ba59abbe56e057f20f883e', 'Nguyễn Văn A', 10000000, 0, 'nguoi_dung', 'hoat_dong'),
('103', 'tranthib', 'tranthib@email.com', 'e10adc3949ba59abbe56e057f20f883e', 'Trần Thị B', 8000000, 0, 'nguoi_dung', 'hoat_dong');

-- 2a. Danh mục chi mặc định theo nhóm (cha/con) - loai='chi'
-- Nhóm cha
INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id) VALUES
('Chi tiêu - sinh hoạt', 'Nhóm chi tiêu sinh hoạt hằng ngày', 'chi', NULL, NULL),
('Chi phí phát sinh',    'Nhóm chi phí phát sinh theo nhu cầu', 'chi', NULL, NULL),
('Chi phí cố định',      'Nhóm chi phí cố định định kỳ', 'chi', NULL, NULL),
('Đầu tư - tiết kiệm',   'Nhóm đầu tư và tiết kiệm', 'chi', NULL, NULL);

-- Danh mục con của "Chi tiêu - sinh hoạt"
INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Chợ, siêu thị', 'Đi chợ, mua thực phẩm, đồ gia dụng', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi tiêu - sinh hoạt' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Ăn uống', 'Ăn uống, nhà hàng, cafe', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi tiêu - sinh hoạt' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Di chuyển', 'Xe bus, taxi, xăng xe', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi tiêu - sinh hoạt' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

-- Danh mục con của "Chi phí phát sinh"
INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Mua sắm', 'Mua sắm hàng hóa, đồ dùng cá nhân', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí phát sinh' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Giải trí', 'Xem phim, du lịch, sở thích', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí phát sinh' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Làm đẹp', 'Mỹ phẩm, làm tóc, chăm sóc cá nhân', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí phát sinh' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Sức khỏe', 'Khám bệnh, thuốc men, chăm sóc sức khỏe', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí phát sinh' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Từ thiện', 'Ủng hộ, quyên góp, hoạt động cộng đồng', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí phát sinh' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

-- Danh mục con của "Chi phí cố định"
INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Hóa đơn', 'Điện, nước, internet, điện thoại', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí cố định' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Nhà cửa', 'Chi phí nhà cửa, sửa chữa, thuê nhà', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí cố định' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Người thân', 'Chu cấp, hỗ trợ người thân', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Chi phí cố định' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Đầu tư', 'Chi phí góp vốn, tích lũy đầu tư', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Đầu tư - tiết kiệm' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT 'Học tập', 'Chi phí học tập, khóa học, kỹ năng', 'chi', NULL, id
FROM danh_muc WHERE ten_danh_muc = 'Đầu tư - tiết kiệm' AND loai = 'chi' AND so_tai_khoan IS NULL LIMIT 1;

-- 2b. Danh mục thu mặc định theo hình - loai='thu'
-- LƯU Ý: giữ "Thu khác" để gán tự động khi nhận tiền chuyển khoản
INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
VALUES ('Thu', 'Nhóm danh mục thu nhập', 'thu', NULL, NULL);

INSERT INTO danh_muc (ten_danh_muc, mo_ta, loai, so_tai_khoan, parent_id)
SELECT x.ten_danh_muc, x.mo_ta, 'thu', NULL, p.id
FROM (
    SELECT 'Thu hồi nợ' AS ten_danh_muc, 'Nhận lại tiền đã cho vay' AS mo_ta
    UNION ALL SELECT 'Kinh doanh', 'Thu nhập từ kinh doanh'
    UNION ALL SELECT 'Lợi nhuận', 'Lợi nhuận, cổ tức, đầu tư'
    UNION ALL SELECT 'Thưởng', 'Tiền thưởng, bonus'
    UNION ALL SELECT 'Trợ cấp', 'Trợ cấp, hỗ trợ tài chính'
    UNION ALL SELECT 'Lương', 'Thu nhập từ lương, thù lao'
    UNION ALL SELECT 'Thu khác', 'Các khoản thu nhập khác (mặc định nhận tiền)'
) x
JOIN (
    SELECT id
    FROM danh_muc
    WHERE ten_danh_muc = 'Thu' AND loai = 'thu' AND so_tai_khoan IS NULL AND parent_id IS NULL
    ORDER BY id DESC
    LIMIT 1
) p;

SELECT 'Database QLChiTieu đã tạo thành công!' AS Thong_Bao;
SELECT CONCAT('Số người dùng: ', COUNT(*)) AS Tong_Nguoi_Dung FROM nguoi_dung;
SELECT CONCAT('Số danh mục: ', COUNT(*)) AS Tong_Danh_Muc FROM danh_muc;
SELECT CONCAT('Số giao dịch: ', COUNT(*)) AS Tong_Giao_Dich FROM giao_dich;

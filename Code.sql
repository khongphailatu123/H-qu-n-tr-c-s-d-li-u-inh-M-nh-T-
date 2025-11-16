-- Tạo database
IF DB_ID('QuanLyDauThau') IS NULL
BEGIN
    CREATE DATABASE QuanLyDauThau;
END
GO
USE QuanLyDauThau;
GO
-- Bảng Nhà thầu
CREATE TABLE NhaThau (
    MaNhaThau INT IDENTITY(1,1) PRIMARY KEY,
    TenNhaThau NVARCHAR(200) NOT NULL,
    DiaChi NVARCHAR(300) NULL,
    SoDienThoai VARCHAR(20) NULL,
    Email VARCHAR(100) NULL,
    NgayTao DATETIME DEFAULT GETDATE()
);
-- Bảng Hợp đồng (định nghĩa 1 hợp đồng cần đấu thầu)
CREATE TABLE HopDong (
    MaHopDong INT IDENTITY(1,1) PRIMARY KEY,
    TenHopDong NVARCHAR(300) NOT NULL,
    MoTa NVARCHAR(1000) NULL,
    NgayKy DATE NULL,
    ThoiGianThucHien INT NULL, -- số ngày
    TrangThai NVARCHAR(50) DEFAULT 'Mới'
);

-- Bảng Phiên đấu thầu (một hợp đồng có thể có nhiều phiên đấu thầu)
CREATE TABLE DauThau (
    MaDauThau INT IDENTITY(1,1) PRIMARY KEY,
    MaHopDong INT NOT NULL,
    TenPhien NVARCHAR(200) NOT NULL,
    NgayMo DATE NOT NULL,
    NgayDong DATE NULL,
    GhiChu NVARCHAR(500) NULL,
    CONSTRAINT FK_DauThau_HopDong FOREIGN KEY (MaHopDong)
        REFERENCES HopDong(MaHopDong) ON DELETE CASCADE
);

-- Bảng Giá thầu (một phiên có nhiều giá thầu từ nhà thầu)
CREATE TABLE GiaThau (
    MaGiaThau INT IDENTITY(1,1) PRIMARY KEY,
    MaDauThau INT NOT NULL,
    MaNhaThau INT NOT NULL,
    SoTien DECIMAL(18,2) NOT NULL CHECK (SoTien >= 0),
    NgayGoi DATETIME DEFAULT GETDATE(),
    GhiChu NVARCHAR(500) NULL,
    CONSTRAINT FK_GiaThau_DauThau FOREIGN KEY (MaDauThau)
        REFERENCES DauThau(MaDauThau) ON DELETE CASCADE,
    CONSTRAINT FK_GiaThau_NhaThau FOREIGN KEY (MaNhaThau)
        REFERENCES NhaThau(MaNhaThau) ON DELETE NO ACTION
);

-- Bảng Kết quả (lưu kết quả sau mỗi phiên)
CREATE TABLE KetQua (
    MaKetQua INT IDENTITY(1,1) PRIMARY KEY,
    MaDauThau INT NOT NULL,
    MaNhaThauThang INT NULL,
    LoaiKetQua NVARCHAR(50) NOT NULL, -- VD: 'Chon', 'Huy', 'Chua xac dinh'
    GhiChu NVARCHAR(500) NULL,
    NgayCapNhat DATETIME DEFAULT GETDATE(),
    CONSTRAINT FK_KetQua_DauThau FOREIGN KEY (MaDauThau)
        REFERENCES DauThau(MaDauThau) ON DELETE CASCADE,
    CONSTRAINT FK_KetQua_NhaThauThang FOREIGN KEY (MaNhaThauThang)
        REFERENCES NhaThau(MaNhaThau)
);
--Indexes
CREATE INDEX IDX_NhaThau_Ten ON NhaThau(TenNhaThau);
--View
CREATE VIEW vw_TopGiaThau AS
SELECT d.MaDauThau, n.TenNhaThau, g.SoTien
FROM GiaThau g
JOIN DauThau d ON g.MaDauThau = d.MaDauThau
JOIN NhaThau n ON d.MaNhaThau = n.MaNhaThau;
--Stored Procedure
CREATE PROCEDURE sp_TimKiemHopDong
@Ten NVARCHAR(100)
AS
SELECT * FROM HopDong WHERE TenHopDong LIKE '%' + @Ten + '%';
--User Defined Function
CREATE FUNCTION fn_TinhTrungBinhGiaThau(@MaDauThau INT)
RETURNS DECIMAL(18,2)
AS
BEGIN
DECLARE @kq DECIMAL(18,2);
SELECT @kq = AVG(SoTien) FROM GiaThau WHERE MaDauThau = @MaDauThau;
RETURN @kq;
END;
--Trigger
CREATE TRIGGER trg_KiemTraGiaThau
ON GiaThau
FOR INSERT
AS
BEGIN
IF EXISTS (SELECT * FROM inserted WHERE SoTien < 0)
BEGIN
RAISERROR ('Gia thau khong hop le!', 16, 1);
ROLLBACK;
END
END;
--Quản lý người dùng
CREATE LOGIN user1 WITH PASSWORD='123';
CREATE USER user1 FOR LOGIN user1;
GRANT SELECT, INSERT ON NhaThau TO user1;
-- Dữ liệu Nhà thầu
INSERT INTO NhaThau(TenNhaThau, DiaChi, SoDienThoai, Email)
VALUES
('Công ty TNHH A', 'Hà Nội', '0241234567', 'contact@a.vn'),
('Công ty CP B', 'Hồ Chí Minh', '0282345678', 'info@b.vn'),
('Công ty Xây Dựng C', 'Đà Nẵng', '0236234567', 'hello@c.vn'),
('Công ty Vận Tải D', 'Hải Phòng', '0225345678', 'vt@d.vn'),
('Công ty Thiết Bị E', 'Nghệ An', '0238334567', 'support@e.vn');

-- Dữ liệu Hợp đồng
INSERT INTO HopDong(TenHopDong, MoTa, NgayKy, ThoiGianThucHien, TrangThai)
VALUES
('Xây dựng cầu 01', 'Xây cầu bắc qua sông ...', '2025-02-15', 180, 'Mở thầu'),
('Cung cấp thiết bị máy tính', 'Mua sắm 200 máy tính', '2025-03-01', 30, 'Mở thầu'),
('Sửa chữa trường học', 'Cải tạo phòng học', '2025-01-10', 60, 'Đã ký'),
('Vận chuyển hàng hóa A', 'Dịch vụ vận chuyển', '2025-04-05', 90, 'Mở thầu'),
('Lắp đặt hệ thống PCCC', 'Hệ thống báo cháy tòa nhà', '2025-05-20', 45, 'Mở thầu');

-- Dữ liệu Phiên đấu thầu
INSERT INTO DauThau(MaHopDong, TenPhien, NgayMo, NgayDong, GhiChu)
VALUES
(1, 'Phiên 1 - Cầu 01', '2025-06-01', '2025-06-10', 'Phiên chính'),
(2, 'Phiên 1 - Máy tính', '2025-06-05', '2025-06-15', NULL),
(3, 'Phiên 1 - Sửa trường', '2025-05-01', '2025-05-08', NULL),
(4, 'Phiên 1 - Vận chuyển A', '2025-06-10', '2025-06-20', NULL),
(5, 'Phiên 1 - PCCC', '2025-07-01', '2025-07-07', NULL);

-- Dữ liệu Giá thầu
INSERT INTO GiaThau(MaDauThau, MaNhaThau, SoTien, GhiChu)
VALUES
(1, 1, 1500000000, 'Giá ban đầu'),
(1, 2, 1450000000, 'Giảm giá 3%'),
(1, 3, 1520000000, 'Bao gồm VAT'),
(2, 2, 56000000, NULL),
(2, 5, 55000000, 'Ưu đãi cho số lượng'),
(3, 3, 120000000, NULL),
(4, 4, 30000000, NULL),
(4, 1, 29500000, 'Giá tốt'),
(5, 5, 45000000, NULL);

-- Dữ liệu Kết quả
INSERT INTO KetQua(MaDauThau, MaNhaThauThang, LoaiKetQua, GhiChu)
VALUES
(1, 2, 'Chon', 'Nhà thầu B trúng thầu'),
(2, 5, 'Chon', 'Nhà thầu E trúng thầu'),
(3, NULL, 'Chua xac dinh', 'Chờ đánh giá'),
(4, NULL, 'Huy', 'Không đủ hồ sơ'),
(5, NULL, 'Chua xac dinh', 'Chưa họp hội đồng');
-- Index tìm kiếm theo tên nhà thầu
CREATE INDEX IDX_NhaThau_Ten ON NhaThau(TenNhaThau);

-- Index cho bảng GiaThau (tìm mọi giá thầu theo phiên)
CREATE INDEX IDX_GiaThau_MaDauThau ON GiaThau(MaDauThau);

-- Index cho HopDong.TrangThai
CREATE INDEX IDX_HopDong_TrangThai ON HopDong(TrangThai);
-- View hiển thị các giá thầu của mỗi phiên kèm tên nhà thầu
CREATE VIEW vw_GiaThau_TheoPhien AS
SELECT 
    d.MaDauThau, d.TenPhien, g.MaGiaThau, g.SoTien, g.NgayGoi,
    n.MaNhaThau, n.TenNhaThau
FROM GiaThau g
JOIN DauThau d ON g.MaDauThau = d.MaDauThau
JOIN NhaThau n ON g.MaNhaThau = n.MaNhaThau;
-- Tìm hợp đồng theo tên (có thể dùng cho search)
CREATE PROCEDURE sp_TimKiemHopDong
    @ten NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM HopDong
    WHERE TenHopDong LIKE '%' + @ten + '%';
END;
GO

-- Lấy top 1 nhà thầu có giá thấp nhất cho một phiên
CREATE PROCEDURE sp_LayNhaThauThapNhat
    @MaDauThau INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 g.MaGiaThau, g.MaNhaThau, n.TenNhaThau, g.SoTien
    FROM GiaThau g
    JOIN NhaThau n ON g.MaNhaThau = n.MaNhaThau
    WHERE g.MaDauThau = @MaDauThau
    ORDER BY g.SoTien ASC, g.NgayGoi ASC;
END;
GO
--User-defined Function (hàm tính trung bình giá thầu)
CREATE FUNCTION fn_TinhTrungBinhGiaThau(@MaDauThau INT)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @kq DECIMAL(18,2);
    SELECT @kq = AVG(SoTien) FROM GiaThau WHERE MaDauThau = @MaDauThau;
    RETURN ISNULL(@kq, 0);
END;
GO
-- Trigger: không cho phép insert giá thầu âm, và log tự động (ví dụ raise error)
CREATE TRIGGER trg_KiemTraGiaThau
ON GiaThau
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    -- kiểm tra giá âm (mặc dù đã có CHECK, nhưng raise sớm)
    IF EXISTS(SELECT 1 FROM inserted WHERE SoTien < 0)
    BEGIN
        RAISERROR('Gia thau phai >= 0.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END

    -- thêm logic: nếu cùng nhà thầu đã thầu cho cùng phiên rồi, có thể update thay vì insert (tùy nghiệp vụ)
    -- (ví dụ không cho phép 2 lần insert cùng nhà thầu cho cùng phiên)
    IF EXISTS (
        SELECT i.MaDauThau, i.MaNhaThau
        FROM inserted i
        JOIN GiaThau g ON g.MaDauThau = i.MaDauThau AND g.MaNhaThau = i.MaNhaThau
        WHERE g.MaGiaThau <> i.MaGiaThau
    )
    BEGIN
        -- chỉ cảnh báo (tùy yêu cầu), ở đây ta cho phép nhưng có thể log hoặc block
        -- RAISERROR('Da ton tai gia thau cua nha thau cho phien nay.', 10, 1);
        -- không ROLLBACK ở đây để không gây lỗi; thay vào đó bạn có thể viết vào bảng log
        ;
    END
END;
GO
-- 1. Danh sách nhà thầu và số lần tham gia đấu thầu
SELECT n.MaNhaThau, n.TenNhaThau, COUNT(g.MaGiaThau) AS SoLanThamGia
FROM NhaThau n
LEFT JOIN GiaThau g ON n.MaNhaThau = g.MaNhaThau
GROUP BY n.MaNhaThau, n.TenNhaThau;

-- 2. Giờ lấy trung bình giá thầu cho một phiên (dùng function)
SELECT dbo.fn_TinhTrungBinhGiaThau(1) AS TrungBinhPhien1;

-- 3. Top 5 phiên có giá thầu trung bình thấp nhất
SELECT d.MaDauThau, d.TenPhien, AVG(g.SoTien) AS TB
FROM DauThau d
JOIN GiaThau g ON d.MaDauThau = g.MaDauThau
GROUP BY d.MaDauThau, d.TenPhien
ORDER BY TB ASC
OFFSET 0 ROWS FETCH NEXT 5 ROWS ONLY;
-- Tạo login/local user (chạy trên server có quyền tạo login)
-- Lưu ý: trong môi trường thực tế, không đặt password đơn giản
CREATE LOGIN ql_dt_user WITH PASSWORD = 'QlDauThau@2025';
USE QuanLyDauThau;
CREATE USER ql_dt_user FOR LOGIN ql_dt_user;

-- Gán quyền cơ bản (chỉ SELECT, INSERT, UPDATE lên bảng cần thiết)
GRANT SELECT, INSERT, UPDATE ON HopDong TO ql_dt_user;
GRANT SELECT, INSERT, UPDATE ON DauThau TO ql_dt_user;
GRANT SELECT, INSERT ON GiaThau TO ql_dt_user;
-- Không cấp quyền DROP/ALTER/DELETE để bảo vệ dữ liệu
-- Sao lưu full (thay đổi đường dẫn theo server)
BACKUP DATABASE QuanLyDauThau TO DISK = 'C:\Backups\QuanLyDauThau_FULL.bak'
WITH INIT, FORMAT, NAME = 'Full Backup - QuanLyDauThau';

SELECT * FROM INFORMATION_SCHEMA.TABLES;

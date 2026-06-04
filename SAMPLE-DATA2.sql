USE ITAssetManagementDB;
GO

-- ====================================================================
-- 1. EK KULLANICILARIN EKLENMESİ (2 Yeni User)
-- ====================================================================
INSERT INTO Users (username, email, password_hash, status, role)
VALUES 
('ayse.kaya', 'ayse@firma.com', '$2a$12$YtR3M...', 'ACTIVE', 'USER'),       -- Yeni gelen Yazılım Geliştirici
('murat.demir', 'murat@firma.com', '$2a$12$NbV5X...', 'ACTIVE', 'USER');    -- Yeni gelen Sistem Analisti

-- ====================================================================
-- 2. EK LİSANSLARIN EKLENMESİ (2 Yeni Lisans)
-- ====================================================================
INSERT INTO licenses (software_name, license_key, expiration_date, total_slots)
VALUES 
('Visual Studio Enterprise 2022', 'VS22E-XXXXX-YYYYY-ZZZZZ-11111', '2027-12-31', 25),
('Docker Desktop Business', 'DKR-BIZ-99821-MMX-001', '2026-11-30', 100);

-- ====================================================================
-- DİNAMİK ID EŞLEŞTİRMELERİ İÇİN DEĞİŞKENLERİN TANIMLANMASI
-- ====================================================================
DECLARE @AyseID UNIQUEIDENTIFIER, @MuratID UNIQUEIDENTIFIER, @AdminID UNIQUEIDENTIFIER;
DECLARE @LtAyse UNIQUEIDENTIFIER, @LtMurat UNIQUEIDENTIFIER, @SrvProd UNIQUEIDENTIFIER, @SwRack UNIQUEIDENTIFIER, @RtCore UNIQUEIDENTIFIER;
DECLARE @VsLicID UNIQUEIDENTIFIER, @DockerLicID UNIQUEIDENTIFIER, @WinLicID UNIQUEIDENTIFIER;

-- Kullanıcı GUID'lerini alalım
SELECT @AyseID = id FROM Users WHERE username = 'ayse.kaya';
SELECT @MuratID = id FROM Users WHERE username = 'murat.demir';
SELECT @AdminID = id FROM Users WHERE username = 'kerem.admin'; -- İşlemleri yapan yetkili

-- Lisans GUID'lerini alalım
SELECT @VsLicID = id FROM licenses WHERE software_name LIKE 'Visual Studio%';
SELECT @DockerLicID = id FROM licenses WHERE software_name LIKE 'Docker Desktop%';
SELECT @WinLicID = id FROM licenses WHERE software_name LIKE 'Windows Server%';

-- ====================================================================
-- 3. EK VARLIKLARIN EKLENMESİ (5 Yeni Asset)
-- ====================================================================
-- Ayşe ve Murat'ın laptopları ilk aşamada depoda (SPARE) ve zimmetsiz başlıyor, loglarda zimmetlenecek.
INSERT INTO Assets (asset_name, asset_type, ip_address, mac_address, status, location, assigned_user_id)
VALUES 
('LT-AYSE-01', 'LAPTOP', NULL, '1A:2B:3C:4D:5E:6F', 'SPARE', 'BT Depo', NULL),
('LT-MURAT-01', 'LAPTOP', NULL, '2B:3C:4D:5E:6F:7A', 'SPARE', 'BT Depo', NULL),
('SRV-PROD-DB', 'SERVER', '10.0.0.20', '3C:4D:5E:6F:7A:8B', 'ACTIVE', 'Veri Merkezi - Kabin B1', NULL),
('SW-RACK-B1', 'SWITCH', '192.168.2.5', '4D:5E:6F:7A:8B:9C', 'ACTIVE', 'Veri Merkezi - Kabin B1', NULL),
('RT-CORE-01', 'ROUTER', '192.168.2.1', '5E:6F:7A:8B:9C:1D', 'ACTIVE', 'Merkez Ofis - Sistem Odası', NULL);

-- Eklenen varlıkların GUID'lerini ara işlemler için değişkenlere çekelim
SELECT @LtAyse = id FROM Assets WHERE asset_name = 'LT-AYSE-01';
SELECT @LtMurat = id FROM Assets WHERE asset_name = 'LT-MURAT-01';
SELECT @SrvProd = id FROM Assets WHERE asset_name = 'SRV-PROD-DB';
SELECT @SwRack = id FROM Assets WHERE asset_name = 'SW-RACK-B1';
SELECT @RtCore = id FROM Assets WHERE asset_name = 'RT-CORE-01';

-- ====================================================================
-- 4. ASSET_LICENSES ATAMALARI (Çoktan Çoğa İlişkilendirme)
-- ====================================================================
-- Ayşe'nin laptopuna Visual Studio ve Docker, Murat'ın laptopuna Docker, Sunucuya ise Windows Server lisansı atayalım.
INSERT INTO asset_licenses (asset_id, license_id, assigned_at)
VALUES 
(@LtAyse, @VsLicID, GETDATE()),
(@LtAyse, @DockerLicID, GETDATE()),
(@LtMurat, @DockerLicID, GETDATE()),
(@SrvProd, @WinLicID, GETDATE());

-- ====================================================================
-- 5. AUDIT_LOGS TABLOSUNA 10 ADET SENARYO LOGUNUN EKLENMESİ
-- ====================================================================
-- Belirttiğiniz üzere yeni personellere laptop atanması, lisans eklenmesi, IP verilmesi gibi hareketleri içerir.

-- LOG 1: Ayşe'nin Laptopunun Envantere Girişi
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtAyse, @AdminID, 'CİHAZ_ENVANTER_KAYDI', NULL, '{"asset_name": "LT-AYSE-01", "status": "SPARE", "location": "BT Depo"}', DATEADD(minute, -50, GETDATE()));

-- LOG 2: Ayşe'ye Yeni Laptop Zimmetlenmesi (İşlem 1)
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtAyse, @AdminID, 'ZİMMET_ATAMA', '{"assigned_user_id": null, "status": "SPARE"}', '{"assigned_user_id": "' + CAST(@AyseID AS VARCHAR(50)) + '", "status": "ACTIVE"}', DATEADD(minute, -45, GETDATE()));

-- LOG 3: Ayşe'nin Cihazına IP Adresi Tanımlanması
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtAyse, @AdminID, 'AĞ_GÜNCELLEME', '{"ip_address": null}', '{"ip_address": "10.0.0.101"}', DATEADD(minute, -40, GETDATE()));

-- LOG 4: Ayşe'nin Cihazına Visual Studio Lisansı Bağlanması (İşlem 2)
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtAyse, @AdminID, 'LİSANS_ATAMA', NULL, '{"license_id": "' + CAST(@VsLicID AS VARCHAR(50)) + '", "software_name": "Visual Studio Enterprise 2022"}', DATEADD(minute, -35, GETDATE()));

-- LOG 5: Ayşe'nin Cihazına Docker Desktop Lisansı Bağlanması
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtAyse, @AdminID, 'LİSANS_ATAMA', NULL, '{"license_id": "' + CAST(@DockerLicID AS VARCHAR(50)) + '", "software_name": "Docker Desktop Business"}', DATEADD(minute, -30, GETDATE()));


-- LOG 6: Murat'ın Laptopunun Envantere Girişi
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtMurat, @AdminID, 'CİHAZ_ENVANTER_KAYDI', NULL, '{"asset_name": "LT-MURAT-01", "status": "SPARE", "location": "BT Depo"}', DATEADD(minute, -25, GETDATE()));

-- LOG 7: Murat'a Yeni Laptop Zimmetlenmesi (İşlem 3)
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtMurat, @AdminID, 'ZİMMET_ATAMA', '{"assigned_user_id": null, "status": "SPARE"}', '{"assigned_user_id": "' + CAST(@MuratID AS VARCHAR(50)) + '", "status": "ACTIVE"}', DATEADD(minute, -20, GETDATE()));

-- LOG 8: Murat'ın Cihazına IP Adresi Tanımlanması
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtMurat, @AdminID, 'AĞ_GÜNCELLEME', '{"ip_address": null}', '{"ip_address": "10.0.0.102"}', DATEADD(minute, -15, GETDATE()));

-- LOG 9: Murat'ın Cihazına Docker Desktop Lisansı Bağlanması (İşlem 4)
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@LtMurat, @AdminID, 'LİSANS_ATAMA', NULL, '{"license_id": "' + CAST(@DockerLicID AS VARCHAR(50)) + '", "software_name": "Docker Desktop Business"}', DATEADD(minute, -10, GETDATE()));


-- LOG 10: Üretim Veritabanı Sunucusunun Lokasyon Değişikliği (Sistem Odasından Kabine)
INSERT INTO audit_logs (asset_id, action_by_id, action_type, old_value, new_value, logged_at)
VALUES (@SrvProd, @AdminID, 'KONUM_GÜNCELLEME', '{"location": "BT Depo"}', '{"location": "Veri Merkezi - Kabin B1"}', DATEADD(minute, -5, GETDATE()));
GO
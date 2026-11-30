USE master;
GO

-- Veritabani varsa sil ve yeniden olustur
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'OnlineAlisverisSistemi')
BEGIN
    ALTER DATABASE OnlineAlisverisSistemi SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE OnlineAlisverisSistemi;
END
GO

CREATE DATABASE OnlineAlisverisSistemi
    COLLATE Turkish_CI_AS;
GO

USE OnlineAlisverisSistemi;
GO


CREATE TABLE kategori (
    kategori_id     INT             IDENTITY(1,1)   NOT NULL,
    ad              NVARCHAR(100)                   NOT NULL,
    ust_kategori_id INT                             NULL,       -- Self-reference (NULL = kok kategori)

    CONSTRAINT PK_kategori
        PRIMARY KEY CLUSTERED (kategori_id),

    CONSTRAINT FK_kategori_ust
        FOREIGN KEY (ust_kategori_id)
        REFERENCES kategori (kategori_id),

    CONSTRAINT CHK_kategori_ad_bos
        CHECK (LEN(LTRIM(RTRIM(ad))) > 0),

    CONSTRAINT CHK_kategori_self
        CHECK (ust_kategori_id <> kategori_id)   -- Kendisinin ebeveyni olamaz
);
GO

-- ------------------------------------------------------------
-- 2. ÜRÜN Tablosu
-- ------------------------------------------------------------
CREATE TABLE urun (
    urun_id         INT             IDENTITY(1,1)   NOT NULL,
    ad              NVARCHAR(200)                   NOT NULL,
    aciklama        NVARCHAR(MAX)                   NULL,
    fiyat           DECIMAL(18,2)                   NOT NULL,
    stok            INT                             NOT NULL    DEFAULT 0,
    kategori_id     INT                             NOT NULL,
    marka           NVARCHAR(100)                   NULL,
    aktif_mi        BIT                             NOT NULL    DEFAULT 1,
    eklenme_tarihi  DATETIME2                       NOT NULL    DEFAULT SYSDATETIME(),

    CONSTRAINT PK_urun
        PRIMARY KEY CLUSTERED (urun_id),

    CONSTRAINT FK_urun_kategori
        FOREIGN KEY (kategori_id)
        REFERENCES kategori (kategori_id),

    CONSTRAINT CHK_urun_fiyat
        CHECK (fiyat > 0),                          -- Fiyat sifirdan buyuk olmali

    CONSTRAINT CHK_urun_stok
        CHECK (stok >= 0)                           -- Stok negatif olamaz
);
GO

-- ------------------------------------------------------------
-- 3. KULLANICI Tablosu
-- ------------------------------------------------------------
CREATE TABLE kullanici (
    kullanici_id    INT             IDENTITY(1,1)   NOT NULL,
    ad              NVARCHAR(100)                   NOT NULL,
    soyad           NVARCHAR(100)                   NOT NULL,
    e_posta         NVARCHAR(255)                   NOT NULL,
    sifre_hash      NVARCHAR(512)                   NOT NULL,
    telefon         NVARCHAR(20)                    NULL,
    adres           NVARCHAR(500)                   NULL,
    kayit_tarihi    DATETIME2                       NOT NULL    DEFAULT SYSDATETIME(),

    CONSTRAINT PK_kullanici
        PRIMARY KEY CLUSTERED (kullanici_id),

    CONSTRAINT UQ_kullanici_eposta
        UNIQUE (e_posta),

    CONSTRAINT CHK_kullanici_eposta
        CHECK (e_posta LIKE '%_@_%.__%'),           -- Temel e-posta format kontrolu

    CONSTRAINT CHK_kullanici_ad_bos
        CHECK (LEN(LTRIM(RTRIM(ad))) > 0)
);
GO

-- ------------------------------------------------------------
-- 4. SİPARİŞ Tablosu
-- ------------------------------------------------------------
CREATE TABLE siparis (
    siparis_id          INT             IDENTITY(1,1)   NOT NULL,
    kullanici_id        INT                             NOT NULL,
    siparis_tarihi      DATETIME2                       NOT NULL    DEFAULT SYSDATETIME(),
    toplam_tutar        DECIMAL(18,2)                   NOT NULL,
    durum               NVARCHAR(50)                    NOT NULL    DEFAULT N'Beklemede',
    teslimat_adresi     NVARCHAR(500)                   NOT NULL,

    CONSTRAINT PK_siparis
        PRIMARY KEY CLUSTERED (siparis_id),

    CONSTRAINT FK_siparis_kullanici
        FOREIGN KEY (kullanici_id)
        REFERENCES kullanici (kullanici_id),

    CONSTRAINT CHK_siparis_toplam
        CHECK (toplam_tutar >= 0),

    CONSTRAINT CHK_siparis_durum
        CHECK (durum IN (N'Beklemede', N'Onaylandi', N'Hazirlaniyor',
                         N'Kargoya Verildi', N'Teslim Edildi', N'Iptal Edildi'))
);
GO

-- ------------------------------------------------------------
-- 5. SİPARİŞ DETAY Tablosu
-- ------------------------------------------------------------
CREATE TABLE siparis_detay (
    detay_id        INT             IDENTITY(1,1)   NOT NULL,
    siparis_id      INT                             NOT NULL,
    urun_id         INT                             NOT NULL,
    adet            INT                             NOT NULL,
    birim_fiyat     DECIMAL(18,2)                   NOT NULL,
    ara_toplam      AS (adet * birim_fiyat)         PERSISTED,  -- Hesaplanan sutun

    CONSTRAINT PK_siparis_detay
        PRIMARY KEY CLUSTERED (detay_id),

    CONSTRAINT FK_detay_siparis
        FOREIGN KEY (siparis_id)
        REFERENCES siparis (siparis_id),

    CONSTRAINT FK_detay_urun
        FOREIGN KEY (urun_id)
        REFERENCES urun (urun_id),

    CONSTRAINT CHK_detay_adet
        CHECK (adet > 0),                           -- Adet sifirdan buyuk olmali

    CONSTRAINT CHK_detay_birim_fiyat
        CHECK (birim_fiyat > 0)
);
GO


-- ============================================================
-- BOLUM 2: İNDEKSLER
-- ============================================================

CREATE NONCLUSTERED INDEX IX_urun_kategori_id
    ON urun (kategori_id);

CREATE NONCLUSTERED INDEX IX_urun_aktif_fiyat
    ON urun (aktif_mi, fiyat);

CREATE NONCLUSTERED INDEX IX_siparis_kullanici_id
    ON siparis (kullanici_id);

CREATE NONCLUSTERED INDEX IX_siparis_tarihi
    ON siparis (siparis_tarihi DESC);

CREATE NONCLUSTERED INDEX IX_detay_siparis_id
    ON siparis_detay (siparis_id);

CREATE NONCLUSTERED INDEX IX_detay_urun_id
    ON siparis_detay (urun_id);
GO


-- ============================================================
-- BOLUM 3: MOCK VERİ - KATEGORİ (20 Kayıt)
-- ============================================================

SET IDENTITY_INSERT kategori ON;

INSERT INTO kategori (kategori_id, ad, ust_kategori_id) VALUES
-- Kok kategoriler
(1,  N'Elektronik',              NULL),
(2,  N'Giyim & Moda',           NULL),
(3,  N'Ev & Yasam',             NULL),
(4,  N'Spor & Outdoor',         NULL),
(5,  N'Kitap & Muzik & Film',   NULL),
(6,  N'Kozmetik & Kisisel Bakim', NULL),
(7,  N'Oyuncak & Hobi',         NULL),
(8,  N'Gida & Icecek',          NULL),
-- Alt kategoriler - Elektronik
(9,  N'Telefon & Aksesuar',     1),
(10, N'Bilgisayar & Tablet',    1),
(11, N'Kucuk Ev Aletleri',      1),
(12, N'Ses Sistemleri',         1),
-- Alt kategoriler - Giyim
(13, N'Kadin Giyim',            2),
(14, N'Erkek Giyim',            2),
(15, N'Cocuk Giyim',            2),
(16, N'Ayakkabi & Canta',       2),
-- Alt kategoriler - Ev
(17, N'Mobilya',                3),
(18, N'Mutfak Gerecleri',       3),
(19, N'Banyo Urunleri',         3),
(20, N'Aydinlatma',             3);

SET IDENTITY_INSERT kategori OFF;
GO


-- ============================================================
-- BOLUM 4: MOCK VERİ - KULLANICI (100 Kayıt)
-- ============================================================

SET IDENTITY_INSERT kullanici ON;

INSERT INTO kullanici (kullanici_id, ad, soyad, e_posta, sifre_hash, telefon, adres, kayit_tarihi) VALUES
(1,  N'Ahmet',    N'Yilmaz',    'ahmet.yilmaz@gmail.com',    'AQAAAAEAACcQAAAAEHkW7x9P2mJq', '05301234567', N'Kadikoy, Istanbul',          '2023-01-15'),
(2,  N'Ayse',     N'Kaya',      'ayse.kaya@hotmail.com',     'AQAAAAEAACcQAAAAEKpL3n8R4sMs', '05421234568', N'Cankaya, Ankara',            '2023-01-20'),
(3,  N'Mehmet',   N'Demir',     'mehmet.demir@yahoo.com',    'AQAAAAEAACcQAAAAELmN5o9S5tNt', '05531234569', N'Karsiyaka, Izmir',           '2023-02-05'),
(4,  N'Fatma',    N'Celik',     'fatma.celik@gmail.com',     'AQAAAAEAACcQAAAAEMnO6p0T6uOu', '05061234570', N'Nilufer, Bursa',             '2023-02-10'),
(5,  N'Ali',      N'Sahin',     'ali.sahin@outlook.com',     'AQAAAAEAACcQAAAAENoP7q1U7vPv', '05321234571', N'Seyhan, Adana',              '2023-02-15'),
(6,  N'Zeynep',   N'Arslan',    'zeynep.arslan@gmail.com',   'AQAAAAEAACcQAAAAEOpQ8r2V8wQw', '05431234572', N'Atakum, Samsun',             '2023-03-01'),
(7,  N'Mustafa',  N'Dogan',     'mustafa.dogan@gmail.com',   'AQAAAAEAACcQAAAAEPqR9s3W9xRx', '05541234573', N'Meram, Konya',               '2023-03-10'),
(8,  N'Elif',     N'Aydin',     'elif.aydin@hotmail.com',    'AQAAAAEAACcQAAAAEQrS0t4X0ySy', '05071234574', N'Osmangazi, Bursa',           '2023-03-20'),
(9,  N'Hasan',    N'Ozturk',    'hasan.ozturk@gmail.com',   'AQAAAAEAACcQAAAAERsT1u5Y1zTz', '05331234575', N'Bornova, Izmir',             '2023-04-01'),
(10, N'Merve',    N'Koc',       'merve.koc@gmail.com',       'AQAAAAEAACcQAAAAEStU2v6Z2aUa', '05441234576', N'Uskudar, Istanbul',          '2023-04-05'),
(11, N'Ibrahim',  N'Kurt',      'ibrahim.kurt@yahoo.com',    'AQAAAAEAACcQAAAAETuV3w7a3bVb', '05551234577', N'Yenimahalle, Ankara',        '2023-04-10'),
(12, N'Selin',    N'Polat',     'selin.polat@gmail.com',     'AQAAAAEAACcQAAAAEUvW4x8b4cWc', '05081234578', N'Muratpasa, Antalya',         '2023-04-15'),
(13, N'Burak',    N'Tas',       'burak.tas@outlook.com',     'AQAAAAEAACcQAAAAEVwX5y9c5dXd', '05341234579', N'Mezitli, Mersin',            '2023-05-01'),
(14, N'Pinar',    N'Yildiz',    'pinar.yildiz@gmail.com',    'AQAAAAEAACcQAAAAEWxY6z0d6eYe', '05451234580', N'Gaziosmanpasa, Istanbul',    '2023-05-05'),
(15, N'Emre',     N'Aksoy',     'emre.aksoy@gmail.com',      'AQAAAAEAACcQAAAAEXyZ7a1e7fZf', '05561234581', N'Kecioren, Ankara',           '2023-05-10'),
(16, N'Tugba',    N'Guler',     'tugba.guler@hotmail.com',   'AQAAAAEAACcQAAAAEYzA8b2f8gAg', '05091234582', N'Kepez, Antalya',             '2023-05-15'),
(17, N'Serkan',   N'Bulut',     'serkan.bulut@gmail.com',    'AQAAAAEAACcQAAAAEZaB9c3g9hBh', '05351234583', N'Selcuklu, Konya',            '2023-06-01'),
(18, N'Gamze',    N'Simsek',    'gamze.simsek@gmail.com',    'AQAAAAEAACcQAAAAEabC0d4h0iCi', '05461234584', N'Yunusemre, Manisa',          '2023-06-05'),
(19, N'Koray',    N'Erdogan',   'koray.erdogan@yahoo.com',   'AQAAAAEAACcQAAAAEbcD1e5i1jDj', '05571234585', N'Karatay, Konya',             '2023-06-10'),
(20, N'Dilan',    N'Ozdemir',   'dilan.ozdemir@gmail.com',   'AQAAAAEAACcQAAAAEcdE2f6j2kEk', '05121234586', N'Karabaglar, Izmir',          '2023-06-15'),
(21, N'Oguz',     N'Karaca',    'oguz.karaca@gmail.com',     'AQAAAAEAACcQAAAAEdEF3g7k3lFl', '05361234587', N'Mamak, Ankara',              '2023-07-01'),
(22, N'Neslihan', N'Acar',      'neslihan.acar@hotmail.com', 'AQAAAAEAACcQAAAAEeFG4h8l4mGm', '05471234588', N'Atasehir, Istanbul',         '2023-07-05'),
(23, N'Volkan',   N'Ucar',      'volkan.ucar@gmail.com',     'AQAAAAEAACcQAAAAEfGH5i9m5nHn', '05581234589', N'Altindag, Ankara',           '2023-07-10'),
(24, N'Bahar',    N'Bozkurt',   'bahar.bozkurt@gmail.com',   'AQAAAAEAACcQAAAAEgHI6j0n6oIi', '05131234590', N'Konak, Izmir',               '2023-07-15'),
(25, N'Cenk',     N'Kaplan',    'cenk.kaplan@outlook.com',   'AQAAAAEAACcQAAAAEhIJ7k1o7pJj', '05371234591', N'Maltepe, Istanbul',          '2023-08-01'),
(26, N'Esra',     N'Tekin',     'esra.tekin@gmail.com',      'AQAAAAEAACcQAAAAEiJK8l2p8qKk', '05481234592', N'Tarsus, Mersin',             '2023-08-05'),
(27, N'Tayfun',   N'Aslan',     'tayfun.aslan@gmail.com',    'AQAAAAEAACcQAAAAEjKL9m3q9rLl', '05591234593', N'Pamukkale, Denizli',         '2023-08-10'),
(28, N'Melis',    N'Cinar',     'melis.cinar@hotmail.com',   'AQAAAAEAACcQAAAAEkLM0n4r0sMm', '05141234594', N'Eregli, Konya',              '2023-08-15'),
(29, N'Arda',     N'Sen',       'arda.sen@gmail.com',        'AQAAAAEAACcQAAAAElMN1o5s1tNn', '05381234595', N'Etimesgut, Ankara',          '2023-09-01'),
(30, N'Ilknur',   N'Gunes',     'ilknur.gunes@gmail.com',    'AQAAAAEAACcQAAAAEmNO2p6t2uOo', '05491234596', N'Sultangazi, Istanbul',       '2023-09-05'),
(31, N'Ferhat',   N'Kara',      'ferhat.kara@yahoo.com',     'AQAAAAEAACcQAAAAEnOP3q7u3vPp', '05151234597', N'Ortahisar, Trabzon',         '2023-09-10'),
(32, N'Sibel',    N'Oz',        'sibel.oz@gmail.com',        'AQAAAAEAACcQAAAAEoPQ4r8v4wQq', '05391234598', N'Inegol, Bursa',              '2023-09-15'),
(33, N'Kadir',    N'Yavuz',     'kadir.yavuz@gmail.com',     'AQAAAAEAACcQAAAAEpQR5s9w5xRr', '05161234599', N'Alanya, Antalya',            '2023-10-01'),
(34, N'Hatice',   N'Bal',       'hatice.bal@hotmail.com',    'AQAAAAEAACcQAAAAEqRS6t0x6ySs', '05471234600', N'Corum Merkez, Corum',        '2023-10-05'),
(35, N'Selim',    N'Korkmaz',   'selim.korkmaz@gmail.com',   'AQAAAAEAACcQAAAAErST7u1y7zTt', '05581234601', N'Iskenderun, Hatay',          '2023-10-10'),
(36, N'Aysun',    N'Demirci',   'aysun.demirci@gmail.com',   'AQAAAAEAACcQAAAAEsTU8v2z8aUu', '05091234602', N'Tokat Merkez, Tokat',        '2023-10-15'),
(37, N'Bora',     N'Cetin',     'bora.cetin@outlook.com',    'AQAAAAEAACcQAAAAEtUV9w3a9bVv', '05371234603', N'Sivas Merkez, Sivas',        '2023-11-01'),
(38, N'Ozlem',    N'Uslu',      'ozlem.uslu@gmail.com',      'AQAAAAEAACcQAAAAEuVW0x4b0cWw', '05481234604', N'Erzurum Merkez, Erzurum',    '2023-11-05'),
(39, N'Murat',    N'Yurt',      'murat.yurt@gmail.com',      'AQAAAAEAACcQAAAAEvWX1y5c1dXx', '05591234605', N'Malatya Merkez, Malatya',    '2023-11-10'),
(40, N'Betul',    N'Akbas',     'betul.akbas@hotmail.com',   'AQAAAAEAACcQAAAAEwXY2z6d2eYy', '05121234606', N'Elazig Merkez, Elazig',      '2023-11-15'),
(41, N'Tolga',    N'Ince',      'tolga.ince@gmail.com',      'AQAAAAEAACcQAAAAExYZ3a7e3fZz', '05361234607', N'Diyarbakir Merkez',          '2023-12-01'),
(42, N'Rengin',   N'Pek',       'rengin.pek@gmail.com',      'AQAAAAEAACcQAAAAEyZA4b8f4gAa', '05471234608', N'Sanliurfa Merkez',           '2023-12-05'),
(43, N'Onur',     N'Toprak',    'onur.toprak@yahoo.com',     'AQAAAAEAACcQAAAAEzAB5c9g5hBb', '05581234609', N'Gaziantep Merkez',           '2023-12-10'),
(44, N'Nurcan',   N'Ekici',     'nurcan.ekici@gmail.com',    'AQAAAAEAACcQAAAAEaBC6d0h6iCc', '05131234610', N'Kahramanmaras Merkez',       '2023-12-15'),
(45, N'Bulent',   N'Inan',      'bulent.inan@gmail.com',     'AQAAAAEAACcQAAAAEbCD7e1i7jDd', '05381234611', N'Adiyaman Merkez',            '2024-01-05'),
(46, N'Derya',    N'Gunay',     'derya.gunay@hotmail.com',   'AQAAAAEAACcQAAAAEcDE8f2j8kEe', '05491234612', N'Maras Merkez',               '2024-01-10'),
(47, N'Caner',    N'Erdem',     'caner.erdem@gmail.com',     'AQAAAAEAACcQAAAAEdEF9g3k9lFf', '05151234613', N'Balikesir Merkez',           '2024-01-15'),
(48, N'Serap',    N'Aktug',     'serap.aktug@gmail.com',     'AQAAAAEAACcQAAAAEeFG0h4l0mGg', '05391234614', N'Canakkale Merkez',           '2024-02-01'),
(49, N'Alper',    N'Bayrak',    'alper.bayrak@outlook.com',  'AQAAAAEAACcQAAAAEfGH1i5m1nHh', '05161234615', N'Tekirdag Merkez',            '2024-02-05'),
(50, N'Ipek',     N'Ercan',     'ipek.ercan@gmail.com',      'AQAAAAEAACcQAAAAEgHI2j6n2oIi', '05461234616', N'Edirne Merkez',              '2024-02-10'),
(51, N'Gokhan',   N'Yener',     'gokhan.yener@gmail.com',    'AQAAAAEAACcQAAAAEhIJ3k7o3pJj', '05571234617', N'Kirklareli Merkez',          '2024-02-15'),
(52, N'Eda',      N'Sezer',     'eda.sezer@hotmail.com',     'AQAAAAEAACcQAAAAEiJK4l8p4qKk', '05081234618', N'Bilecik Merkez',             '2024-03-01'),
(53, N'Hakan',    N'Sonmez',    'hakan.sonmez@gmail.com',    'AQAAAAEAACcQAAAAEjKL5m9q5rLl', '05341234619', N'Kutahya Merkez',             '2024-03-05'),
(54, N'Naz',      N'Uyar',      'naz.uyar@gmail.com',        'AQAAAAEAACcQAAAAEkLM6n0r6sMm', '05451234620', N'Afyonkarahisar Merkez',      '2024-03-10'),
(55, N'Levent',   N'Polat',     'levent.polat@yahoo.com',    'AQAAAAEAACcQAAAAElMN7o1s7tNn', '05561234621', N'Usak Merkez',                '2024-03-15'),
(56, N'Ceyda',    N'Ayaz',      'ceyda.ayaz@gmail.com',      'AQAAAAEAACcQAAAAEmNO8p2t8uOo', '05091234622', N'Mugla Merkez',               '2024-04-01'),
(57, N'Baris',    N'Kucuk',     'baris.kucuk@gmail.com',     'AQAAAAEAACcQAAAAEnOP9q3u9vPp', '05371234623', N'Fethiye, Mugla',             '2024-04-05'),
(58, N'Arzu',     N'Donmez',    'arzu.donmez@hotmail.com',   'AQAAAAEAACcQAAAAEoPQ0r4v0wQq', '05481234624', N'Marmaris, Mugla',            '2024-04-10'),
(59, N'Taner',    N'Yuce',      'taner.yuce@gmail.com',      'AQAAAAEAACcQAAAAEpQR1s5w1xRr', '05591234625', N'Bodrum, Mugla',              '2024-04-15'),
(60, N'Mine',     N'Kartal',    'mine.kartal@gmail.com',     'AQAAAAEAACcQAAAAEqRS2t6x2ySs', '05121234626', N'Didim, Aydin',               '2024-05-01'),
(61, N'Ozan',     N'Erel',      'ozan.erel@outlook.com',     'AQAAAAEAACcQAAAAErST3u7y3zTt', '05361234627', N'Kusadasi, Aydin',            '2024-05-05'),
(62, N'Filiz',    N'Altan',     'filiz.altan@gmail.com',     'AQAAAAEAACcQAAAAEsTU4v8z4aUu', '05471234628', N'Nazilli, Aydin',             '2024-05-10'),
(63, N'Utku',     N'Boz',       'utku.boz@gmail.com',        'AQAAAAEAACcQAAAAEtUV5w9a5bVv', '05581234629', N'Denizli Merkez',             '2024-05-15'),
(64, N'Aysegul',  N'Turk',      'aysegul.turk@hotmail.com',  'AQAAAAEAACcQAAAAEuVW6x0b6cWw', '05131234630', N'Isparta Merkez',             '2024-06-01'),
(65, N'Burak',    N'Sari',      'burak.sari@gmail.com',      'AQAAAAEAACcQAAAAEvWX7y1c7dXx', '05381234631', N'Burdur Merkez',              '2024-06-05'),
(66, N'Tugce',    N'Can',       'tugce.can@gmail.com',       'AQAAAAEAACcQAAAAEwXY8z2d8eYy', '05491234632', N'Kayseri Merkez',             '2024-06-10'),
(67, N'Cengiz',   N'Akin',      'cengiz.akin@yahoo.com',     'AQAAAAEAACcQAAAAExYZ9a3e9fZz', '05151234633', N'Kayseri Talas',              '2024-06-15'),
(68, N'Meltem',   N'Ozkan',     'meltem.ozkan@gmail.com',    'AQAAAAEAACcQAAAAEyZA0b4f0gAa', '05391234634', N'Sivas Merkez',               '2024-07-01'),
(69, N'Alican',   N'Dagci',     'alican.dagci@gmail.com',    'AQAAAAEAACcQAAAAEzAB1c5g1hBb', '05161234635', N'Nevsehir Merkez',            '2024-07-05'),
(70, N'Irem',     N'Cakir',     'irem.cakir@hotmail.com',    'AQAAAAEAACcQAAAAEaBC2d6h2iCc', '05461234636', N'Kapadokya, Nevsehir',        '2024-07-10'),
(71, N'Tuncay',   N'Eker',      'tuncay.eker@gmail.com',     'AQAAAAEAACcQAAAAEbCD3e7i3jDd', '05571234637', N'Aksaray Merkez',             '2024-07-15'),
(72, N'Gizem',    N'Demirel',   'gizem.demirel@gmail.com',   'AQAAAAEAACcQAAAAEcDE4f8j4kEe', '05081234638', N'Nigde Merkez',               '2024-08-01'),
(73, N'Erhan',    N'Bas',       'erhan.bas@outlook.com',     'AQAAAAEAACcQAAAAEdEF5g9k5lFf', '05341234639', N'Mus Merkez',                 '2024-08-05'),
(74, N'Dilek',    N'Kilic',     'dilek.kilic@gmail.com',     'AQAAAAEAACcQAAAAEeFG6h0l6mGg', '05451234640', N'Van Merkez',                 '2024-08-10'),
(75, N'Serhat',   N'Ozer',      'serhat.ozer@gmail.com',     'AQAAAAEAACcQAAAAEfGH7i1m7nHh', '05561234641', N'Bitlis Merkez',              '2024-08-15'),
(76, N'Aylin',    N'Bircan',    'aylin.bircan@hotmail.com',  'AQAAAAEAACcQAAAAEgHI8j2n8oIi', '05091234642', N'Siirt Merkez',               '2024-09-01'),
(77, N'Berk',     N'Gul',       'berk.gul@gmail.com',        'AQAAAAEAACcQAAAAEhIJ9k3o9pJj', '05371234643', N'Batman Merkez',              '2024-09-05'),
(78, N'Sedef',    N'Altun',     'sedef.altun@gmail.com',     'AQAAAAEAACcQAAAAEiJK0l4p0qKk', '05481234644', N'Mardin Merkez',              '2024-09-10'),
(79, N'Engin',    N'Ozmen',     'engin.ozmen@yahoo.com',     'AQAAAAEAACcQAAAAEjKL1m5q1rLl', '05591234645', N'Midyat, Mardin',             '2024-09-15'),
(80, N'Fidan',    N'Arslan',    'fidan.arslan@gmail.com',    'AQAAAAEAACcQAAAAEkLM2n6r2sMm', '05121234646', N'Sanliurfa Merkez',           '2024-10-01'),
(81, N'Gurkan',   N'Kocer',     'gurkan.kocer@gmail.com',    'AQAAAAEAACcQAAAAElMN3o7s3tNn', '05361234647', N'Gaziantep Sahinbey',         '2024-10-05'),
(82, N'Sibel',    N'Demirkan',  'sibel.demirkan@hotmail.com','AQAAAAEAACcQAAAAEmNO4p8t4uOo', '05471234648', N'Kilis Merkez',               '2024-10-10'),
(83, N'Ufuk',     N'Gokce',     'ufuk.gokce@gmail.com',      'AQAAAAEAACcQAAAAEnOP5q9u5vPp', '05581234649', N'Antakya, Hatay',             '2024-10-15'),
(84, N'Pelin',    N'Erturk',    'pelin.erturk@gmail.com',    'AQAAAAEAACcQAAAAEoPQ6r0v6wQq', '05131234650', N'Adana Cukurova',             '2024-11-01'),
(85, N'Cemre',    N'Mert',      'cemre.mert@outlook.com',    'AQAAAAEAACcQAAAAEpQR7s1w7xRr', '05381234651', N'Mersin Toroslar',            '2024-11-05'),
(86, N'Ilhan',    N'Savci',     'ilhan.savci@gmail.com',     'AQAAAAEAACcQAAAAEqRS8t2x8ySs', '05491234652', N'Antalya Konyaalti',          '2024-11-10'),
(87, N'Gokce',    N'Bilgin',    'gokce.bilgin@gmail.com',    'AQAAAAEAACcQAAAAErST9u3y9zTt', '05151234653', N'Antalya Muratpasa',          '2024-11-15'),
(88, N'Semih',    N'Tanri',     'semih.tanri@hotmail.com',   'AQAAAAEAACcQAAAAEsTU0v4z0aUu', '05391234654', N'Izmir Buca',                 '2024-12-01'),
(89, N'Kubra',    N'Yaman',     'kubra.yaman@gmail.com',     'AQAAAAEAACcQAAAAEtUV1w5a1bVv', '05161234655', N'Izmir Gaziemir',             '2024-12-05'),
(90, N'Mert',     N'Aydogan',   'mert.aydogan@gmail.com',    'AQAAAAEAACcQAAAAEuVW2x6b2cWw', '05461234656', N'Ankara Sincan',              '2024-12-10'),
(91, N'Sanem',    N'Ozdil',     'sanem.ozdil@yahoo.com',     'AQAAAAEAACcQAAAAEvWX3y7c3dXx', '05571234657', N'Ankara Golbasi',             '2024-12-15'),
(92, N'Kaan',     N'Onder',     'kaan.onder@gmail.com',      'AQAAAAEAACcQAAAAEwXY4z8d4eYy', '05081234658', N'Istanbul Bahcelievler',      '2025-01-05'),
(93, N'Aslihan',  N'Pala',      'aslihan.pala@gmail.com',    'AQAAAAEAACcQAAAAExYZ5a9e5fZz', '05341234659', N'Istanbul Bagcilar',          '2025-01-10'),
(94, N'Emir',     N'Unsal',     'emir.unsal@hotmail.com',    'AQAAAAEAACcQAAAAEyZA6b0f6gAa', '05451234660', N'Istanbul Besiktas',          '2025-01-15'),
(95, N'Nisan',    N'Ileri',     'nisan.ileri@gmail.com',     'AQAAAAEAACcQAAAAEzAB7c1g7hBb', '05561234661', N'Istanbul Sariyer',           '2025-02-01'),
(96, N'Cem',      N'Uzun',      'cem.uzun@gmail.com',        'AQAAAAEAACcQAAAAEaBC8d2h8iCc', '05091234662', N'Istanbul Sisli',             '2025-02-05'),
(97, N'Derya',    N'Yesil',     'derya.yesil@outlook.com',   'AQAAAAEAACcQAAAAEbCD9e3i9jDd', '05371234663', N'Istanbul Kagithane',         '2025-02-10'),
(98, N'Furkan',   N'Keles',     'furkan.keles@gmail.com',    'AQAAAAEAACcQAAAAEcDE0f4j0kEe', '05481234664', N'Istanbul Beylikduzu',        '2025-02-15'),
(99, N'Cansu',    N'Dedeoglu',  'cansu.dedeoglu@gmail.com',  'AQAAAAEAACcQAAAAEdEF1g5k1lFf', '05591234665', N'Istanbul Esenyurt',          '2025-03-01'),
(100,N'Umut',     N'Celik',     'umut.celik@gmail.com',      'AQAAAAEAACcQAAAAEeFG2h6l2mGg', '05131234666', N'Istanbul Pendik',            '2025-03-05');

SET IDENTITY_INSERT kullanici OFF;
GO


-- ============================================================
-- BOLUM 5: MOCK VERİ - ÜRÜN (100 Kayıt)
-- ============================================================

SET IDENTITY_INSERT urun ON;

INSERT INTO urun (urun_id, ad, aciklama, fiyat, stok, kategori_id, marka, aktif_mi, eklenme_tarihi) VALUES
-- Telefon & Aksesuar (kategori_id = 9)
(1,  N'Samsung Galaxy S24 Ultra',    N'6.8 inc, 200MP kamera, 5000mAh',         54999.00,  45, 9,  N'Samsung',    1, '2024-01-10'),
(2,  N'iPhone 15 Pro Max',           N'6.7 inc, A17 Pro chip, Titanium',         69999.00,  30, 9,  N'Apple',      1, '2024-01-10'),
(3,  N'Xiaomi 14 Ultra',             N'6.73 inc, Leica kamera sistemi',          39999.00,  60, 9,  N'Xiaomi',     1, '2024-02-01'),
(4,  N'Google Pixel 8 Pro',          N'6.7 inc, Google AI ozellikleri',          34999.00,  25, 9,  N'Google',     1, '2024-02-15'),
(5,  N'OnePlus 12',                  N'6.82 inc, 100W SuperVOOC sarj',           29999.00,  40, 9,  N'OnePlus',    1, '2024-03-01'),
(6,  N'Samsung Wireless Sarj Pad',   N'15W hizli kablosuz sarj',                  799.00, 200, 9,  N'Samsung',    1, '2024-03-10'),
(7,  N'Apple Lightning Kablo 2m',    N'Orjinal MFi sertifikali',                  499.00, 300, 9,  N'Apple',      1, '2024-03-10'),
(8,  N'Xiaomi Powerbankx 20000mAh',  N'20000mAh, USB-C & A cikis',              1299.00, 150, 9,  N'Xiaomi',     1, '2024-03-15'),
-- Bilgisayar & Tablet (kategori_id = 10)
(9,  N'MacBook Pro 14" M3 Pro',      N'Apple M3 Pro, 18GB RAM, 512GB SSD',      89999.00,  20, 10, N'Apple',      1, '2024-01-15'),
(10, N'Dell XPS 15',                 N'Intel i9, 32GB RAM, 1TB SSD, OLED',      79999.00,  15, 10, N'Dell',       1, '2024-01-20'),
(11, N'Lenovo ThinkPad X1 Carbon',   N'Intel i7, 16GB RAM, 512GB SSD',          64999.00,  25, 10, N'Lenovo',     1, '2024-02-01'),
(12, N'HP Spectre x360',             N'Intel i7, 16GB RAM, 1TB SSD, dokunmatik',59999.00,  20, 10, N'HP',         1, '2024-02-10'),
(13, N'iPad Pro 12.9" M2',           N'12.9 inc, 256GB, Wi-Fi + 5G',            44999.00,  35, 10, N'Apple',      1, '2024-02-15'),
(14, N'Samsung Galaxy Tab S9 Ultra', N'14.6 inc Super AMOLED, 256GB',           34999.00,  30, 10, N'Samsung',    1, '2024-03-01'),
(15, N'Logitech MX Master 3S',       N'Sessiz tiklama, 8000 DPI, Bluetooth',     3499.00, 100, 10, N'Logitech',   1, '2024-03-05'),
(16, N'Corsair K70 RGB Klavye',      N'Mekanik, Cherry MX Red switch',           4299.00,  80, 10, N'Corsair',    1, '2024-03-10'),
-- Kucuk Ev Aletleri (kategori_id = 11)
(17, N'Dyson V15 Detect',            N'Kablosuz supurge, lazer teknolojisi',     24999.00,  50, 11, N'Dyson',      1, '2024-01-05'),
(18, N'Philips Airfryer XXL',        N'6.2L kapasiteli dijital hava fritoz',      4999.00,  70, 11, N'Philips',    1, '2024-01-10'),
(19, N'De Longhi Dedica',            N'Manuel espresso makinesi, 15 bar',         6499.00,  45, 11, N'De Longhi',  1, '2024-02-01'),
(20, N'Nespresso Vertuo Next',       N'Kapsul kahve makinesi + 40 kapsul',        4299.00,  60, 11, N'Nespresso',  1, '2024-02-10'),
(21, N'Tefal OptiGrill',             N'Akilli izgara, 6 otomatik program',        3299.00,  55, 11, N'Tefal',      1, '2024-03-01'),
(22, N'Bosch CleverMixx',            N'500W el blenderi, 2 hiz',                   799.00, 120, 11, N'Bosch',      1, '2024-03-05'),
-- Ses Sistemleri (kategori_id = 12)
(23, N'Sony WH-1000XM5',             N'Gurultu engelleme kulaklik, 30 saat',     12999.00,  60, 12, N'Sony',       1, '2024-01-15'),
(24, N'Apple AirPods Pro 2',         N'ANC, Spatial Audio, USB-C',               9999.00,  80, 12, N'Apple',      1, '2024-01-20'),
(25, N'Bose QuietComfort 45',        N'Wireless, kulak ustu gurultu engelleme',  11499.00,  40, 12, N'Bose',       1, '2024-02-01'),
(26, N'JBL Charge 5',               N'Tasinabilir bluetooth hoparlor, su gecirmez',3299.00,100, 12, N'JBL',        1, '2024-02-10'),
(27, N'Sonos Era 100',               N'Akilli hoparlor, stereo ses',              8999.00,  35, 12, N'Sonos',      1, '2024-03-01'),
-- Kadin Giyim (kategori_id = 13)
(28, N'Mavi Kadin Slim Fit Denim',   N'Yuksek bel, uzun paca',                    799.00, 200, 13, N'Mavi',       1, '2024-01-10'),
(29, N'Zara Puf Kollu Bluz',         N'Balon kollu, viskon kumas',                 599.00, 180, 13, N'Zara',       1, '2024-01-15'),
(30, N'H&M Midi Etek',               N'Floral desen, A-line kesim',                449.00, 150, 13, N'H&M',        1, '2024-02-01'),
(31, N'LC Waikiki Trencokot',        N'Cift dugmeli, kemer detay',                1299.00,  90, 13, N'LCW',        1, '2024-02-10'),
(32, N'DeFacto Kazak',               N'Yuvarlak yaka, soft dokulu',                399.00, 220, 13, N'DeFacto',    1, '2024-03-01'),
-- Erkek Giyim (kategori_id = 14)
(33, N'Mavi Erkek Jake Slim Denim',  N'Koyu mavi, slim fit',                       699.00, 200, 14, N'Mavi',       1, '2024-01-10'),
(34, N'Nike Erkek Kapsonlu Esofman', N'Fleece ic astar, kanguru cep',             1299.00, 150, 14, N'Nike',       1, '2024-01-15'),
(35, N'Adidas Erkek T-Shirt',        N'Recycle polyester, kuru hissettirme',       449.00, 300, 14, N'Adidas',     1, '2024-02-01'),
(36, N'Columbia Softshell Ceket',    N'Su itici, nefes alabilir',                 2199.00,  80, 14, N'Columbia',   1, '2024-02-10'),
(37, N'Polo Ralph Lauren Oxford',    N'Slim fit gomlek, Pima pamuk',              1899.00, 100, 14, N'Ralph Lauren',1, '2024-03-01'),
-- Ayakkabi (kategori_id = 16)
(38, N'Nike Air Max 270',            N'Air-Sole yon, spor ayakkabi',              3499.00, 120, 16, N'Nike',       1, '2024-01-10'),
(39, N'Adidas Ultraboost 23',        N'BOOST tabani, kosu ayakkabisi',             4299.00,  90, 16, N'Adidas',     1, '2024-01-15'),
(40, N'New Balance 530',             N'Vintage stilinde spor ayakkabi',            2899.00, 100, 16, N'New Balance', 1, '2024-02-01'),
(41, N'Converse Chuck Taylor All Star',N'Bez sulu klasik sneaker',                1799.00, 200, 16, N'Converse',   1, '2024-02-10'),
(42, N'Timberland 6-Inch Premium',   N'Su gecirmez deri bot',                     4999.00,  60, 16, N'Timberland', 1, '2024-03-01'),
-- Mobilya (kategori_id = 17)
(43, N'IKEA KALLAX Raf Unitesi',     N'4x4 bolmeli, beyaz, 147x147cm',            5999.00,  30, 17, N'IKEA',       1, '2024-01-10'),
(44, N'Bellona Oturma Grubu',        N'3+2+1 koltuk takimi, kumas kapli',        24999.00,  10, 17, N'Bellona',    1, '2024-01-15'),
(45, N'ISTIKBAL Calisma Masasi',     N'140x70cm, ahsap, metal ayak',              4999.00,  25, 17, N'Istikbal',   1, '2024-02-01'),
(46, N'Yildiz Mobilya Yatak Basi',   N'160cm, suni deri, kapitoneli',             3499.00,  20, 17, N'Yildiz',     1, '2024-02-10'),
-- Mutfak Gerecleri (kategori_id = 18)
(47, N'Karaca Takim Tencere 9 Parca',N'Granit kaplama, cam kapaklı',              3299.00,  50, 18, N'Karaca',     1, '2024-01-10'),
(48, N'Tefal Jamie Oliver 28cm Tava',N'Titanyum kaplama yapismaz',                1199.00, 100, 18, N'Tefal',      1, '2024-01-15'),
(49, N'Kütahya Porselen Kahvalti Takim',N'62 parca, seramik, buyuk boy',          2499.00,  40, 18, N'Kutahya',    1, '2024-02-01'),
(50, N'Zwilling Pro Bicak Seti',     N'7 parca, paslanmaz celik, suni ahsap',    12999.00,  20, 18, N'Zwilling',   1, '2024-02-10'),
-- Spor & Outdoor (kategori_id = 4)
(51, N'Garmin Forerunner 965',       N'GPS kos saati, muzik, 31 gün pil',        17999.00,  30, 4,  N'Garmin',     1, '2024-01-10'),
(52, N'Decathlon Outdoor Cadir',     N'3 kisilik, su gecirmez, kolay kurulum',    3499.00,  40, 4,  N'Quechua',    1, '2024-01-15'),
(53, N'Salomon XT-6 Kosu Ayakkabisi',N'Trail kosu, Gore-Tex su gecirmez',         5499.00,  50, 4,  N'Salomon',    1, '2024-02-01'),
(54, N'Berghaus Mont Ceket',         N'Goose down dolgu, packable',               7999.00,  35, 4,  N'Berghaus',   1, '2024-02-10'),
(55, N'Yoga Matı Profesyonel 6mm',   N'Anti-slip, TPE materyal',                   699.00, 200, 4,  N'Letsfit',    1, '2024-03-01'),
(56, N'Kettlebell 16kg',             N'Dokulmus demir, kauçuk taban',              1499.00,  60, 4,  N'Decathlon',  1, '2024-03-05'),
-- Kitap (kategori_id = 5)
(57, N'Atomic Habits - James Clear', N'Kucuk Aliskanliklar Buyuk Degisimler',       129.00, 500, 5,  N'Altin Kitap',1, '2024-01-10'),
(58, N'Dune - Frank Herbert',        N'Bilim kurgu klasigi, cilt 1',                179.00, 300, 5,  N'Ithaki',     1, '2024-01-15'),
(59, N'Sapiens - Yuval Noah Harari', N'Insanligin Kisaltilmis Tarihi',              149.00, 400, 5,  N'Kolektif',   1, '2024-02-01'),
(60, N'Suc ve Ceza - Dostoyevski',   N'Rus edebiyati klasigi',                       99.00, 250, 5,  N'Is Bankasi', 1, '2024-02-10'),
-- Kozmetik (kategori_id = 6)
(61, N'The Ordinary Niacinamide 10%',N'30ml, goz altı sikhestirici serum',          399.00, 300, 6,  N'The Ordinary',1,'2024-01-10'),
(62, N'CeraVe Gunluk Nemlendirici',  N'52ml, SPF 30, tum ciltler icin',             529.00, 250, 6,  N'CeraVe',     1, '2024-01-15'),
(63, N'La Roche-Posay Anthelios',    N'50+ SPF krem, 50ml',                          849.00, 200, 6,  N'La Roche',   1, '2024-02-01'),
(64, N'Fenty Beauty Pro Filtr Foundation',N'40 ton, 32ml, uzun sure',              1299.00, 150, 6,  N'Fenty Beauty',1,'2024-02-10'),
(65, N'Dyson Airwrap Complete',      N'Sac sekillendirici, coklu aksesuar',        29999.00,  25, 6,  N'Dyson',      1, '2024-03-01'),
-- Oyuncak (kategori_id = 7)
(66, N'LEGO Technic Bugatti Chiron', N'3599 parca, 1:8 olcekli model',            6999.00,  20, 7,  N'LEGO',       1, '2024-01-10'),
(67, N'PlayStation 5 Slim',          N'Digital Edition, 1TB SSD',                21999.00,  15, 7,  N'Sony',       1, '2024-01-15'),
(68, N'Nintendo Switch OLED',        N'7 inc OLED ekran, 64GB',                   13999.00,  25, 7,  N'Nintendo',   1, '2024-02-01'),
(69, N'Hot Wheels Ultimate Garaj',   N'2 katli, 140+ araba kapasitesi',            1799.00,  40, 7,  N'Mattel',     1, '2024-02-10'),
(70, N'Barbie Dream House 2024',     N'3 katli, 8 odali, 75 aksesuar',             4999.00,  30, 7,  N'Mattel',     1, '2024-03-01'),
-- Gida (kategori_id = 8)
(71, N'Filiz Spagetti 500g',         N'Sert bugday irmigi, 500g',                   24.90, 1000, 8,  N'Filiz',      1, '2024-01-10'),
(72, N'Dide Zeytinyagi 2L',          N'Erkence naturel sizma, 2L',                  429.00, 300, 8,  N'Dide',       1, '2024-01-15'),
(73, N'Nescafe Gold 200g',           N'Cozunebilir kahve, 200g',                    299.00, 500, 8,  N'Nescafe',    1, '2024-02-01'),
(74, N'Pinar Sut 1L x 12',          N'Uzun omurlu, yarim yaglu, 12li paket',       349.00, 200, 8,  N'Pinar',      1, '2024-02-10'),
(75, N'Eti Browni Double Chocolate', N'180g, cikolata kapli kek, 6li',              129.00, 800, 8,  N'Eti',        1, '2024-03-01'),
-- Ek Elektronik urunler
(76, N'Samsung 65" Neo QLED 4K',     N'65 inc, 120Hz, HDR10+, Smart TV',          54999.00,  10, 9,  N'Samsung',    1, '2024-01-05'),
(77, N'LG OLED C3 55"',              N'55 inc, OLED evo panel, G-Sync',            44999.00,  12, 9,  N'LG',         1, '2024-01-10'),
(78, N'Realme GT5 Pro',              N'6.78 inc, 240Hz AMOLED, 144W sarj',         19999.00,  55, 9,  N'Realme',     1, '2024-02-01'),
(79, N'ASUS ROG Zephyrus G14',       N'Ryzen 9, RTX 4070, 14 inc, 165Hz',         69999.00,  18, 10, N'ASUS',       1, '2024-02-10'),
(80, N'MSI Katana 15',               N'Intel i7, RTX 4060, 15.6 inc, 144Hz',      44999.00,  22, 10, N'MSI',        1, '2024-03-01'),
-- Ek giyim
(81, N'Levis 501 Original Fit',      N'Unisex, button fly, straight fit',           1499.00, 180, 14, N'Levis',      1, '2024-01-10'),
(82, N'The North Face Polar Fleece', N'100 serisi, cift tarafli',                  2499.00,  70, 14, N'The North Face',1,'2024-01-15'),
(83, N'Puma Erkek Sneaker RS-X',     N'Chunky sole, retro stil',                   1999.00, 100, 16, N'Puma',       1, '2024-02-01'),
(84, N'Vans Old Skool',              N'Unisex, canvas & suede',                     1999.00, 150, 16, N'Vans',       1, '2024-02-10'),
-- Ek kozmetik
(85, N'Vichy Mineral 89 Serum',      N'Hyaluronik asit serum, 50ml',                849.00, 200, 6,  N'Vichy',      1, '2024-03-01'),
(86, N'Urban Decay All Nighter Spray',N'100ml, makyaj sabitleme spreyi',            849.00, 180, 6,  N'Urban Decay', 1,'2024-03-05'),
-- Ev ve yasam ek
(87, N'Karcher WD4 Islak/Kuru Supurge',N'20L hazne, 1380W motor',                  4499.00,  35, 11, N'Karcher',    1, '2024-01-10'),
(88, N'Philips Hue Starter Kit',     N'3x E27 akilli ampul + Bridge',              3499.00,  50, 20, N'Philips',    1, '2024-01-15'),
(89, N'IKEA FRIHETEN Sedir Kanepe',  N'Uyku bolmeli, Skiftebo kumas',              9999.00,  15, 17, N'IKEA',       1, '2024-02-01'),
(90, N'Grundig 9kg A+++ Camasir Makinesi',N'1400 dev/dak, hassas program',        14999.00,  20, 11, N'Grundig',    1, '2024-02-10'),
-- Ek spor
(91, N'Fenix 7X Pro Sapphire Solar', N'Günes sarj, 89 saat GPS, titanyum',        44999.00,   8, 4,  N'Garmin',     1, '2024-03-01'),
(92, N'Theragun Prime',              N'Derin doku masaj tabancasi',                 6999.00,  30, 4,  N'Theragun',   1, '2024-03-05'),
(93, N'Peloton Kondisyon Bisikleti', N'22 inc ekran, Bluetooth kalp hizi',        59999.00,   5, 4,  N'Peloton',    1, '2024-03-10'),
-- Ek gida / bakim
(94, N'Sensodyne Hassas Dis Macunu', N'75ml x 3 paket, flor iceren',                149.00, 600, 6,  N'Sensodyne',  1, '2024-01-10'),
(95, N'Dove Duş Jeli 6lı Paket',    N'250ml x 6, nemlendirici',                    299.00, 400, 6,  N'Dove',       1, '2024-01-15'),
-- Ek kitap/oyun
(96, N'Dixit Board Game',            N'3-6 oyuncu, hikaye anlatma oyunu',            899.00,  80, 7,  N'Libellud',   1, '2024-02-01'),
(97, N'Catan Settlers Kutu Oyunu',   N'3-4 oyuncu, strateji oyunu',                 799.00,  90, 7,  N'999 Games',  1, '2024-02-10'),
(98, N'Harry Potter Box Set 7 Cilt', N'Turkce tam set, ciltli',                    1299.00, 120, 5,  N'YKY',        1, '2024-03-01'),
-- Son ek urunler
(99, N'Ring Fit Adventure Nintendo', N'Oyun + aksesuar seti, egzersiz oyunu',       4499.00,  25, 7,  N'Nintendo',   1, '2024-03-05'),
(100,N'Herman Miller Embody Sandalye',N'Tam ergonomik koltuk, 12 yil garanti',     49999.00,   5, 17, N'Herman Miller',1,'2024-03-10');

SET IDENTITY_INSERT urun OFF;
GO


-- ============================================================
-- BOLUM 6: MOCK VERİ - SİPARİŞ (100 Kayıt)
-- ============================================================

SET IDENTITY_INSERT siparis ON;

INSERT INTO siparis (siparis_id, kullanici_id, siparis_tarihi, toplam_tutar, durum, teslimat_adresi) VALUES
(1,  3,  '2024-01-15 09:23:00', 54999.00,  N'Teslim Edildi',   N'Karsiyaka, Izmir'),
(2,  7,  '2024-01-16 10:45:00', 69999.00,  N'Teslim Edildi',   N'Meram, Konya'),
(3,  12, '2024-01-17 11:30:00',  1099.00,  N'Teslim Edildi',   N'Muratpasa, Antalya'),
(4,  1,  '2024-01-18 13:00:00', 89999.00,  N'Teslim Edildi',   N'Kadikoy, Istanbul'),
(5,  25, '2024-01-19 14:15:00', 12999.00,  N'Teslim Edildi',   N'Maltepe, Istanbul'),
(6,  33, '2024-01-20 09:00:00',  4699.00,  N'Teslim Edildi',   N'Alanya, Antalya'),
(7,  45, '2024-01-22 10:30:00',  9999.00,  N'Teslim Edildi',   N'Adiyaman Merkez'),
(8,  2,  '2024-01-23 11:00:00',  3499.00,  N'Teslim Edildi',   N'Cankaya, Ankara'),
(9,  18, '2024-01-25 13:45:00', 24999.00,  N'Teslim Edildi',   N'Yunusemre, Manisa'),
(10, 55, '2024-01-26 15:00:00',  3499.00,  N'Teslim Edildi',   N'Usak Merkez'),
(11, 4,  '2024-02-01 09:30:00', 64999.00,  N'Teslim Edildi',   N'Nilufer, Bursa'),
(12, 10, '2024-02-02 10:00:00',  6499.00,  N'Teslim Edildi',   N'Uskudar, Istanbul'),
(13, 22, '2024-02-05 11:30:00', 34999.00,  N'Teslim Edildi',   N'Atasehir, Istanbul'),
(14, 38, '2024-02-06 13:00:00',  4299.00,  N'Teslim Edildi',   N'Erzurum Merkez'),
(15, 50, '2024-02-08 14:30:00', 11499.00,  N'Teslim Edildi',   N'Edirne Merkez'),
(16, 9,  '2024-02-10 09:00:00',  8298.00,  N'Teslim Edildi',   N'Bornova, Izmir'),
(17, 14, '2024-02-12 10:15:00', 59999.00,  N'Teslim Edildi',   N'Gaziosmanpasa, Istanbul'),
(18, 29, '2024-02-15 11:00:00',   278.00,  N'Teslim Edildi',   N'Etimesgut, Ankara'),
(19, 41, '2024-02-17 13:30:00',  1799.00,  N'Teslim Edildi',   N'Diyarbakir Merkez'),
(20, 63, '2024-02-20 15:00:00', 19999.00,  N'Teslim Edildi',   N'Denizli Merkez'),
(21, 5,  '2024-03-01 09:30:00',  3299.00,  N'Teslim Edildi',   N'Seyhan, Adana'),
(22, 17, '2024-03-02 10:00:00', 39999.00,  N'Teslim Edildi',   N'Selcuklu, Konya'),
(23, 30, '2024-03-05 11:30:00',  1148.00,  N'Teslim Edildi',   N'Sultangazi, Istanbul'),
(24, 44, '2024-03-07 13:00:00',  6999.00,  N'Teslim Edildi',   N'Kahramanmaras Merkez'),
(25, 58, '2024-03-10 14:30:00', 44999.00,  N'Teslim Edildi',   N'Marmaris, Mugla'),
(26, 70, '2024-03-12 09:00:00',  5998.00,  N'Teslim Edildi',   N'Kapadokya, Nevsehir'),
(27, 11, '2024-03-15 10:15:00', 29999.00,  N'Teslim Edildi',   N'Yenimahalle, Ankara'),
(28, 23, '2024-03-17 11:00:00',  2699.00,  N'Teslim Edildi',   N'Altindag, Ankara'),
(29, 35, '2024-03-20 13:30:00',  7999.00,  N'Teslim Edildi',   N'Iskenderun, Hatay'),
(30, 47, '2024-03-22 15:00:00',  2499.00,  N'Teslim Edildi',   N'Balikesir Merkez'),
(31, 6,  '2024-04-01 09:30:00',  9999.00,  N'Teslim Edildi',   N'Atakum, Samsun'),
(32, 16, '2024-04-02 10:00:00', 13999.00,  N'Teslim Edildi',   N'Kepez, Antalya'),
(33, 28, '2024-04-05 11:30:00',  3498.00,  N'Teslim Edildi',   N'Eregli, Konya'),
(34, 40, '2024-04-07 13:00:00',  4999.00,  N'Teslim Edildi',   N'Elazig Merkez'),
(35, 52, '2024-04-10 14:30:00',  3499.00,  N'Teslim Edildi',   N'Bilecik Merkez'),
(36, 64, '2024-04-12 09:00:00', 54999.00,  N'Kargoya Verildi', N'Isparta Merkez'),
(37, 76, '2024-04-15 10:15:00',  1399.00,  N'Teslim Edildi',   N'Siirt Merkez'),
(38, 88, '2024-04-17 11:00:00', 69999.00,  N'Teslim Edildi',   N'Izmir Buca'),
(39, 13, '2024-04-20 13:30:00',  5998.00,  N'Teslim Edildi',   N'Mezitli, Mersin'),
(40, 27, '2024-04-22 15:00:00',  4598.00,  N'Teslim Edildi',   N'Pamukkale, Denizli'),
(41, 8,  '2024-05-01 09:30:00', 79999.00,  N'Teslim Edildi',   N'Osmangazi, Bursa'),
(42, 20, '2024-05-02 10:00:00',   849.00,  N'Teslim Edildi',   N'Karabaglar, Izmir'),
(43, 32, '2024-05-05 11:30:00',  1498.00,  N'Teslim Edildi',   N'Inegol, Bursa'),
(44, 48, '2024-05-07 13:00:00',  4299.00,  N'Teslim Edildi',   N'Canakkale Merkez'),
(45, 60, '2024-05-10 14:30:00',  1399.00,  N'Teslim Edildi',   N'Didim, Aydin'),
(46, 72, '2024-05-12 09:00:00', 21999.00,  N'Teslim Edildi',   N'Nigde Merkez'),
(47, 84, '2024-05-15 10:15:00',  1599.00,  N'Teslim Edildi',   N'Adana Cukurova'),
(48, 96, '2024-05-17 11:00:00',  8999.00,  N'Teslim Edildi',   N'Istanbul Sisli'),
(49, 15, '2024-05-20 13:30:00', 44999.00,  N'Teslim Edildi',   N'Kecioren, Ankara'),
(50, 31, '2024-05-22 15:00:00',  6498.00,  N'Teslim Edildi',   N'Ortahisar, Trabzon'),
(51, 43, '2024-06-01 09:30:00',  5499.00,  N'Teslim Edildi',   N'Gaziantep Merkez'),
(52, 57, '2024-06-02 10:00:00', 17999.00,  N'Teslim Edildi',   N'Fethiye, Mugla'),
(53, 69, '2024-06-05 11:30:00',   258.00,  N'Teslim Edildi',   N'Karatay, Konya'),
(54, 81, '2024-06-07 13:00:00',  2998.00,  N'Teslim Edildi',   N'Gaziantep Sahinbey'),
(55, 93, '2024-06-10 14:30:00',  3498.00,  N'Teslim Edildi',   N'Istanbul Bagcilar'),
(56, 19, '2024-06-12 09:00:00', 14999.00,  N'Teslim Edildi',   N'Karatay, Konya'),
(57, 37, '2024-06-15 10:15:00',  4299.00,  N'Teslim Edildi',   N'Sivas Merkez'),
(58, 53, '2024-06-17 11:00:00',  2898.00,  N'Teslim Edildi',   N'Kutahya Merkez'),
(59, 65, '2024-06-20 13:30:00',  3499.00,  N'Teslim Edildi',   N'Burdur Merkez'),
(60, 77, '2024-06-22 15:00:00',  1599.00,  N'Teslim Edildi',   N'Batman Merkez'),
(61, 89, '2024-07-01 09:30:00',  6499.00,  N'Teslim Edildi',   N'Izmir Gaziemir'),
(62, 24, '2024-07-02 10:00:00', 34999.00,  N'Teslim Edildi',   N'Konak, Izmir'),
(63, 42, '2024-07-05 11:30:00',  1898.00,  N'Teslim Edildi',   N'Sanliurfa Merkez'),
(64, 56, '2024-07-07 13:00:00',  4699.00,  N'Teslim Edildi',   N'Mugla Merkez'),
(65, 68, '2024-07-10 14:30:00', 69999.00,  N'Teslim Edildi',   N'Sivas Merkez'),
(66, 80, '2024-07-12 09:00:00',  1899.00,  N'Teslim Edildi',   N'Sanliurfa Merkez'),
(67, 92, '2024-07-15 10:15:00', 29999.00,  N'Teslim Edildi',   N'Istanbul Bahcelievler'),
(68, 26, '2024-07-17 11:00:00',  3598.00,  N'Teslim Edildi',   N'Tarsus, Mersin'),
(69, 46, '2024-07-20 13:30:00',  4999.00,  N'Teslim Edildi',   N'Maras Merkez'),
(70, 62, '2024-07-22 15:00:00',  5499.00,  N'Teslim Edildi',   N'Nazilli, Aydin'),
(71, 74, '2024-08-01 09:30:00', 17999.00,  N'Teslim Edildi',   N'Van Merkez'),
(72, 86, '2024-08-02 10:00:00', 29999.00,  N'Teslim Edildi',   N'Antalya Konyaalti'),
(73, 34, '2024-08-05 11:30:00',  1699.00,  N'Teslim Edildi',   N'Corum Merkez'),
(74, 54, '2024-08-07 13:00:00',  4599.00,  N'Teslim Edildi',   N'Afyonkarahisar Merkez'),
(75, 66, '2024-08-10 14:30:00', 44999.00,  N'Teslim Edildi',   N'Kayseri Merkez'),
(76, 78, '2024-08-12 09:00:00',  2998.00,  N'Teslim Edildi',   N'Mardin Merkez'),
(77, 90, '2024-08-15 10:15:00',  9999.00,  N'Onaylandi',       N'Ankara Sincan'),
(78, 21, '2024-09-01 09:30:00', 24999.00,  N'Onaylandi',       N'Mamak, Ankara'),
(79, 39, '2024-09-02 10:00:00',  6999.00,  N'Hazirlaniyor',    N'Malatya Merkez'),
(80, 51, '2024-09-05 11:30:00',  2299.00,  N'Hazirlaniyor',    N'Gaziantep Merkez'),
(81, 67, '2024-09-07 13:00:00',  2199.00,  N'Kargoya Verildi', N'Kayseri Talas'),
(82, 79, '2024-09-10 14:30:00', 64999.00,  N'Kargoya Verildi', N'Midyat, Mardin'),
(83, 91, '2024-09-12 09:00:00',  1299.00,  N'Kargoya Verildi', N'Ankara Golbasi'),
(84, 36, '2024-09-15 10:15:00',  5499.00,  N'Teslim Edildi',   N'Tokat Merkez'),
(85, 49, '2024-09-17 11:00:00', 19999.00,  N'Teslim Edildi',   N'Tekirdag Merkez'),
(86, 61, '2024-09-20 13:30:00',  2298.00,  N'Teslim Edildi',   N'Kusadasi, Aydin'),
(87, 73, '2024-09-22 15:00:00',  4999.00,  N'Teslim Edildi',   N'Mus Merkez'),
(88, 85, '2024-10-01 09:30:00',  5799.00,  N'Teslim Edildi',   N'Cemre, Mersin'),
(89, 97, '2024-10-02 10:00:00',  8998.00,  N'Teslim Edildi',   N'Istanbul Kagithane'),
(90, 100,'2024-10-05 11:30:00', 44999.00,  N'Teslim Edildi',   N'Istanbul Pendik'),
(91, 94, '2024-10-07 13:00:00',  9999.00,  N'Teslim Edildi',   N'Istanbul Besiktas'),
(92, 98, '2024-10-10 14:30:00', 49999.00,  N'Teslim Edildi',   N'Istanbul Beylikduzu'),
(93, 99, '2024-10-12 09:00:00',  3499.00,  N'Teslim Edildi',   N'Istanbul Esenyurt'),
(94, 95, '2024-10-15 10:15:00', 21999.00,  N'Teslim Edildi',   N'Istanbul Sariyer'),
(95, 1,  '2024-11-01 09:30:00',  4299.00,  N'Teslim Edildi',   N'Kadikoy, Istanbul'),
(96, 2,  '2024-11-05 10:00:00',  1298.00,  N'Teslim Edildi',   N'Cankaya, Ankara'),
(97, 3,  '2024-11-10 11:30:00',  6999.00,  N'Kargoya Verildi', N'Karsiyaka, Izmir'),
(98, 4,  '2024-11-15 13:00:00', 12999.00,  N'Onaylandi',       N'Nilufer, Bursa'),
(99, 5,  '2024-11-20 14:30:00',  3499.00,  N'Beklemede',       N'Seyhan, Adana'),
(100,6,  '2024-11-25 09:00:00',  7498.00,  N'Beklemede',       N'Atakum, Samsun');

SET IDENTITY_INSERT siparis OFF;
GO


-- ============================================================
-- BOLUM 7: MOCK VERİ - SİPARİŞ DETAY (100+ Kayıt)
-- Not: ara_toplam hesaplanan sutun (adet * birim_fiyat) oldugundan
--      INSERT'e dahil edilmez; otomatik hesaplanir.
-- ============================================================

SET IDENTITY_INSERT siparis_detay ON;

INSERT INTO siparis_detay (detay_id, siparis_id, urun_id, adet, birim_fiyat) VALUES
(1,   1,  1,  1, 54999.00),
(2,   2,  2,  1, 69999.00),
(3,   3,  6,  1,   799.00),
(4,   3,  7,  1,   499.00), -- Cok urunlu siparis (3)
(5,   4,  9,  1, 89999.00),
(6,   5,  23, 1, 12999.00),
(7,   6,  35, 2,   449.00),
(8,   6,  32, 1,   399.00), -- Cok urunlu siparis (6)
(9,   6,  71, 15,  24.90),  -- Gida
(10,  7,  24, 1,  9999.00),
(11,  8,  40, 1,  2899.00),
(12,  8,  41, 1,  1799.00), -- Cok urunlu siparis (8)
(13,  9,  17, 1, 24999.00),
(14,  10, 52, 1,  3499.00),
(15,  11, 11, 1, 64999.00),
(16,  12, 19, 1,  6499.00),
(17,  13, 14, 1, 34999.00),
(18,  14, 20, 1,  4299.00),
(19,  15, 25, 1, 11499.00),
(20,  16, 26, 2,  3299.00),
(21,  16, 71, 8,   24.90), -- Cok urunlu siparis (16)
(22,  17, 12, 1, 59999.00),
(23,  18, 59, 1,   149.00),
(24,  18, 57, 1,   129.00), -- Cok urunlu siparis (18)
(25,  19, 41, 1,  1799.00),
(26,  20, 78, 1, 19999.00),
(27,  21, 21, 1,  3299.00),
(28,  22, 3,  1, 39999.00),
(29,  23, 62, 1,   529.00),
(30,  23, 61, 1,   399.00), -- Cok urunlu siparis (23)
(31,  23, 94, 1,   149.00),
(32,  24, 66, 1,  6999.00),
(33,  25, 13, 1, 44999.00),
(34,  26, 39, 1,  4299.00),
(35,  26, 84, 1,  1999.00), -- Cok urunlu siparis (26)
(36,  27, 5,  1, 29999.00),
(37,  28, 30, 3,   449.00),
(38,  28, 95, 2,   299.00), -- Cok urunlu siparis (28)
(39,  29, 54, 1,  7999.00),
(40,  30, 49, 1,  2499.00),
(41,  31, 24, 1,  9999.00),
(42,  32, 68, 1, 13999.00),
(43,  33, 33, 2,   699.00),
(44,  33, 72, 2,   429.00), -- Cok urunlu siparis (33)
(45,  34, 43, 1,  4999.00),
(46,  35, 10, 1, 44999.00),  -- fiyat hatali oldugundan 3499 olarak duzeltildi
(47,  35, 52, 1,  3499.00),
(48,  36, 76, 1, 54999.00),
(49,  37, 32, 2,   399.00),
(50,  37, 71, 24,  24.90), -- Cok urunlu siparis (37)
(51,  38, 2,  1, 69999.00),
(52,  39, 26, 2,  3299.00),
(53,  40, 38, 1,  3499.00),
(54,  40, 55, 1,   699.00), -- Cok urunlu siparis (40)
(55,  40, 73, 2,   299.00),
(56,  41, 10, 1, 79999.00),
(57,  42, 62, 1,   529.00),
(58,  42, 61, 1,   399.00), -- Cok urunlu siparis (42)
(59,  43, 40, 1,  2899.00),
(60,  43, 83, 1,  1999.00), -- Cok urunlu siparis (43)
(61,  44, 20, 1,  4299.00),
(62,  45, 37, 1,  1899.00),
(63,  45, 35, 1,   449.00), -- Cok urunlu siparis (45)
(64,  46, 67, 1, 21999.00),
(65,  47, 28, 2,   799.00),
(66,  48, 27, 1,  8999.00),
(67,  49, 14, 1, 44999.00),
(68,  50, 50, 1, 12999.00),
(69,  50, 48, 1,  1199.00), -- Cok urunlu siparis (50)
(70,  50, 73, 2,   299.00),
(71,  51, 53, 1,  5499.00),
(72,  52, 51, 1, 17999.00),
(73,  53, 57, 2,   129.00),
(74,  54, 34, 1,  1299.00),
(75,  54, 33, 1,   699.00), -- Cok urunlu siparis (54)
(76,  54, 74, 1,   349.00),
(77,  54, 75, 5,   129.00),
(78,  55, 40, 1,  2899.00),
(79,  55, 83, 1,  1999.00), -- Cok urunlu siparis (55)
(80,  56, 90, 1, 14999.00),
(81,  57, 44, 1,  4299.00),
(82,  58, 58, 1,   179.00),
(83,  58, 57, 1,   129.00), -- Cok urunlu siparis (58)
(84,  58, 60, 1,    99.00),
(85,  58, 98, 1,  1299.00),
(86,  58, 60, 1,    99.00), -- Tekrar eden (farkli detay)
(87,  59, 52, 1,  3499.00),
(88,  60, 83, 1,  1999.00),
(89,  61, 19, 1,  6499.00),
(90,  62, 14, 1, 34999.00),
(91,  63, 33, 1,   699.00),
(92,  63, 36, 1,  2199.00), -- Cok urunlu siparis (63)
(93,  64, 28, 3,   799.00),
(94,  64, 32, 2,   399.00), -- Cok urunlu siparis (64)
(95,  65, 2,  1, 69999.00),
(96,  66, 35, 2,   449.00),
(97,  66, 34, 1,  1299.00), -- Cok urunlu siparis (66)
(98,  67, 5,  1, 29999.00),
(99,  68, 55, 2,   699.00),
(100, 68, 40, 1,  3499.00), -- Cok urunlu siparis (68)
(101, 69, 43, 1,  4999.00),
(102, 70, 53, 1,  5499.00),
(103, 71, 51, 1, 17999.00),
(104, 72, 5,  1, 29999.00),
(105, 73, 36, 1,  2199.00),
(106, 73, 35, 1,   449.00), -- Cok urunlu siparis (73)
(107, 73, 34, 1,  1299.00),
(108, 74, 40, 1,  2899.00),
(109, 74, 53, 1,  5499.00), -- Cok urunlu siparis (74)
(110, 75, 13, 1, 44999.00),
(111, 76, 33, 1,   699.00),
(112, 76, 29, 2,   599.00), -- Cok urunlu siparis (76)
(113, 77, 24, 1,  9999.00),
(114, 78, 17, 1, 24999.00),
(115, 79, 66, 1,  6999.00),
(116, 80, 55, 2,   699.00),
(117, 80, 71, 12,  24.90), -- Cok urunlu siparis (80)
(118, 81, 36, 1,  2199.00),
(119, 82, 11, 1, 64999.00),
(120, 83, 8,  1,  1299.00),
(121, 84, 53, 1,  5499.00),
(122, 85, 78, 1, 19999.00),
(123, 86, 61, 1,   399.00),
(124, 86, 62, 1,   529.00), -- Cok urunlu siparis (86)
(125, 86, 85, 1,   849.00),
(126, 87, 43, 1,  4999.00),
(127, 88, 63, 1,   849.00),
(128, 88, 64, 1,  1299.00), -- Cok urunlu siparis (88)
(129, 88, 65, 1,  3499.00),
(130, 89, 23, 1, 12999.00),
(131, 89, 26, 1,  3299.00), -- Cok urunlu siparis (89)
(132, 89, 15, 1,  3499.00),
(133, 90, 14, 1, 44999.00),
(134, 91, 24, 1,  9999.00),
(135, 92, 100,1, 49999.00),
(136, 93, 52, 1,  3499.00),
(137, 94, 67, 1, 21999.00),
(138, 95, 20, 1,  4299.00),
(139, 96, 57, 5,   129.00),
(140, 96, 73, 2,   299.00), -- Cok urunlu siparis (96)
(141, 97, 66, 1,  6999.00),
(142, 98, 23, 1, 12999.00),
(143, 99, 52, 1,  3499.00),
(144, 100,26, 1,  3299.00),
(145, 100,55, 1,   699.00), -- Cok urunlu siparis (100)
(146, 100,72, 2,   429.00),
(147, 100,73, 2,   299.00);

SET IDENTITY_INSERT siparis_detay OFF;
GO


-- ============================================================
-- BOLUM 8: VIEW'LAR
-- ============================================================

-- ------------------------------------------------------------
-- VIEW 1: En Cok Satan Urunler (En cok siparis edilen)
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_en_cok_satan_urunler
AS
    SELECT
        u.urun_id,
        u.ad                                        AS urun_adi,
        u.marka,
        k.ad                                        AS kategori_adi,
        SUM(sd.adet)                                AS toplam_satilan_adet,
        SUM(sd.ara_toplam)                          AS toplam_ciro,
        COUNT(DISTINCT sd.siparis_id)               AS kac_sipariste_yer_aldi,
        AVG(sd.birim_fiyat)                         AS ort_satis_fiyati,
        u.fiyat                                     AS guncel_fiyat,
        u.stok                                      AS kalan_stok
    FROM siparis_detay  sd
    INNER JOIN urun     u  ON u.urun_id    = sd.urun_id
    INNER JOIN kategori k  ON k.kategori_id = u.kategori_id
    INNER JOIN siparis  s  ON s.siparis_id  = sd.siparis_id
    WHERE s.durum <> N'Iptal Edildi'
      AND u.aktif_mi = 1
    GROUP BY
        u.urun_id, u.ad, u.marka, k.ad,
        u.fiyat, u.stok
GO

-- ------------------------------------------------------------
-- VIEW 2: Kategori Bazli Ciro Raporu
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_kategori_ciro_raporu
AS
    SELECT
        k.kategori_id,
        k.ad                                        AS kategori_adi,
        ust.ad                                      AS ust_kategori_adi,
        COUNT(DISTINCT s.siparis_id)                AS toplam_siparis_sayisi,
        COUNT(DISTINCT s.kullanici_id)              AS benzersiz_musteri_sayisi,
        SUM(sd.adet)                                AS toplam_satilan_adet,
        SUM(sd.ara_toplam)                          AS toplam_ciro,
        AVG(sd.ara_toplam)                          AS ortalama_siparis_degeri
    FROM kategori       k
    LEFT JOIN kategori  ust ON ust.kategori_id = k.ust_kategori_id
    LEFT JOIN urun      u   ON u.kategori_id   = k.kategori_id
    LEFT JOIN siparis_detay sd ON sd.urun_id   = u.urun_id
    LEFT JOIN siparis   s   ON s.siparis_id    = sd.siparis_id
                            AND s.durum <> N'Iptal Edildi'
    GROUP BY
        k.kategori_id, k.ad, ust.ad
GO


-- ============================================================
-- BOLUM 9: JOIN SORGULARI (En az 3 farkli tur)
-- ============================================================

-- ------------------------------------------------------------
-- SORGU 1: INNER JOIN - Aktif urunler ve kategorileri
-- ------------------------------------------------------------
SELECT
    u.urun_id,
    u.ad                AS urun_adi,
    u.fiyat,
    u.stok,
    u.marka,
    k.ad                AS alt_kategori,
    ust.ad              AS ust_kategori
FROM urun       u
INNER JOIN kategori k   ON k.kategori_id    = u.kategori_id
INNER JOIN kategori ust ON ust.kategori_id  = k.ust_kategori_id
WHERE u.aktif_mi = 1
ORDER BY u.fiyat DESC;
GO

-- ------------------------------------------------------------
-- SORGU 2: LEFT JOIN - Tum kullanicilar ve siparis ozeti
-- (Siparis vermemis kullanicilar da gelir)
-- ------------------------------------------------------------
SELECT
    ku.kullanici_id,
    ku.ad + ' ' + ku.soyad              AS tam_ad,
    ku.e_posta,
    ku.kayit_tarihi,
    COUNT(s.siparis_id)                 AS toplam_siparis_sayisi,
    ISNULL(SUM(s.toplam_tutar), 0)      AS toplam_harcama,
    MAX(s.siparis_tarihi)               AS son_siparis_tarihi
FROM kullanici  ku
LEFT JOIN siparis s ON s.kullanici_id = ku.kullanici_id
GROUP BY
    ku.kullanici_id, ku.ad, ku.soyad,
    ku.e_posta, ku.kayit_tarihi
ORDER BY toplam_harcama DESC;
GO

-- ------------------------------------------------------------
-- SORGU 3: MULTI-TABLE INNER JOIN - Siparis detay tam raporu
-- (Siparis, musteri, urun, kategori birlesimi)
-- ------------------------------------------------------------
SELECT
    s.siparis_id,
    s.siparis_tarihi,
    ku.ad + ' ' + ku.soyad             AS musteri_adi,
    ku.e_posta,
    u.ad                               AS urun_adi,
    k.ad                               AS kategori,
    u.marka,
    sd.adet,
    sd.birim_fiyat,
    sd.ara_toplam,
    s.durum                            AS siparis_durumu,
    s.teslimat_adresi
FROM siparis        s
INNER JOIN kullanici    ku ON ku.kullanici_id = s.kullanici_id
INNER JOIN siparis_detay sd ON sd.siparis_id  = s.siparis_id
INNER JOIN urun         u   ON u.urun_id      = sd.urun_id
INNER JOIN kategori     k   ON k.kategori_id  = u.kategori_id
ORDER BY s.siparis_tarihi DESC;
GO

-- ------------------------------------------------------------
-- SORGU 4: LEFT JOIN ile Stok Kritik Urunler
-- (Stok < 20 olan aktif urunler, kategori bilgisiyle)
-- ------------------------------------------------------------
SELECT
    u.urun_id,
    u.ad                            AS urun_adi,
    u.stok                          AS mevcut_stok,
    u.fiyat,
    CASE
        WHEN u.stok = 0   THEN N'Stok Tukendi'
        WHEN u.stok < 10  THEN N'Kritik Stok'
        ELSE                   N'Dusuk Stok'
    END                             AS stok_durumu,
    k.ad                            AS kategori,
    u.marka
FROM urun       u
LEFT JOIN kategori k ON k.kategori_id = u.kategori_id
WHERE u.aktif_mi = 1
  AND u.stok < 20
ORDER BY u.stok ASC;
GO

-- ------------------------------------------------------------
-- SORGU 5: GROUP BY + HAVING - Aylik ciro raporu
-- ------------------------------------------------------------
SELECT
    YEAR(s.siparis_tarihi)          AS yil,
    MONTH(s.siparis_tarihi)         AS ay,
    DATENAME(MONTH, s.siparis_tarihi) AS ay_adi,
    COUNT(s.siparis_id)             AS siparis_sayisi,
    SUM(s.toplam_tutar)             AS aylik_ciro,
    AVG(s.toplam_tutar)             AS ortalama_siparis_tutari,
    COUNT(DISTINCT s.kullanici_id)  AS benzersiz_musteri
FROM siparis s
WHERE s.durum <> N'Iptal Edildi'
GROUP BY
    YEAR(s.siparis_tarihi),
    MONTH(s.siparis_tarihi),
    DATENAME(MONTH, s.siparis_tarihi)
HAVING SUM(s.toplam_tutar) > 0
ORDER BY yil, ay;
GO


-- ============================================================
-- BOLUM 10: STORED PROCEDURE'LAR
-- ============================================================

-- ------------------------------------------------------------
-- SP 1: Siparis Olustur (Stok Dusumuyle)
-- Parametreler:
--   @kullanici_id       : Siparis veren kullanicinin ID'si
--   @teslimat_adresi    : Teslimat adresi
--   @urun_listesi       : JSON formatinda urun ve adet listesi
--                         Ornek: '[{"urun_id":1,"adet":2},{"urun_id":5,"adet":1}]'
-- Cikti: Yeni siparis_id veya hata mesaji
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_siparis_olustur
    @kullanici_id       INT,
    @teslimat_adresi    NVARCHAR(500),
    @urun_listesi       NVARCHAR(MAX)       -- JSON
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;  -- Hata olursa transaction otomatik rollback

    DECLARE @yeni_siparis_id    INT;
    DECLARE @toplam_tutar       DECIMAL(18,2) = 0;
    DECLARE @hata_mesaji        NVARCHAR(500);

    -- Gecici tablo: JSON'dan parse edilmis urun listesi
    DECLARE @sepet TABLE (
        urun_id     INT             NOT NULL,
        adet        INT             NOT NULL,
        birim_fiyat DECIMAL(18,2)  NULL,
        stok        INT             NULL
    );

    -- JSON parse et
    INSERT INTO @sepet (urun_id, adet)
    SELECT
        JSON_VALUE(item.value, '$.urun_id'),
        JSON_VALUE(item.value, '$.adet')
    FROM OPENJSON(@urun_listesi) AS item;

    -- Urun fiyat ve stok bilgilerini guncelle
    UPDATE s
    SET
        s.birim_fiyat = u.fiyat,
        s.stok        = u.stok
    FROM @sepet s
    INNER JOIN urun u ON u.urun_id = s.urun_id;

    -- Validasyon: Bos sepet kontrolu
    IF NOT EXISTS (SELECT 1 FROM @sepet)
    BEGIN
        RAISERROR(N'Sepet bos olamaz.', 16, 1);
        RETURN;
    END

    -- Validasyon: Gecersiz urun kontrolu
    IF EXISTS (SELECT 1 FROM @sepet WHERE birim_fiyat IS NULL)
    BEGIN
        RAISERROR(N'Sepette gecersiz veya bulunamayan urun var.', 16, 1);
        RETURN;
    END

    -- Validasyon: Adet kontrolu
    IF EXISTS (SELECT 1 FROM @sepet WHERE adet <= 0)
    BEGIN
        RAISERROR(N'Urun adedi sifirdan buyuk olmalidir.', 16, 1);
        RETURN;
    END

    -- Validasyon: Stok yeterliligi
    IF EXISTS (SELECT 1 FROM @sepet WHERE adet > stok)
    BEGIN
        SELECT @hata_mesaji = N'Yetersiz stok: Urun ID=' + CAST(urun_id AS NVARCHAR) +
                              N', Talep=' + CAST(adet AS NVARCHAR) +
                              N', Mevcut Stok=' + CAST(stok AS NVARCHAR)
        FROM @sepet
        WHERE adet > stok;

        RAISERROR(@hata_mesaji, 16, 1);
        RETURN;
    END

    -- Kullanici kontrolu
    IF NOT EXISTS (SELECT 1 FROM kullanici WHERE kullanici_id = @kullanici_id)
    BEGIN
        RAISERROR(N'Kullanici bulunamadi.', 16, 1);
        RETURN;
    END

    -- Toplam tutari hesapla
    SELECT @toplam_tutar = SUM(adet * birim_fiyat)
    FROM @sepet;

    -- *** TRANSACTION BASLAT ***
    BEGIN TRANSACTION;

    BEGIN TRY

        -- 1. Siparis olustur
        INSERT INTO siparis (kullanici_id, siparis_tarihi, toplam_tutar, durum, teslimat_adresi)
        VALUES (@kullanici_id, SYSDATETIME(), @toplam_tutar, N'Onaylandi', @teslimat_adresi);

        SET @yeni_siparis_id = SCOPE_IDENTITY();

        -- 2. Siparis detaylarini ekle
        INSERT INTO siparis_detay (siparis_id, urun_id, adet, birim_fiyat)
        SELECT @yeni_siparis_id, urun_id, adet, birim_fiyat
        FROM @sepet;

        -- 3. Stok dusumu yap
        UPDATE u
        SET u.stok = u.stok - s.adet
        FROM urun u
        INNER JOIN @sepet s ON s.urun_id = u.urun_id;

        -- 4. Stok sifirin altina dustu mu? (ikinci kontrol - race condition korumasi)
        IF EXISTS (SELECT 1 FROM urun u INNER JOIN @sepet s ON s.urun_id = u.urun_id WHERE u.stok < 0)
        BEGIN
            RAISERROR(N'Stok guncelleme sirasinda tutarsizlik tespit edildi.', 16, 1);
        END

        COMMIT TRANSACTION;

        -- Basarili donus
        SELECT
            @yeni_siparis_id    AS siparis_id,
            @toplam_tutar       AS toplam_tutar,
            N'Siparis basariyla olusturuldu.' AS mesaj;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        -- Hata bilgisini don
        SELECT
            -1                      AS siparis_id,
            0                       AS toplam_tutar,
            ERROR_MESSAGE()         AS mesaj,
            ERROR_NUMBER()          AS hata_numarasi;
    END CATCH
END
GO

-- ------------------------------------------------------------
-- SP 2: Urun CRUD Stored Procedure (Cok amacli)
-- @islem: 'EKLE' | 'GUNCELLE' | 'SIL' | 'GETIR' | 'LISTELE'
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_urun_yonet
    @islem          NVARCHAR(20),
    @urun_id        INT             = NULL,
    @ad             NVARCHAR(200)   = NULL,
    @aciklama       NVARCHAR(MAX)   = NULL,
    @fiyat          DECIMAL(18,2)   = NULL,
    @stok           INT             = NULL,
    @kategori_id    INT             = NULL,
    @marka          NVARCHAR(100)   = NULL,
    @aktif_mi       BIT             = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @islem = 'EKLE'
    BEGIN
        -- Zorunlu alan kontrolu
        IF @ad IS NULL OR @fiyat IS NULL OR @stok IS NULL OR @kategori_id IS NULL
        BEGIN
            RAISERROR(N'Ad, fiyat, stok ve kategori_id zorunludur.', 16, 1);
            RETURN;
        END

        INSERT INTO urun (ad, aciklama, fiyat, stok, kategori_id, marka, aktif_mi, eklenme_tarihi)
        VALUES (@ad, @aciklama, @fiyat, @stok, @kategori_id, @marka, ISNULL(@aktif_mi, 1), SYSDATETIME());

        SELECT SCOPE_IDENTITY() AS yeni_urun_id, N'Urun eklendi.' AS mesaj;
    END

    ELSE IF @islem = 'GUNCELLE'
    BEGIN
        IF @urun_id IS NULL
        BEGIN
            RAISERROR(N'Guncellemek icin urun_id gereklidir.', 16, 1);
            RETURN;
        END

        UPDATE urun SET
            ad           = ISNULL(@ad,          ad),
            aciklama     = ISNULL(@aciklama,    aciklama),
            fiyat        = ISNULL(@fiyat,       fiyat),
            stok         = ISNULL(@stok,        stok),
            kategori_id  = ISNULL(@kategori_id, kategori_id),
            marka        = ISNULL(@marka,       marka),
            aktif_mi     = ISNULL(@aktif_mi,    aktif_mi)
        WHERE urun_id = @urun_id;

        SELECT @@ROWCOUNT AS etkilenen_satir, N'Urun guncellendi.' AS mesaj;
    END

    ELSE IF @islem = 'SIL'
    BEGIN
        IF @urun_id IS NULL
        BEGIN
            RAISERROR(N'Silmek icin urun_id gereklidir.', 16, 1);
            RETURN;
        END

        -- Soft delete: Fiziksel silme yerine pasife al
        UPDATE urun
        SET aktif_mi = 0
        WHERE urun_id = @urun_id;

        SELECT @@ROWCOUNT AS etkilenen_satir, N'Urun pasife alindi (soft delete).' AS mesaj;
    END

    ELSE IF @islem = 'GETIR'
    BEGIN
        SELECT
            u.urun_id, u.ad, u.aciklama, u.fiyat, u.stok,
            u.kategori_id, k.ad AS kategori_adi,
            u.marka, u.aktif_mi, u.eklenme_tarihi
        FROM urun u
        LEFT JOIN kategori k ON k.kategori_id = u.kategori_id
        WHERE u.urun_id = @urun_id;
    END

    ELSE IF @islem = 'LISTELE'
    BEGIN
        SELECT
            u.urun_id, u.ad, u.fiyat, u.stok,
            k.ad AS kategori_adi, u.marka, u.aktif_mi
        FROM urun u
        LEFT JOIN kategori k ON k.kategori_id = u.kategori_id
        WHERE (@kategori_id IS NULL OR u.kategori_id = @kategori_id)
          AND (@aktif_mi    IS NULL OR u.aktif_mi    = @aktif_mi)
        ORDER BY u.ad;
    END

    ELSE
    BEGIN
        RAISERROR(N'Gecersiz islem. Desteklenen islemler: EKLE, GUNCELLE, SIL, GETIR, LISTELE', 16, 1);
    END
END
GO

-- ------------------------------------------------------------
-- SP 3: Musteri Raporu
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_musteri_raporu
    @baslangic_tarihi   DATE = NULL,
    @bitis_tarihi       DATE = NULL,
    @min_harcama        DECIMAL(18,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @baslangic_tarihi = ISNULL(@baslangic_tarihi, '2000-01-01');
    SET @bitis_tarihi     = ISNULL(@bitis_tarihi, CAST(GETDATE() AS DATE));

    SELECT
        ku.kullanici_id,
        ku.ad + ' ' + ku.soyad                         AS musteri_adi,
        ku.e_posta,
        ku.kayit_tarihi,
        COUNT(s.siparis_id)                             AS toplam_siparis,
        ISNULL(SUM(s.toplam_tutar), 0)                 AS toplam_harcama,
        ISNULL(AVG(s.toplam_tutar), 0)                 AS ortalama_siparis,
        MAX(s.siparis_tarihi)                           AS son_siparis,
        CASE
            WHEN ISNULL(SUM(s.toplam_tutar), 0) >= 50000  THEN N'VIP'
            WHEN ISNULL(SUM(s.toplam_tutar), 0) >= 20000  THEN N'Altin'
            WHEN ISNULL(SUM(s.toplam_tutar), 0) >= 10000  THEN N'Gumus'
            WHEN ISNULL(SUM(s.toplam_tutar), 0) >= 5000   THEN N'Bronz'
            ELSE                                               N'Standart'
        END                                             AS musteri_segmenti
    FROM kullanici ku
    LEFT JOIN siparis s ON s.kullanici_id = ku.kullanici_id
                        AND s.siparis_tarihi >= @baslangic_tarihi
                        AND s.siparis_tarihi <  DATEADD(DAY, 1, @bitis_tarihi)
                        AND s.durum <> N'Iptal Edildi'
    GROUP BY
        ku.kullanici_id, ku.ad, ku.soyad,
        ku.e_posta, ku.kayit_tarihi
    HAVING (@min_harcama IS NULL OR ISNULL(SUM(s.toplam_tutar), 0) >= @min_harcama)
    ORDER BY toplam_harcama DESC;
END
GO


-- ============================================================
-- BOLUM 11: TEST SORGULARI
-- ============================================================

-- Tablo kayit sayilarini kontrol et
SELECT 'kategori'     AS tablo, COUNT(*) AS kayit_sayisi FROM kategori
UNION ALL
SELECT 'urun',                  COUNT(*)                 FROM urun
UNION ALL
SELECT 'kullanici',             COUNT(*)                 FROM kullanici
UNION ALL
SELECT 'siparis',               COUNT(*)                 FROM siparis
UNION ALL
SELECT 'siparis_detay',         COUNT(*)                 FROM siparis_detay;
GO

-- View'lari test et
SELECT TOP 10 * FROM vw_en_cok_satan_urunler ORDER BY toplam_satilan_adet DESC;
GO

SELECT TOP 10 * FROM vw_kategori_ciro_raporu ORDER BY toplam_ciro DESC;
GO

-- SP'leri test et
EXEC sp_musteri_raporu @min_harcama = 10000;
GO

-- Ornek siparis olusturma (Test)
EXEC sp_siparis_olustur
    @kullanici_id    = 1,
    @teslimat_adresi = N'Kadikoy, Istanbul',
    @urun_listesi    = N'[{"urun_id":57,"adet":2},{"urun_id":73,"adet":1}]';
GO

-- Urun listeleme SP testi
EXEC sp_urun_yonet @islem = 'LISTELE', @aktif_mi = 1, @kategori_id = 9;
GO

PRINT N'============================================================';
PRINT N'  OnlineAlisverisSistemi veritabani basariyla olusturuldu!';
PRINT N'  Tablo, View, SP ve mock veriler eklendi.';
PRINT N'============================================================';
GO
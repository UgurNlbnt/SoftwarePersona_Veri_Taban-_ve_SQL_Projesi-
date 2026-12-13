-- NovaStore | E-Ticaret Veri Yönetim Sistemi
-- Uğur Nalbant • SQL Server 2016 SP1 ve üzeri
-- SSMS'te dosyanın tamamını çalıştırabilirsin. Yedek için C:\Yedek klasörü
-- SQL Server'ın çalıştığı bilgisayarda olmalı ve yazma izni bulunmalı.

-- BÖLÜM 1 | Veri tabanı ve tablolar
-- Türkçe karakterleri VARCHAR alanlarında korumak için Türkçe sıralama seçtim.
-- Veritabanı zaten varsa yeniden oluşturmuyorum.
USE master;
GO
IF DB_ID(N'NovaStoreDB') IS NULL
    CREATE DATABASE NovaStoreDB COLLATE Turkish_CI_AS;
GO
USE NovaStoreDB;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

-- İlk kurulumda tabloları ve verileri birlikte kaydediyorum. Bir kayıt hatalıysa
-- işlem geri alınır. Tekrar çalıştırınca aynı siparişler ikinci kez eklenmez.
IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    BEGIN TRANSACTION;

    -- 1A | Kategorinin adı zorunlu. Kimliğini SQL Server sırayla veriyor.
    CREATE TABLE dbo.Categories (
        CategoryID   INT IDENTITY(1,1) PRIMARY KEY,
        CategoryName VARCHAR(50) NOT NULL
    );

    -- 1C | Aynı e-posta adresiyle ikinci bir müşteri eklenirse UNIQUE hata verir.
    CREATE TABLE dbo.Customers (
        CustomerID INT IDENTITY(1,1) PRIMARY KEY,
        FullName   VARCHAR(50) NOT NULL,
        City       VARCHAR(20) NOT NULL,
        Email      VARCHAR(100) NOT NULL UNIQUE
    );

    -- 1B | Stok belirtmezsem sıfır kabul edilir. Eksi stok veya fiyat girilemez.
    -- Olmayan bir kategoriye ürün eklemeye çalışırsam yabancı anahtar engeller.
    CREATE TABLE dbo.Products (
        ProductID   INT IDENTITY(1,1) PRIMARY KEY,
        ProductName VARCHAR(100) NOT NULL,
        Price       DECIMAL(10,2) NOT NULL CHECK (Price >= 0),
        Stock       INT NOT NULL DEFAULT 0 CHECK (Stock >= 0),
        CategoryID  INT NOT NULL REFERENCES dbo.Categories(CategoryID)
    );

    -- 1D | Tarih girilmezse siparişe sunucunun o anki tarihi ve saati yazılır.
    CREATE TABLE dbo.Orders (
        OrderID     INT IDENTITY(1,1) PRIMARY KEY,
        CustomerID  INT NOT NULL REFERENCES dbo.Customers(CustomerID),
        OrderDate   DATETIME NOT NULL DEFAULT GETDATE(),
        TotalAmount DECIMAL(10,2) NOT NULL CHECK (TotalAmount >= 0)
    );

    -- 1E | Aynı üründen iki tane alındığında tek satıra 2 yazıyorum.
    -- Sıfır adet veya aynı siparişte ikinci bir ürün tekrarı hata verir.
    CREATE TABLE dbo.OrderDetails (
        DetailID  INT IDENTITY(1,1) PRIMARY KEY,
        OrderID   INT NOT NULL REFERENCES dbo.Orders(OrderID),
        ProductID INT NOT NULL REFERENCES dbo.Products(ProductID),
        Quantity  INT NOT NULL CHECK (Quantity > 0),
        UNIQUE (OrderID, ProductID)
    );

    -- BÖLÜM 2 | Örnek veriler
    -- 2.1 | Önce kategorileri ekliyorum. Ürünlerde bu sıradaki kimlikleri kullandım.
    INSERT INTO dbo.Categories (CategoryName)
    VALUES (N'Elektronik'), (N'Giyim'), (N'Kitap'),
           (N'Kozmetik'), (N'Ev ve Yaşam');

    -- 2.2 | Stok sınırını görmek için 19 ve 20 adetlik iki ürün seçtim.
    -- Son üründe DEFAULT yazdım. Böylece sıfır stok örneği de var.
    INSERT INTO dbo.Products (ProductName, Price, Stock, CategoryID)
    VALUES (N'Kablosuz Kulaklık', 1250.00,  8, 1),
           (N'Mekanik Klavye',   1850.00, 20, 1),
           (N'Kablosuz Fare',     475.50, 19, 1),
           (N'Pamuklu Tişört',    325.00, 32, 2),
           (N'Yağmurluk',         899.90,  6, 2),
           (N'Kürk Mantolu Madonna', 95.00, 45, 3),
           (N'İnce Memed',        185.00, 12, 3),
           (N'Saatleri Ayarlama Enstitüsü', 150.00, 27, 3),
           (N'Güneş Kremi',       389.90, 15, 4),
           (N'El Kremi',          119.50, 36, 4),
           (N'Seramik Kupa',      165.00,  4, 5),
           (N'Masa Lambası',      750.00, DEFAULT, 5);

    -- 2.3 | Ece'ye sipariş eklemedim. Ciro raporunda yine de görünmesi gerekiyor.
    INSERT INTO dbo.Customers (FullName, City, Email)
    VALUES (N'Ahmet Yılmaz', N'İstanbul', 'ahmet@example.com'),
           (N'Elif Şahin',   N'Trabzon',  'elif@example.com'),
           (N'Can Öztürk',   N'Mersin',   'can@example.com'),
           (N'İpek Çelik',   N'İzmir',    'ipek@example.com'),
           (N'Burak Kaya',   N'Ankara',   'burak@example.com'),
           (N'Ece Aydın',    N'Bursa',    'ece@example.com');

    -- 2.4 | Detayları ekledikten sonra tutarları hesaplayacağım.
    -- Bu yüzden ilk aşamada siparişlerin toplamını sıfır bıraktım.
    INSERT INTO dbo.Orders (CustomerID, OrderDate, TotalAmount)
    VALUES (1, '2026-03-02T10:15:00', 0),
           (2, '2026-03-04T14:30:00', 0),
           (3, '2026-03-08T09:20:00', 0),
           (4, '2026-03-12T16:45:00', 0),
           (1, '2026-03-17T11:10:00', 0),
           (5, '2026-03-21T18:00:00', 0),
           (2, '2026-03-26T12:25:00', 0),
           (3, '2026-04-01T15:40:00', 0),
           (1, '2026-04-06T20:05:00', 0),
           (4, '2026-04-10T13:35:00', 0);

    -- Her satırı sipariş, ürün ve adet sırasıyla yazdım.
    INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity)
    VALUES (1, 1, 1), (1, 3, 2),
           (2, 5, 1), (2, 4, 2),
           (3, 6, 2), (3, 7, 1),
           (4, 9, 1), (4, 10, 2),
           (5, 8, 1), (5, 11, 2),
           (6, 2, 1),
           (7, 9, 2), (7, 10, 1),
           (8, 3, 1), (8, 4, 1),
           (9, 5, 1),
           (10, 11, 3), (10, 6, 1);

    -- Alt sorgu yalnızca o siparişin ürünlerini topluyor.
    -- Bu hesap ilk kurulumda yapılır. Sonradan fiyat değişse de eski tutar korunur.
    UPDATE o
    SET TotalAmount = (
        SELECT SUM(p.Price * d.Quantity)
        FROM dbo.OrderDetails AS d
        INNER JOIN dbo.Products AS p ON p.ProductID = d.ProductID
        WHERE d.OrderID = o.OrderID
    )
    FROM dbo.Orders AS o;

    COMMIT TRANSACTION;
END;
GO

-- BÖLÜM 3 | Sorgulama ve analiz
-- 3.1 | Stok miktarı 20'nin altında olanları çoktan aza sıralıyorum.
-- Tam 20 adet kalan klavye bu listeye girmez.
SELECT ProductName AS [Ürün Adı], Stock AS [Stok]
FROM dbo.Products
WHERE Stock < 20
ORDER BY Stock DESC, ProductID;

-- 3.2 | Siparişi veren kişinin adını ve şehrini müşteri kaydından alıyorum.
-- INNER JOIN kullandığım için siparişi olmayan müşteriler burada görünmez.
SELECT c.FullName AS [Müşteri Adı], c.City AS [Şehir],
       o.OrderDate AS [Sipariş Tarihi], o.TotalAmount AS [Toplam Tutar]
FROM dbo.Customers AS c
INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
ORDER BY o.OrderDate, o.OrderID;

-- 3.3 | Ahmet'in siparişlerinden ürünlere, oradan da kategorilere ulaşıyorum.
-- Fiyat ürün kartındaki birim fiyat. Birden fazla alındıysa adedi ayrıca gösterdim.
SELECT p.ProductName AS [Ürün Adı], p.Price AS [Birim Fiyat],
       k.CategoryName AS [Kategori], d.Quantity AS [Adet]
FROM dbo.Customers AS c
INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
INNER JOIN dbo.OrderDetails AS d ON d.OrderID = o.OrderID
INNER JOIN dbo.Products AS p ON p.ProductID = d.ProductID
INNER JOIN dbo.Categories AS k ON k.CategoryID = p.CategoryID
WHERE c.FullName = N'Ahmet Yılmaz'
ORDER BY o.OrderDate, d.DetailID;

-- 3.4 | Her ürün kartını bir defa sayıyorum. Ürünü olmayan bir kategori
-- eklense bile LEFT JOIN sayesinde listede kalır ve karşısında 0 yazar.
SELECT k.CategoryName AS [Kategori], COUNT(p.ProductID) AS [Ürün Sayısı]
FROM dbo.Categories AS k
LEFT JOIN dbo.Products AS p ON p.CategoryID = k.CategoryID
GROUP BY k.CategoryID, k.CategoryName
ORDER BY k.CategoryID;

-- 3.5 | Detaylara tekrar bağlansaydım iki ürünlü bir siparişi iki kez sayardım.
-- Tutarları doğrudan siparişlerden topladım. Hiç sipariş yoksa ciro 0 olur.
SELECT c.FullName AS [Müşteri Adı],
       COALESCE(SUM(o.TotalAmount), 0) AS [Toplam Ciro]
FROM dbo.Customers AS c
LEFT JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
GROUP BY c.CustomerID, c.FullName
ORDER BY [Toplam Ciro] DESC, c.CustomerID;

-- 3.6 | Siparişin verildiği günden bugüne kaç takvim günü geçtiğini buluyorum.
-- Bugün verilen siparişte sonuç 0 çıkar.
SELECT OrderID AS [Sipariş No], OrderDate AS [Sipariş Tarihi],
       DATEDIFF(DAY, OrderDate, GETDATE()) AS [Geçen Gün]
FROM dbo.Orders
ORDER BY OrderDate, OrderID;
GO

-- BÖLÜM 4 | Görünüm ve yedekleme
-- 4.1 | Aynı bağlantıları her raporda tekrar yazmamak için görünüm oluşturdum.
-- Bir satır, bir siparişteki tek bir ürünün kaç adet alındığını gösteriyor.
CREATE OR ALTER VIEW dbo.vw_SiparisOzet AS
SELECT c.FullName AS [Müşteri Adı], o.OrderDate AS [Sipariş Tarihi],
       p.ProductName AS [Ürün Adı], d.Quantity AS [Adet]
FROM dbo.Customers AS c
INNER JOIN dbo.Orders AS o ON o.CustomerID = c.CustomerID
INNER JOIN dbo.OrderDetails AS d ON d.OrderID = o.OrderID
INNER JOIN dbo.Products AS p ON p.ProductID = d.ProductID;
GO

-- Görünümü çağırırken kayıtları önce tarihe, sonra ürün adına göre sıralıyorum.
SELECT [Müşteri Adı], [Sipariş Tarihi], [Ürün Adı], [Adet]
FROM dbo.vw_SiparisOzet
ORDER BY [Sipariş Tarihi], [Ürün Adı];
GO

-- 4.2 | Tam yedeği belirtilen klasöre alıyorum. NOINIT eski yedekleri korur.
-- Klasör bulunamazsa veya yazma izni yoksa hata Mesajlar sekmesinde görünür.
BACKUP DATABASE NovaStoreDB
TO DISK = N'C:\Yedek\NovaStoreDB.bak'
WITH COPY_ONLY, NOINIT, CHECKSUM, STATS = 10;
GO

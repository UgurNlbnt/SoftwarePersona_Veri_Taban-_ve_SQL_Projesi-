# NovaStore · E-Ticaret Veri Yönetim Sistemi

[![SQL Server testi](https://github.com/UgurNlbnt/SoftwarePersona_Veri_Taban-_ve_SQL_Projesi-/actions/workflows/sql.yml/badge.svg)](https://github.com/UgurNlbnt/SoftwarePersona_Veri_Taban-_ve_SQL_Projesi-/actions/workflows/sql.yml)
![T-SQL](https://img.shields.io/badge/T--SQL-SQL_Server-163653?style=flat)
![Dil](https://img.shields.io/badge/Rapor-Türkçe-08796e?style=flat)

**Bir siparişte iki farklı ürün varsa müşterinin harcamasını nasıl tek seferde sayarız?** NovaStore’da sipariş tutarını `Orders` tablosunda, ürün ve adet bilgisini `OrderDetails` tablosunda tuttum. Böylece aynı verilerden hem ürün bazlı satış listesini hem de müşteri bazlı ciroyu çıkarabiliyorum.

[SQL dosyası](UgurNalbant_NovaStore_Proje.sql) · [Word raporunu indir](https://github.com/UgurNlbnt/SoftwarePersona_Veri_Taban-_ve_SQL_Projesi-/raw/refs/heads/main/UgurNalbant_NovaStore_Proje.docx) · [İlişki şeması](UgurNalbant_NovaStore_Proje.png) · [Test sonuçları](https://github.com/UgurNlbnt/SoftwarePersona_Veri_Taban-_ve_SQL_Projesi-/actions/runs/49083115042)

## Örnek satışlar

| Toplam ciro | Sipariş | Satılan ürün adedi | Müşteri | Ürün çeşidi |
| ---: | ---: | ---: | ---: | ---: |
| **10.274,50 TL** | 10 | 26 | 6 | 12 |

İlk siparişte Ahmet Yılmaz bir kulaklık ve iki fare aldı. Kulaklık 1.250,00 TL, farelerin tanesi 475,50 TL. Sipariş toplamı **2.201,00 TL**. Detay tablosunda iki satır olduğu için bu satırları siparişlerle birleştirip doğrudan `SUM(TotalAmount)` alsaydım sonuç 4.402,00 TL çıkacaktı. Ciro raporunda yalnızca müşteri ve sipariş tablolarını birleştirdim.

## Kurulum

1. [SQL dosyasını](https://github.com/UgurNlbnt/SoftwarePersona_Veri_Taban-_ve_SQL_Projesi-/raw/refs/heads/main/UgurNalbant_NovaStore_Proje.sql) indirip SQL Server Management Studio’da aç.
2. SQL Server 2016 SP1 veya üzeri bir örneğe bağlan. İlk kurulumda veritabanı oluşturma yetkisi gerekiyor. Projeyi boş bir örnekte veya `NovaStoreDB` adının kullanılmadığı bir ortamda çalıştır.
3. SQL Server’ın çalıştığı bilgisayarda `C:\Yedek` klasörünü oluştur. SQL Server hizmet hesabının bu klasöre yazma izni olmalı.
4. **F5** ile dosyanın tamamını çalıştır. **Sonuçlar** sekmesinde altı rapor ve görünümün çıktısı, **Mesajlar** sekmesinde yedekleme durumu yer alır.

> İlk kurulum tamamlandığında dosyayı tekrar çalıştırmak örnek verileri çoğaltmaz. Görünüm güncellenir, raporlar yeniden çalışır ve `C:\Yedek\NovaStoreDB.bak` dosyasına yeni bir tam yedek eklenir. Klasör yoksa son adım hata verir. Klasörü ve izinleri düzelttikten sonra yalnızca **4.2** bölümünü tekrar çalıştırabilirsin.

## Veri modeli

[![NovaStoreDB tabloları ve yabancı anahtar ilişkileri](UgurNalbant_NovaStore_Proje.png)](UgurNalbant_NovaStore_Proje.png)

- `Categories → Products` ile her ürün bir kategoriye bağlanır. Stok belirtilmezse 0 kabul edilir.
- `Customers → Orders` ile siparişin sahibi belirlenir. E-posta benzersizdir. Tarih belirtilmezse sunucunun o anki tarihi kullanılır.
- `Orders → OrderDetails ← Products` ile aynı siparişe birden çok ürün girilebilir. Aynı ürün o siparişte bir kez yer alır ve miktarı `Quantity` alanında tutulur.

Örnek siparişlerin tutarlarını ilk kurulumda bir alt sorguyla hesapladım. Sonradan ürün fiyatı değişirse kayıtlı sipariş toplamı sabit kalır. Yönergedeki şemada satış anındaki birim fiyat için ayrı bir alan bulunmadığından ürün detay raporu güncel katalog fiyatını gösterir.

## Altı rapor ve örnek sonuçları

| Görev | Kullanılan SQL | Örnek veride çıkan sonuç |
| --- | --- | --- |
| 3.1 · Düşük stok | `WHERE`, `ORDER BY DESC` | 7 ürün. 19 adet fare listede, 20 adet klavye dışarıda. |
| 3.2 · Müşteri siparişleri | `INNER JOIN` | 5 müşterinin 10 siparişi tarih sırasıyla gelir. |
| 3.3 · Ahmet’in ürünleri | 5 tablo, 4 `JOIN` | 3 siparişte 5 farklı üründen 7 adet aldı. |
| 3.4 · Kategori başına ürün | `LEFT JOIN`, `GROUP BY`, `COUNT` | Elektronik ve Kitap üçer, diğer kategoriler ikişer ürün içerir. |
| 3.5 · Müşteri cirosu | `SUM`, `COALESCE`, `GROUP BY` | Ahmet Yılmaz 3.580,90 TL ile ilk sırada. Siparişi olmayan Ece Aydın da 0,00 TL ile görünür. |
| 3.6 · Geçen gün | `DATEDIFF`, `GETDATE` | Sunucu tarihi değiştikçe 10 siparişin gün farkı yeniden hesaplanır. |

### Sipariş özetine hızlı erişim

Dört tabloyu yeniden birleştirmeden siparişlerdeki 18 ürün satırını görmek için şu sorguyu çalıştırabilirsin.

```sql
USE NovaStoreDB;
GO
SELECT [Müşteri Adı], [Sipariş Tarihi], [Ürün Adı], [Adet]
FROM dbo.vw_SiparisOzet
ORDER BY [Sipariş Tarihi], [Ürün Adı];
```

## Doğrulama

[Otomatik test](.github/workflows/sql.yml) SQL dosyası değiştiğinde Windows üzerinde SQL Server LocalDB’yi başlatır ve projeyi temiz bir ortamda çalıştırır. Her siparişin tutarını detaylarıyla karşılaştırır, düşük stok listesinin 7 ve görünümün 18 satır döndürdüğünü denetler. Ardından tam yedeği `RESTORE VERIFYONLY ... WITH CHECKSUM` ile kontrol eder.

[İlk başarılı çalıştırmanın kayıtlarında](https://github.com/UgurNlbnt/SoftwarePersona_Veri_Taban-_ve_SQL_Projesi-/actions/runs/49083115042/job/150982370836) sorgu sonuçları ve beş tablonun örnek verileri bulunuyor. Word raporundaki tablo ekran görüntülerini bu sonuçlardan hazırladım.

---

**Uğur Nalbant** · Software Persona · Veri Tabanı ve SQL Projesi

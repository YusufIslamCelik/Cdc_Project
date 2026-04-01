Change Data Capture (CDC) – SQL’den NoSQL’e Veri Aktarımı

1.Giriş ve Amaç 
    Bu proje, ilişkisel bir veritabanında (MySQL) meydana gelen veri değişimlerinin (INSERT, 
    UPDATE, DELETE) anlık olarak yakalanıp, uygulama katmanı üzerinden bir NoSQL 
    veritabanına (MongoDB) aktarılmasını sağlayan bir Change Data Capture (CDC) 
    prototipidir. Amaç, operasyonel veriyi analiz sistemlerine (NoSQL) yük bindirmeden 
    taşımak ve veri senkronizasyonunu sağlamaktır.


2.Sistem Mimarisi ve Tasarım 
    2.1. ER Diyagramı ve Veri Modeli 
    Sistem dört ana tablo üzerine kurgulanmıştır: 
    • Customers: customer_id, name, email alanlarından oluşur ve müşteri 
    bilgilerini tutar. 
    • Orders: order_id, customer_id, product, amount, status alanlarından 
    oluşur ve siparişleri tutar. 
    • Orders_log: CDC mekanizmasının kalbi olan bu tablo; operasyon tipi, tablo adı 
    ve değişen verilerin detaylarını saklar. 
    • Customer_log: bu tablo da operasyon tipi ve müşterinin verilerinin detaylarını 
    saklar.

    2.2. CDC Yaklaşımı: Trigger + Polling 
    Projede "Trigger + Polling" yöntemi tercih edilmiştir. 
    1. SQL Trigger: MySQL tarafında her INSERT, UPDATE ve DELETE işleminden sonra 
    çalışan tetikleyiciler, değişikliği Orders_log tablosuna yazar. 
    2. Python Polling: Uygulama katmanında çalışan Python scripti, belirli aralıklarla 
    (5 saniye) log tablosunu kontrol eder ve yeni kayıtları MongoDB'ye aktarır. 


3. Uygulama ve Teknik Detaylar 
    3.1. SQL Tetikleyicileri (Triggers) 
    Veri değişimlerini yakalamak için aşağıdaki mantık kullanılmıştır: 
    • AFTER INSERT: Yeni sipariş bilgilerini loglar. 
    • AFTER UPDATE: Güncellenen siparişin son halini yakalar. 
    • AFTER DELETE: Silinen kaydın referans bilgilerini arşivler.

    3.2. Uygulama Katmanı (Python) 
    Python tarafında mysql.connector ve pymongo kütüphaneleri kullanılarak iki 
    veritabanı arasında köprü kurulmuştur. 
    • Log İşleme: processed = 0 olan kayıtlar SQL'den çekilir, MongoDB'ye yazılır ve 
    ardından SQL'de processed = 1 olarak güncellenir. 


4. Sonuç ve Değerlendirme 
    Avantajlar: 
    • Gecikme Düşüklüğü: Veriler gerçek zamanlıya yakın bir hızla senkronize edilir. 
    • Sistem Yükü: Analitik sorgular ana veritabanı (SQL) yerine MongoDB üzerinde 
    yapılarak performans artırılmıştır. 
    Zorluklar: 
    • Veri Hacmi: Çok yüksek işlem sayılarında log tablosu hızla büyüyebilir ve 
    periyodik temizlik gerektirebilir. 

5. Kurulum ve Çalıştırma (Nasıl Kullanılır?)

Projeyi kendi ortamınızda çalıştırmak için aşağıdaki adımları izleyebilirsiniz:

1. **Gereksinimler:**
   - MySQL ve MongoDB'nin sisteminizde kurulu ve çalışır durumda olması.
   - Python 3.x sürümü.

2. **Veritabanı Hazırlığı:**
   - `SqlScript.sql` dosyasını MySQL üzerinde çalıştırarak tabloları ve trigger'ları oluşturun.

3. **Python Bağımlılıkları:**
   Gerekli kütüphaneleri kurmak için terminalde şu komutu çalıştırın:
   ```bash
   pip install mysql-connector-python pymongo
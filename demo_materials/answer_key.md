# Campus Quest — Cevap Anahtarı (Öğretim Elemanı Kılavuzu)

## 1. Senaryo Özeti ve Akış

- **Senaryo Adı:** Protokol: Sessiz Kampüs (`silent_campus_v1`)
- **Görev Grupları (Composite Pattern):**
  - **G1 — Gölgedeki İzler:** `T1`, `T2`, `T3`
  - **G2 — Büyük Yüzleşme:** `T4`, `T5`
- **Önkoşul Grafı (DAG):**
  ```text
           ┌──▶ T2 (Merkez Kütüphane) ──┐
  T1 ──────┤                            ├──▶ T4 (Öğrenci Merkezi) ──▶ T5 (Rektörlük Arşivi)
           └──▶ T3 (Bilgisayar Labı) ───┘
  ```
  - `T2` ve `T3` birbirinden bağımsızdır ve **herhangi bir sırada** tamamlanabilir.
  - `T4` görevi, hem `T2` hem de `T3` tamamlanmadan `Kilitli` (`Locked`) durumdan çıkmaz.
- **Puanlama Formülü:** `Görev Puanı = max(0, 100 - 10 * H - 5 * W)`
  - `H`: Görevde açılan tekil ipucu sayısı (aynı ipucunu tekrar açmak ek ceza uygulamaz).
  - `W`: Görev tamamlanmadan önceki yanlış cevap sayısı.
  - 5 görev için maksimum toplam puan: **500**.

---

## 2. İstasyon Görevleri ve Cevap Anahtarı

### Görev T1 — Gece 02:00 Kesintisi
- **Grup:** `G1` (Gölgedeki İzler)
- **İstasyon:** Mühendislik Panosu | **İstasyon / QR Kodu:** `IKCU-ST-01`
- **Önkoşul:** Yok
- **Soru:** Elektrik bakım raporuna göre gece 02:00 kesintisi sırasında kesintisiz güç aktarılan tek birim hangisidir?
- **Cevap Türü:** Çoktan Seçmeli (`multipleChoice`) — Şıklar: *Merkez Kütüphane*, *Yeraltı Sunucu Odası*, *Spor Salonu*, *Yemekhane*
- **Doğru Cevap:** `Yeraltı Sunucu Odası` *(Baş/son boşluk yok sayılır, büyük/küçük harf duyarsız)*
- **İpuçları:**
  1. Bakım raporunun el yazısı notunda jeneratörlerin beslediği yeraltı birimine dikkat et.
  2. Diğer binalar karanlıkta kalırken sabaha kadar fanları çalışan Yeraltı Sunucu Odası cevaptır.
- **Kazanılan İpucu Günlüğü (Clue Log):** `Elektrik Raporu: Gece 02:00 kesintisinde tüm enerji Yeraltı Sunucu Odası hattına yönlendiriliyor.`

---

### Görev T2 — Silinen Akademisyen Dosyası
- **Grup:** `G1` (Gölgedeki İzler)
- **İstasyon:** Merkez Kütüphane | **İstasyon / QR Kodu:** `IKCU-ST-02`
- **Önkoşul:** `[T1]` *(T3 ile paralel)*
- **Soru:** Silinen hocaların "Evrimsel Kampüs Otomasyonu" projesi için kullandığı 3 harfli proje kodu nedir?
- **Cevap Türü:** Kısa Metin (`shortText`)
- **Doğru Cevap:** `EKO` *(Baş/son boşluk yok sayılır, büyük/küçük harf duyarsız; `eko`, ` EKO ` geçerlidir)*
- **İpuçları:**
  1. "Evrimsel Kampüs Otomasyonu" ifadesindeki her kelimenin ilk harfini yan yana getir.
  2. E - K - O harflerinden oluşan 3 harfli kısaltmayı gir.
- **Kazanılan İpucu Günlüğü (Clue Log):** `Kod Parçası 1: EKO`

---

### Görev T3 — Kilitli Arşiv Portu
- **Grup:** `G1` (Gölgedeki İzler)
- **İstasyon:** Bilgisayar Labı | **İstasyon / QR Kodu:** `IKCU-ST-03`
- **Önkoşul:** `[T1]` *(T2 ile paralel)*
- **Soru:** Terminale göre kuruluş yılı (2010) ile kapalı arşiv kapısı numarasının (16) toplamı olan port numarası kaçtır?
- **Cevap Türü:** Sayısal (`numeric`)
- **Doğru Cevap:** `2026` *(Baş/son boşluk yok sayılır, sayısal değer eşitliği kontrol edilir; `2026`, `2026.0` geçerlidir)*
- **İpuçları:**
  1. Terminal notundaki iki sayıyı (2010 ve 16) doğrudan topla.
  2. 2010 + 16 işleminin sonucu olan dört basamaklı sayıyı yaz.
- **Kazanılan İpucu Günlüğü (Clue Log):** `Kod Parçası 2: 2026`

---

### Görev T4 — Güvenlik Kutusu Kilidi
- **Grup:** `G2` (Büyük Yüzleşme)
- **İstasyon:** Öğrenci Merkezi | **İstasyon / QR Kodu:** `IKCU-ST-04`
- **Önkoşul:** `[T2, T3]` *(Her ikisi de tamamlanmadan kilitli kalır)*
- **Soru:** Güvenlik kutusunu açmak için `[PROJE KODU]-[PORT NUMARASI]` biçimindeki erişim kodunu girin.
- **Cevap Türü:** Kısa Metin (`shortText`)
- **Doğru Cevap:** `EKO-2026` *(Baş/son boşluk yok sayılır, büyük/küçük harf duyarsız; `eko-2026` geçerlidir)*
- **İpuçları:**
  1. İpucu günlüğündeki Kod Parçası 1 ve Kod Parçası 2 değerlerini araya tek bir tire (-) koyarak birleştir.
  2. Proje kodu EKO, port numarası 2026 olduğuna göre format: EKO-2026.
- **Kazanılan İpucu Günlüğü (Clue Log):** `Arşiv Şifre Notu: Her harfi alfabede 1 geri kaydır (B->A, C->B...)`

---

### Görev T5 — Çekirdek Terminali (Final)
- **Grup:** `G2` (Büyük Yüzleşme)
- **İstasyon:** Rektörlük Arşivi | **İstasyon / QR Kodu:** `IKCU-ST-05`
- **Önkoşul:** `[T4]`
- **Soru:** Ekrandaki "ZBQBZ" şifresinin her harfini alfabede 1 geri kaydırarak elde edilen 5 harfli anahtar kelime nedir?
- **Cevap Türü:** Kısa Metin (`shortText`)
- **Doğru Cevap:** `YAPAY` *(Sezar -1 çözümü: Z→Y, B→A, Q→P, B→A, Z→Y; baş/son boşluk yok sayılır, büyük/küçük harf duyarsız)*
- **İpuçları:**
  1. İngiliz alfabesi sırasına göre her harfi 1 geri al: Z->Y, B->A, Q->P.
  2. Z->Y, B->A, Q->P, B->A, Z->Y harflerini birleştirdiğinde YAPAY kelimesi ortaya çıkar.
- **Kazanılan İpucu Günlüğü (Clue Log):** `Çekirdek Mesajı: Protokol doğrulandı — kampüsün yeni yöneticisi YAPAY zekâ çekirdeğidir.`
- **Final Aydınlanma Özeti:** Eski rektör 6 ay önce emekli olmuştur; kampüsü yöneten **EKO-2026 Yapay Zeka Çekirdeği**, kaybolduğu sanılan hocaları etik denetim kuruluna davet etmiş ve öğrenciyi yeni insan denetçi olarak sınamak için bu senaryoyu kurgulamıştır.

---

### Negatif Test Kartı (Kabul Kontrolü #2)
- **QR Verisi:** `INVALID-QR-999` (`demo_materials/qr_station_cards.html` dosyasındaki son kart)
- **Beklenen Davranış:** Kırmızı piksel hata uyarısı gösterir; görev durumu, yanlış deneme sayısı ve toplam puan **değişmez**.

---

## 3. Zorunlu Kabul Kontrolleri Test Sonuçları (`flutter test`)

| # | Zorunlu Kabul Kontrolü | Doğrulanan Davranış | Test Dosyası | Durum |
|---|---|---|---|---|
| 1 | **Paralellik (Parallelism)** | `T1 -> T2 -> T3` ve `T1 -> T3 -> T2` sıralarının ikisi de çalışır; `T4`, hem `T2` hem `T3` bitmeden `Locked` kalır; dinamik yönlendirme doğru durağı gösterir. | `test/domain/game_engine_test.dart`, `test/data/sqlite_repository_test.dart` | Doğrulandı (PASS) |
| 2 | **Doğrulama (Validation)** | Yanlış cevap görevi tamamlamaz (`InProgress` kalır, `wrongAttempts` artar). Boş, hatalı biçimli veya senaryo dışı QR kodları (`INVALID-QR-999` dahil) ilerleme ve puanı değiştirmez. | `test/domain/game_engine_test.dart` | Doğrulandı (PASS) |
| 3 | **İpucu Cezası İdempotency** | Aynı ipucunun tekrar açılması `-10` puan cezasını tekrar uygulamaz; `max(0, 100 - 10H - 5W)` formülü ve `0` alt sınırı korunur. | `test/domain/game_engine_test.dart`, `test/data/sqlite_repository_test.dart` | Doğrulandı (PASS) |
| 4 | **Ödül İdempotency** | Tamamlanmış göreve tekrar doğru cevap gönderilmesi veya QR kodunun tekrar taranması ek puan vermez ve mükerrer tamamlama olayı yayımlamaz. | `test/domain/game_engine_test.dart` | Doğrulandı (PASS) |
| 5 | **Kalıcılık & Yeni Oturum** | Uygulama yeniden başlatıldığında aktif/tamamlanan görevler, yanlış denemeler, açılan ipuçları, ipucu günlüğü ve puan SQLite üzerinden geri yüklenir. Yeni oturum ilerlemeyi sıfırlar, eski oturumu geçmişte arşivler. | `test/domain/game_engine_test.dart`, `test/data/sqlite_repository_test.dart` | Doğrulandı (PASS) |
| 6 | **Graf Bütünlüğü (Builder)** | `ScenarioBuilder.build()` yinelenen görev ID'sini, büyük/küçük harf duyarsız yinelenen istasyon kodunu, bilinmeyen önkoşul referansını, öz-bağımlılığı ve 3 renkli DFS ile döngüsel bağımlılıkları (`ScenarioValidationException`) reddeder. | `test/domain/game_engine_test.dart` | Doğrulandı (PASS) |
| + | **Composite, Adapter & UI Smoke** | `TaskGroup` yüzdeleri dinamik hesaplanır; `QrPayloadAdapter` (`QR:`, `campusquest://station/`) ve `ManualCodeEntryAdapter` aynı akışı çalıştırır; `CampusQuestApp` ana ekranı hatasız açılır. | `test/domain/game_engine_test.dart`, `test/widget_test.dart` | Doğrulandı (PASS) |

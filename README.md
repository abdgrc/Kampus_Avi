# Campus Quest — Protokol: Sessiz Kampüs

**Kampüs Görev Avı (Protokol: Sessiz Kampüs)**, üniversite kampüsünde fiziksel istasyon QR kodlarını tarayarak (veya masaüstü/emülatör ortamında istasyon kodlarını elle girerek) ilerlenen, tamamen çevrimdışı (**offline-first**) çalışan, retro 16-bit karanlık gizem RPG atmosferine sahip bir Flutter uygulamasıdır.

---

## 1. Senaryo ve Oyun Mekaniği

- **Hikâye:** Kampüste her gece saat 02:00'de yaşanan elektrik kesintileri, kaybolan akademisyenler ve gizli bir e-posta ihbarı üzerinden ilerleyen 5 istasyonlu gizem senaryosu; finalde **EKO-2026 Yapay Zeka Çekirdeği** aydınlanmasıyla sonuçlanır.
- **Paralel Önkoşul Akışı:** `T1 -> (T2 ve T3 paralel) -> T4 -> T5`
- **Puanlama Formülü:** `Görev Puanı = max(0, 100 - 10 * H - 5 * W)`
  - `H`: Görevde açılan tekil ipucu sayısı (tekrar açılan ipucu ek ceza uygulamaz).
  - `W`: Görev tamamlanmadan önceki yanlış cevap sayısı.
  - Maksimum toplam puan: **500** (`5 x 100`).
- **6 Zorunlu Ekran:** Ana Ekran (`HomeView`), T0 Giriş Hikâyesi (`IntroStoryView`), Görev Haritası (`QuestMapView`), QR Tarama & Elle Kod Girişi (`QrScannerView`), Görev Detay & İpucu (`TaskDetailView`), İpucu Günlüğü (`ClueLogView`) ve Final Aydınlanma & Oturum Geçmişi (`ResultsHistoryView`).

---

## 2. Teknoloji Yığını ve Paket Sürümleri

| Bileşen / Paket | Sürüm | Kullanım Amacı |
|---|---|---|
| **Flutter / Dart SDK** | Dart `^3.11.4` | Çapraz platform uygulama çatısı (Android, iOS, Windows) |
| `sqflite` | `^2.4.2+1` | Android / iOS yerel SQLite kalıcılığı |
| `sqflite_common_ffi` | `^2.4.0+3` | Windows/Linux/macOS masaüstü ve in-memory SQLite entegrasyon testleri |
| `path` | `^1.9.1` | Platform bağımsız veritabanı dosya yolu birleştirme |
| `path_provider` | `^2.1.6` | Yerel uygulama dizini erişimi |
| `mobile_scanner` | `^7.5.1` | Mobil cihazlarda canlı kamera QR kod taraması |
| `google_fonts` | `^8.2.1` | Türkçe karakter destekli retro piksel yazı tipi (`Pixelify Sans`) |
| `audioplayers` | `^6.7.1` | Atmosfer ve etkileşim ses efektleri (AppBar Sessize Al destekli) |
| `flutter_lints` | `^6.0.0` | Statik kod analizi ve Dart/Flutter kalite kuralları |

---

## 3. Mimari ve Uygulanan Tasarım Desenleri

### MVVM + Katmanlı Mimari (`lib/`)
- **`lib/domain/` (Saf Dart — Flutter ve SQLite import'u yasaktır):** Varlıklar (`QuestTask`, `GameSession`), servisler (`GameEngineService`), GoF tasarım desenleri ve `GameSessionRepository` arayüzü.
- **`lib/data/`:** SQLite veritabanı yöneticisi (`AppDatabase`), somut repository (`SqliteGameSessionRepository`) ve çevrimdışı senaryo verisi (`buildSilentCampusScenario`).
- **`lib/presentation/`:** `GameViewModel` (`ChangeNotifier` + Observer), retro piksel tema (`PixelTheme`), özel atmosfer bileşenleri (`PixelDialogueBox`, `AtmosphericBackdrop`, `LightningOverlay`, `AudioController`) ve 6 zorunlu ekran.

### Repository Pattern (Kalıcılık)
- **`GameSessionRepository`** (`lib/domain/repositories/game_session_repository.dart`): Oturum kaydetme, aktif oturumu geri yükleme, oturum geçmişi ve aktif oturumları arşivleme sözleşmesi.
- **`SqliteGameSessionRepository`** (`lib/data/repositories/sqlite_game_session_repository.dart`): `game_sessions`, `task_progress` ve `discovered_clues` tablolarına `FOREIGN KEY` korumalı tek atomik `transaction` ile kalıcı kayıt yapar.
- **`InMemoryGameSessionRepository`** (`test/domain/game_engine_test.dart`): Hızlı ve izole birim testleri için bellek içi sahte uygulama.

### GoF Tasarım Desenleri (4 Zorunlu + 1 Bonus)
1. **Builder (Yaratımsal) — `ScenarioBuilder` (`lib/domain/patterns/builder/scenario_builder.dart`):**
   - Senaryoyu fluent arayüzle oluşturur; `build()` aşamasında boş zorunlu alanları, yinelenen görev ID'lerini, büyük/küçük harf duyarsız yinelenen istasyon kodlarını, bilinmeyen önkoşulları, öz-bağımlılığı ve **3 renkli DFS** ile döngüsel bağımlılıkları (`ScenarioValidationException`) reddeder.
2. **Composite (Yapısal) — `QuestComponent`, `TaskLeaf`, `TaskGroup` (`lib/domain/patterns/composite/quest_component.dart`):**
   - Tekil görevleri ve adlandırılmış görev gruplarını (*Gölgedeki İzler*, *Büyük Yüzleşme*) ortak sözleşme üzerinden yöneterek tamamlanma yüzdelerini dinamik hesaplar. Grup üyeliği önkoşul grafından bağımsızdır.
3. **State (Davranışsal) — `TaskState`, `LockedState`, `ReadyState`, `InProgressState`, `CompletedState` (`lib/domain/patterns/state/task_state.dart`):**
   - Görevin yaşam döngüsündeki izin verilen ve yasaklanan aksiyonları (tarama, ipucu açma, cevap gönderme, ödül ve ipucu idempotency) `if-else` yığınları olmadan durum sınıflarına ayırır.
4. **Observer (Davranışsal) — `GameEventPublisher`, `GameEventListener`, `GameEvent` (`lib/domain/patterns/observer/game_event.dart`):**
   - `TaskStartedEvent`, `HintUsedEvent`, `WrongAnswerEvent`, `TaskCompletedEvent` ve `ScenarioCompletedEvent` olaylarını **yalnızca başarılı kalıcı kayıt (SQLite) sonrasında** yayımlar; `GameViewModel` arayüz durumunu bu olaylarla günceller (bağımsız puan eklemez).
5. **Adapter (Yapısal — Bonus / Çapraz Platform) — `StationCodeInputAdapter` (`lib/domain/patterns/adapter/station_code_adapter.dart`):**
   - Kamera QR verilerini (`QrPayloadAdapter`: `IKCU-ST-01`, `QR: IKCU-ST-01`, `campusquest://station/IKCU-ST-01`) ve masaüstü/emülatör elle girişini (`ManualCodeEntryAdapter`) tek bir `StationScanResult` domain sözleşmesine uyarlar.

---

## 4. Kurulum, Test ve Çalıştırma

### Önkoşullar
- Flutter SDK (Dart `^3.11.4` destekli)
- Windows masaüstü testi için Visual Studio C++ masaüstü araç takımı veya Android için Android SDK / emülatör

### 1. Bağımlılıkları Yükleme
```bash
flutter pub get
```

### 2. Statik Analiz ve Otomatik Testler
```bash
flutter analyze
flutter test
```
Test kapsamı:
- `test/domain/game_engine_test.dart`: 6 zorunlu kabul kontrolü, Composite yüzdeleri, Builder graf bütünlüğü ve Adapter testleri.
- `test/data/sqlite_repository_test.dart`: `sqflite_common_ffi` ile gerçek in-memory SQLite kalıcılık, arşivleme ve uçtan uca `T1 -> T3 -> T2 -> T4 -> T5` entegrasyon testleri.
- `test/widget_test.dart`: `CampusQuestApp` ana ekran başlatma smoke testi.

### 3. Uygulamayı Çalıştırma
- **Windows Masaüstü (elle istasyon kodu girişiyle tam test):**
  ```bash
  flutter run -d windows
  ```
- **Android Emülatör veya Fiziksel Cihaz (canlı kamera QR tarama + elle giriş):**
  ```bash
  flutter run -d android
  ```

### 4. Gösterim Materyalleri
- **Çevrimdışı QR İstasyon Kartları:** `demo_materials/qr_station_cards.html` dosyasını herhangi bir tarayıcıda açarak ekrandan okutabilir veya **Kartları Yazdır** butonuyla A4 çıktısı alabilirsiniz (5 geçerli istasyon + 1 geçersiz test QR kartı `INVALID-QR-999`).
- **Öğretim Elemanı Cevap Anahtarı:** `demo_materials/answer_key.md`

---

## 5. Yapay Zekâ Desteği Kullanım Beyanı

Bu projenin geliştirme sürecinde mimari planlama, tasarım desenlerinin (Builder, Composite, State, Observer, Adapter, Repository) taslak kod üretimi, birim/entegrasyon test senaryolarının yazımı, retro piksel-art UI bileşenlerinin uygulanması ve dokümantasyon düzenlemesi aşamalarında yapay zekâ kodlama asistanından (**Google Antigravity / Gemini**) destek alınmıştır.

Üretilen tüm kodlar, iş kuralları, puanlama formülü, SQLite şeması, QR kod üretimi ve 6 zorunlu kabul kontrolü öğrenci tarafından incelenmiş, `flutter analyze` ve `flutter test` komutlarıyla doğrulanarak projeye entegre edilmiştir.

---

## 6. Kaynakça

- Gamma, E., Helm, R., Johnson, R., & Vlissides, J. (1994). *Design Patterns: Elements of Reusable Object-Oriented Software*. Addison-Wesley.
- Flutter Documentation — *App Architecture & MVVM Guide*: https://docs.flutter.dev/app-architecture
- `sqflite` & `sqflite_common_ffi` Official Documentation: https://pub.dev/packages/sqflite_common_ffi
- `mobile_scanner` Official Documentation: https://pub.dev/packages/mobile_scanner
- `google_fonts` (Pixelify Sans) & `audioplayers` Documentation: https://pub.dev/packages/google_fonts, https://pub.dev/packages/audioplayers
- ISO/IEC 18004:2015 — *Information technology — Automatic identification and data capture techniques — QR Code bar code symbology specification*.

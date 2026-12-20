import '../entities/game_session.dart';
import '../patterns/builder/scenario_builder.dart';

/// Repository Pattern - Domain Arayüzü.
/// Oyun oturumlarının, görev ilerlemelerinin ve ipucu günlüğünün
/// kalıcı olarak saklanmasını soyutlar (SQLite veya InMemory olabilir).
abstract class GameSessionRepository {
  /// Bir oyun oturumunu (görev durumları, puanlar, ipuçları dahil) kaydeder veya günceller.
  Future<void> saveSession(GameSession session);

  /// Verilen senaryo için devam eden (aktif) oturumu geri yükler.
  /// Aktif oturum yoksa null döner.
  Future<GameSession?> getActiveSession(Scenario scenario);

  /// Verilen senaryoya ait tüm oturum geçmişini (en yeniden en eskiye) döndürür.
  Future<List<GameSession>> getSessionHistory(Scenario scenario);

  /// Yeni bir oyun başlatılırken mevcut aktif oturumları pasif (arşivlenmiş) duruma alır.
  /// Böylece önceki sonuçlar geçmiş olarak korunur.
  Future<void> archiveActiveSessions(String scenarioId);
}

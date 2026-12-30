import 'package:agri_ortak/agri_ortak.dart';

import '../auth/auth_session.dart';

/// Kaydın ait olduğu bölüm; adlar API'dekilerle eşleşir.
enum AuditModule {
  announcements('Duyurular', 'Duyuru'),
  news('Haberler', 'Haber'),
  events('Etkinlikler', 'Etkinlik'),
  tenders('İhaleler', 'İhale'),
  obituaries('Vefat ilanları', 'Vefat ilanı'),
  pharmacies('Eczaneler', 'Eczane'),
  dutyDays('Nöbetler', 'Nöbet'),
  busRoutes('Otobüs hatları', 'Otobüs hattı'),
  applicationGuides('Başvuru rehberi', 'Başvuru rehberi'),
  requests('Beyaz Masa', 'Beyaz Masa talebi'),
  notifications('Bildirimler', 'Bildirim'),
  neighborhoods('Mahalle durumu', 'Mahalle durumu'),
  users('Kullanıcılar', 'Kullanıcı'),
  sessions('Giriş ve şifre', 'Oturum');

  const AuditModule(this.label, this.singular);

  final String label;
  final String singular;

  /// Cümle içinde kullanılan ad. Dart "İ" harfini doğru küçültmez.
  String get singularLower => singular.replaceAll('İ', 'i').toLowerCase();
}

enum AuditAction {
  created,
  updated,
  imported,
  published,
  unpublished,
  deleted,
  sent,
  viewed,
  passwordReset,
  passwordChanged,
  signedIn,
  signInFailed,
}

class AuditLog {
  const AuditLog({
    required this.id,
    required this.createdAt,
    required this.userName,
    required this.module,
    required this.action,
    required this.targetName,
    required this.detail,
  });

  factory AuditLog.fromJson(Map<String, dynamic> json) => AuditLog(
        id: json['id'] as int,
        createdAt: TurkeyTime.parse(json['createdAt'] as String),
        userName: json['userName'] as String,
        module: AuditModule.values.byName(json['module'] as String),
        action: AuditAction.values.byName(json['action'] as String),
        targetName: json['targetName'] as String?,
        detail: json['detail'] as String?,
      );

  final int id;

  /// Türkiye saati.
  final DateTime createdAt;
  final String userName;
  final AuditModule module;
  final AuditAction action;
  final String? targetName;
  final String? detail;

  /// Örnek: `Duyuru yayımladı`
  String get summary => switch (action) {
        AuditAction.created => '${module.singular} ekledi',
        AuditAction.updated => '${module.singular} düzenledi',
        AuditAction.imported => '${module.singular} tablosu yükledi',
        AuditAction.published => '${module.singular} yayımladı',
        AuditAction.unpublished => '${module.singular} yayından kaldırdı',
        AuditAction.deleted => '${module.singular} sildi',
        AuditAction.sent => '${module.singular} gönderdi',
        AuditAction.viewed => '${module.singular} görüntüledi',
        AuditAction.passwordReset => 'Kullanıcının şifresini sıfırladı',
        AuditAction.passwordChanged => 'Kendi şifresini değiştirdi',
        AuditAction.signedIn => 'Panele giriş yaptı',
        AuditAction.signInFailed => 'Hesaba giriş denemesi başarısız oldu',
      };

  /// Örnek: `Duyuru yayımladı: Su kesintisi`
  String get description =>
      targetName == null ? summary : '$summary: $targetName';
}

typedef AuditLogPage = ({List<AuditLog> items, bool hasMore});

/// İşlem kayıtları; yalnızca okunur.
class AuditLogRepository {
  const AuditLogRepository(this._session);

  final AuthSession _session;

  /// En yeni kayıt öncedir. [before] verilirse o kayıttan eskileri döndürür.
  /// [from] ve [to] Türkiye saatiyle gündür; ikisi de aralığa dahildir.
  Future<AuditLogPage> fetchPage({
    String? userId,
    AuditModule? module,
    DateTime? from,
    DateTime? to,
    AuditLog? before,
  }) async {
    final Map<String, dynamic> json = await _session.send(
      'GET',
      '/api/admin/audit-logs',
      query: {
        if (userId != null) 'userId': userId,
        if (module != null) 'module': module.name,
        if (from != null) 'from': DateFormatter.isoDate(from),
        if (to != null) 'to': DateFormatter.isoDate(to),
        if (before != null) 'before': '${before.id}',
      },
    ) as Map<String, dynamic>;
    return (
      items: [
        for (final Object? item in json['items'] as List<dynamic>)
          AuditLog.fromJson(item! as Map<String, dynamic>),
      ],
      hasMore: json['hasMore'] as bool,
    );
  }
}

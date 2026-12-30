import 'package:agri_ortak/agri_ortak.dart';

import '../audit_logs/audit_log_repository.dart';
import '../auth/auth_session.dart';

typedef DraftCount = ({AuditModule module, int count});
typedef DailyCount = ({DateTime date, int count});
typedef CategoryCount = ({RequestCategory category, int count});

/// 5 üzerinden ortalama ve puan sayısı.
typedef Satisfaction = ({double average, int count});

/// Ana sayfanın verisi. Kullanıcının yetkisi olmayan bölüm `null` gelir.
class Dashboard {
  const Dashboard({
    required this.content,
    required this.requests,
    required this.recentLogs,
  });

  factory Dashboard.fromJson(Map<String, dynamic> json) => Dashboard(
        content: switch (json['content']) {
          final Map<String, dynamic> content =>
            ContentDashboard.fromJson(content),
          _ => null,
        },
        requests: switch (json['requests']) {
          final Map<String, dynamic> requests =>
            RequestDashboard.fromJson(requests),
          _ => null,
        },
        recentLogs: switch (json['recentLogs']) {
          final List<dynamic> logs => [
              for (final Object? log in logs)
                AuditLog.fromJson(log! as Map<String, dynamic>),
            ],
          _ => null,
        },
      );

  final ContentDashboard? content;
  final RequestDashboard? requests;
  final List<AuditLog>? recentLogs;
}

class ContentDashboard {
  const ContentDashboard({
    required this.drafts,
    required this.upcomingEvents,
    required this.missingDuties,
  });

  factory ContentDashboard.fromJson(Map<String, dynamic> json) =>
      ContentDashboard(
        drafts: [
          for (final dynamic draft in json['drafts'] as List<dynamic>)
            (
              module: AuditModule.values.byName(draft['module'] as String),
              count: draft['count'] as int,
            ),
        ],
        upcomingEvents: json['upcomingEvents'] as int,
        missingDuties: [
          for (final Object? date in json['missingDuties'] as List<dynamic>)
            DateTime.parse(date! as String),
        ],
      );

  /// Yalnızca taslağı olan modüller.
  final List<DraftCount> drafts;
  final int upcomingEvents;

  /// Bugün ve yarından, nöbetçi eczanesi girilmemiş olanlar.
  final List<DateTime> missingDuties;

  int get draftTotal => drafts.fold(0, (sum, draft) => sum + draft.count);
}

class RequestDashboard {
  const RequestDashboard({
    required this.newCount,
    required this.inProgress,
    required this.overdue,
    required this.overdueDays,
    required this.satisfaction,
    required this.daily,
    required this.categories,
  });

  factory RequestDashboard.fromJson(Map<String, dynamic> json) =>
      RequestDashboard(
        newCount: json['new'] as int,
        inProgress: json['inProgress'] as int,
        overdue: json['overdue'] as int,
        overdueDays: json['overdueDays'] as int,
        satisfaction: switch (json['satisfaction']) {
          {'average': final num average, 'count': final int count} => (
              average: average.toDouble(),
              count: count,
            ),
          _ => null,
        },
        daily: [
          for (final dynamic day in json['daily'] as List<dynamic>)
            (
              date: DateTime.parse(day['date'] as String),
              count: day['count'] as int,
            ),
        ],
        categories: [
          for (final dynamic item in json['categories'] as List<dynamic>)
            (
              category:
                  RequestCategory.values.byName(item['category'] as String),
              count: item['count'] as int,
            ),
        ],
      );

  final int newCount;
  final int inProgress;

  /// [overdueDays] günden uzun süredir sonuçlanmayan talepler.
  final int overdue;
  final int overdueDays;

  /// Vatandaşların verdiği bütün puanlar; hiç puan yoksa `null`.
  final Satisfaction? satisfaction;

  /// Son 30 gün, eskiden yeniye.
  final List<DailyCount> daily;

  /// Aynı günlerin konulara dağılımı, çoktan aza.
  final List<CategoryCount> categories;

  int get recentTotal => daily.fold(0, (sum, day) => sum + day.count);
}

class DashboardRepository {
  const DashboardRepository(this._session);

  final AuthSession _session;

  Future<Dashboard> fetch() async {
    final Object? json = await _session.send('GET', '/api/admin/dashboard');
    return Dashboard.fromJson(json! as Map<String, dynamic>);
  }
}

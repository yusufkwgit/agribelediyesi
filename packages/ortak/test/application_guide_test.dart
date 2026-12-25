import 'package:agri_ortak/agri_ortak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rehber okunur; eksik alanlar null kalır', () {
    final ApplicationGuide guide = ApplicationGuide.fromJson(const {
      'id': 'r1',
      'title': 'Nikah',
      'summary': null,
      'phone': null,
      'onlineUrl': 'https://ornek.test/a',
      'updatedAt': '2026-12-25T10:00:00Z',
      'sections': [
        {'title': 'Belgeler', 'body': '- Kimlik'},
      ],
    });
    expect(guide.onlineUrl, Uri.parse('https://ornek.test/a'));
    expect(guide.phone, isNull);
    expect(guide.updatedAt.toUtc(), DateTime.utc(2026, 12, 25, 10));
    expect(guide.sections.single.toJson(), {
      'title': 'Belgeler',
      'body': '- Kimlik',
    });
  });

  test('metin satırlara ve maddelere ayrılır', () {
    const GuideSection section = GuideSection(
      title: 'x',
      body: 'Şunlar gerekir:\r\n- Kimlik\n\n  • Tapu\n-\n-30 gün\n- ',
    );
    expect(section.lines, [
      (text: 'Şunlar gerekir:', isBullet: false),
      (text: 'Kimlik', isBullet: true),
      (text: 'Tapu', isBullet: true),
      (text: '-', isBullet: false),
      (text: '-30 gün', isBullet: false),
      (text: '-', isBullet: false),
    ]);
  });
}

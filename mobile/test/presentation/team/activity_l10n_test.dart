import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  ActivityText past(ActivityKind k, [String? arg]) => ActivityText(k, arg: arg);
  ActivityText now(ActivityKind k, [String? arg]) =>
      ActivityText(k, arg: arg, tense: ActivityTense.present);

  // (tür, arg, geçmiş, şimdiki)
  final rows = <(ActivityKind, String?, String, String)>[
    (
      ActivityKind.webSearch,
      'flutter pdf',
      "Web'de arama yaptı: flutter pdf",
      "Web'de arama yapıyor: flutter pdf",
    ),
    (
      ActivityKind.webFetch,
      'pub.dev',
      'Sayfa okudu: pub.dev',
      'Sayfa okuyor: pub.dev',
    ),
    (
      ActivityKind.fileRead,
      'a_test.dart',
      'a_test.dart dosyasını okudu',
      'a_test.dart dosyasını okuyor',
    ),
    (
      ActivityKind.fileWrite,
      'note_list_test.dart',
      'note_list_test.dart dosyasını yazdı',
      'note_list_test.dart dosyasını yazıyor',
    ),
    (
      ActivityKind.fileEdit,
      'main.dart',
      'main.dart dosyasını düzenledi',
      'main.dart dosyasını düzenliyor',
    ),
    (
      ActivityKind.fileSearch,
      null,
      'Dosyalarda arama yaptı',
      'Dosyalarda arama yapıyor',
    ),
    (
      ActivityKind.testsRun,
      null,
      'Testleri çalıştırdı',
      'Testleri çalıştırıyor',
    ),
    (ActivityKind.analyzeRun, null, 'Kodu denetledi', 'Kodu denetliyor'),
    (
      ActivityKind.projectCreated,
      null,
      'Flutter projesini kurdu',
      'Flutter projesini kuruyor',
    ),
    (
      ActivityKind.packagesFetched,
      null,
      'Paketleri indirdi',
      'Paketleri indiriyor',
    ),
    (
      ActivityKind.packagesVerified,
      null,
      'Paketler indirildi',
      'Paketler indirildi',
    ),
    (
      ActivityKind.codeFormatted,
      null,
      'Kodu biçimlendirdi',
      'Kodu biçimlendiriyor',
    ),
    (
      ActivityKind.commandRun,
      'git status',
      'Komut çalıştırdı: git status',
      'Komut çalıştırıyor: git status',
    ),
    (
      ActivityKind.denied,
      'Bash',
      'Bir komut reddedildi: Bash',
      'Bir komut reddedildi: Bash',
    ),
    (ActivityKind.testsPassed, null, 'Testler geçti', 'Testler geçti'),
    (ActivityKind.testsFailed, null, 'Testler başarısız', 'Testler başarısız'),
    (
      ActivityKind.analyzePassed,
      null,
      'Kod denetimi temiz',
      'Kod denetimi temiz',
    ),
    (
      ActivityKind.analyzeFailed,
      null,
      'Kod denetimi başarısız',
      'Kod denetimi başarısız',
    ),
    (
      ActivityKind.stageFinished,
      'research',
      'Araştırmayı bitirdi',
      'Araştırmayı bitirdi',
    ),
    (ActivityKind.stageFinished, 'scope', 'Kapsamı yazdı', 'Kapsamı yazdı'),
    (
      ActivityKind.stageFinished,
      'develop',
      'Geliştirmeyi bitirdi',
      'Geliştirmeyi bitirdi',
    ),
    (
      ActivityKind.stageFinished,
      'review',
      'İncelemeyi bitirdi',
      'İncelemeyi bitirdi',
    ),
    (
      ActivityKind.awaitingGate,
      'kapsam',
      'Kararını bekliyor: kapsam',
      'Kararını bekliyor: kapsam',
    ),
    (
      ActivityKind.awaitingGate,
      'birlestirme',
      'Kararını bekliyor: birleştirme',
      'Kararını bekliyor: birleştirme',
    ),
    (
      ActivityKind.userApproved,
      'kapsam',
      'Kapsamı onayladın',
      'Kapsamı onayladın',
    ),
    (
      ActivityKind.userApproved,
      'birlestirme',
      'Birleştirmeyi onayladın',
      'Birleştirmeyi onayladın',
    ),
    (
      ActivityKind.userRejected,
      'kapsam',
      'Kapsamı reddettin',
      'Kapsamı reddettin',
    ),
    (
      ActivityKind.userRejected,
      'birlestirme',
      'Birleştirmeyi reddettin',
      'Birleştirmeyi reddettin',
    ),
    (ActivityKind.stageFinished, 'plan', 'Planı yazdı', 'Planı yazdı'),
    (
      ActivityKind.specWritten,
      'Ödendi işaretleme',
      'Görev tanımını yazdı: Ödendi işaretleme',
      'Görev tanımını yazdı: Ödendi işaretleme',
    ),
    (
      ActivityKind.specWritten,
      null,
      'Görev tanımını yazdı',
      'Görev tanımını yazdı',
    ),
    (
      ActivityKind.featureMerged,
      'Fatura ekleme',
      'Fatura ekleme birleştirildi',
      'Fatura ekleme birleştirildi',
    ),
    (
      ActivityKind.awaitingGate,
      'plan',
      'Kararını bekliyor: plan',
      'Kararını bekliyor: plan',
    ),
    (ActivityKind.userApproved, 'plan', 'Planı onayladın', 'Planı onayladın'),
    (ActivityKind.userRejected, 'plan', 'Planı reddettin', 'Planı reddettin'),
    (
      ActivityKind.userRevised,
      'CSV dışa aktarmayı çıkar.',
      'Düzeltme istedin · CSV dışa aktarmayı çıkar.',
      'Düzeltme istedin · CSV dışa aktarmayı çıkar.',
    ),
    (ActivityKind.userRevised, null, 'Düzeltme istedin', 'Düzeltme istedin'),
    (ActivityKind.raw, 'İlk ekran hazır', 'İlk ekran hazır', 'İlk ekran hazır'),
  ];

  test('her ActivityKind en az bir satırla örtülür', () {
    expect(rows.map((r) => r.$1).toSet(), ActivityKind.values.toSet());
  });

  for (final (kind, arg, pastText, nowText) in rows) {
    test('${kind.name} ${arg ?? ''}: rolsüz', () {
      expect(activitySentence(l, past(kind, arg)), pastText);
      expect(activitySentence(l, now(kind, arg)), nowText);
    });
  }

  group('rol ile', () {
    String withRole(ActivityText a) =>
        activitySentence(l, a, role: 'Geliştirici');

    test('cümlenin ilk harfi küçülür', () {
      expect(
        withRole(now(ActivityKind.testsRun)),
        'Geliştirici testleri çalıştırıyor',
      );
      expect(
        withRole(past(ActivityKind.fileSearch)),
        'Geliştirici dosyalarda arama yaptı',
      );
      expect(
        withRole(past(ActivityKind.stageFinished, 'review')),
        'Geliştirici incelemeyi bitirdi',
      );
    });

    test('Türkçe I harfi ı olur', () {
      expect(
        withRole(past(ActivityKind.raw, 'Isınma turu bitti')),
        'Geliştirici ısınma turu bitti',
      );
    });

    test('maddenin adıyla başlayan birleştirme cümlesi ada dokunmaz', () {
      expect(
        activitySentence(
          l,
          past(ActivityKind.featureMerged, 'Ödendi işaretleme'),
          role: 'Köprü',
        ),
        'Köprü Ödendi işaretleme birleştirildi',
      );
      expect(
        activitySentence(
          l,
          past(ActivityKind.specWritten, 'Ödendi işaretleme'),
          role: 'Mimar',
        ),
        'Mimar görev tanımını yazdı: Ödendi işaretleme',
      );
    });

    test('dosya adıyla başlayan cümle dosya adına dokunmaz', () {
      expect(
        withRole(now(ActivityKind.fileWrite, 'README.md')),
        'Geliştirici README.md dosyasını yazıyor',
      );
      expect(
        withRole(now(ActivityKind.fileRead, 'Package.json')),
        'Geliştirici Package.json dosyasını okuyor',
      );
    });

    test('ham metin: kısaltma bozulmaz, küçük harfli ham metin aynen', () {
      expect(
        withRole(past(ActivityKind.raw, 'API anahtarı eklendi')),
        'Geliştirici API anahtarı eklendi',
      );
      expect(
        withRole(past(ActivityKind.raw, 'ilk ekranın testlerini yazıyor')),
        'Geliştirici ilk ekranın testlerini yazıyor',
      );
      expect(
        withRole(past(ActivityKind.raw, 'İlk ekranın testlerini yazıyor')),
        'Geliştirici ilk ekranın testlerini yazıyor',
      );
    });

    test('Web başlığı küçülür', () {
      expect(
        withRole(past(ActivityKind.webSearch, 'x')),
        "Geliştirici web'de arama yaptı: x",
      );
    });
  });

  test('komut tam 40 karakterse kısaltılmış olabilir: üç nokta eklenir', () {
    final forty = 'a' * 40;
    expect(
      activitySentence(l, past(ActivityKind.commandRun, forty)),
      'Komut çalıştırdı: $forty…',
    );
  });
}

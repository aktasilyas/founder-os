// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Founder OS';

  @override
  String get greeting => 'Merhaba';

  @override
  String greetingNamed(String name) {
    return 'Merhaba $name';
  }

  @override
  String get navToday => 'Bugün';

  @override
  String get navIdeas => 'Fikirler';

  @override
  String get navProjects => 'Projeler';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get navCapture => 'Fikir yakala';

  @override
  String get notReady => 'Bu bölüm henüz hazır değil.';

  @override
  String get counterResearching => 'Araştırmada';

  @override
  String get counterPool => 'Havuzda';

  @override
  String get counterDecided => 'Karar';

  @override
  String researchingRatio(int count, int max) {
    return '$count/$max';
  }

  @override
  String get researchingNow => 'Şu an araştırmada';

  @override
  String get sectionPool => 'Havuz';

  @override
  String get emptyPool => 'Havuz boş. Aklındaki fikri + ile yaz.';

  @override
  String cooldownChip(int hours) {
    return '$hours sa sonra';
  }

  @override
  String get statusPool => 'Havuzda';

  @override
  String get statusResearching => 'Araştırmada';

  @override
  String get statusGo => 'Go';

  @override
  String get statusNoGo => 'No-go';

  @override
  String get statusParked => 'Park';

  @override
  String get importanceLegend => 'Önem';

  @override
  String get importanceLow => 'Düşük';

  @override
  String get importanceMedium => 'Orta';

  @override
  String get importanceHigh => 'Yüksek';

  @override
  String importanceSemantics(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'düşük',
      'medium': 'orta',
      'high': 'yüksek',
      'other': '',
    });
    return 'Önem: $_temp0';
  }

  @override
  String get captureTitle => 'Yeni fikir';

  @override
  String get captureTitleHint => 'Tek satır yeter. Ayrıntıyı sonra eklersin.';

  @override
  String get captureAddPitch => 'Açıklama ekle';

  @override
  String get capturePitchHint => 'Tek cümlelik açıklama';

  @override
  String get capturePoolInfo =>
      'Havuzda 24 saat bekler, sonra araştırmaya alınabilir.';

  @override
  String get captureSubmit => 'Havuza at';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get firstRunTitle => 'İlk fikrini yaz';

  @override
  String get firstRunBody =>
      'Fikir önce havuza girer, 24 saat bekler, sonra araştırılır. Karar hep sende.';

  @override
  String get firstRunAction => 'Fikir yakala';

  @override
  String get firstRunStepCapture => 'Yakala';

  @override
  String get firstRunStepResearch => 'Araştır';

  @override
  String get firstRunStepDecide => 'Karar ver';

  @override
  String get startResearch => 'Araştırmaya al';

  @override
  String get decide => 'Karar ver';

  @override
  String cooldownBox(int hours) {
    return '$hours saat sonra araştırmaya alınabilir';
  }

  @override
  String pooledAtLine(String when) {
    return 'Havuza girdi: $when';
  }

  @override
  String whenToday(String time) {
    return 'bugün $time';
  }

  @override
  String whenYesterday(String time) {
    return 'dün $time';
  }

  @override
  String get history => 'Geçmiş';

  @override
  String get evCaptured => 'Fikir yakalandı';

  @override
  String evImportance(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'düşük',
      'medium': 'orta',
      'high': 'yüksek',
      'other': '',
    });
    return 'Önem değişti: $_temp0';
  }

  @override
  String get evResearch => 'Araştırmaya alındı';

  @override
  String evOverride(String rule, String reason) {
    return '$rule gerekçeyle aşıldı: $reason';
  }

  @override
  String evDecided(String verdict) {
    return 'Karar: $verdict';
  }

  @override
  String evReopened(String reason) {
    return 'Havuza geri alındı: $reason';
  }

  @override
  String get reopen => 'Havuza geri al';

  @override
  String get reopenBody =>
      'Fikir havuza döner ve 24 saat bekleme yeniden başlar.';

  @override
  String get reopenReasonLabel => 'Neden geri alıyorsun?';

  @override
  String get reopenSubmit => 'Geri al';

  @override
  String get ruleWait => 'Bekle';

  @override
  String get ruleOverride => 'Gerekçeyle aş';

  @override
  String get ruleReasonLabel => 'İstisna gerekçesi';

  @override
  String get ruleReasonHint => 'Örn. rakip dün çıktı, beklemek pahalı…';

  @override
  String get ruleOverrideNote => 'İstisna olay kaydına yazılır.';

  @override
  String get ruleK1Title => 'Araştırmada zaten bir fikir var';

  @override
  String get ruleK2Title => 'İki aktif proje var';

  @override
  String get ruleK3Title => 'Kabul edilmiş araştırma dosyası yok';

  @override
  String get ruleK4Title => 'Bu fikir havuzda yeni';

  @override
  String ruleK5Title(int days) {
    return 'Bir projede $days gündür kanıt yok';
  }

  @override
  String get ruleK5TitleNoEvidence => 'Bir projede hiç kanıt yok';

  @override
  String get ruleK1Body =>
      'Aynı anda tek fikir araştırılır. Önce onu karara bağla.';

  @override
  String get ruleK2Body =>
      'Yeni proje için birini duraklat. Üçüncü proje ilk ikisini yavaşlatır.';

  @override
  String get ruleK3Body =>
      'Go kararı araştırmaya dayanır. No-go ve park her zaman serbest.';

  @override
  String ruleK4Body(int hours) {
    return '$hours saat sonra araştırmaya alınabilir. Bekleme, hevesi gerçek ihtiyaçtan ayırmak için var.';
  }

  @override
  String get ruleK5Body =>
      'Yeni araştırma başlamadan önce o işi ilerlet ya da dürüstçe duraklat.';

  @override
  String get ruleGoToIdea => 'Fikre git';

  @override
  String get violationK1 =>
      'Araştırmada zaten bir fikir var. Önce onu karara bağla.';

  @override
  String get violationK2 =>
      'İki aktif proje var. Yeni proje için birini duraklat.';

  @override
  String get violationK3 =>
      'Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.';

  @override
  String violationK4(int hours) {
    return 'Bu fikir havuzda yeni. $hours saat sonra araştırmaya alınabilir.';
  }

  @override
  String violationK5(int days) {
    return 'Aktif bir projede $days gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.';
  }

  @override
  String get violationK5NoEvidence =>
      'Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.';

  @override
  String get decisionTitle => 'Bu fikir yapılmalı mı?';

  @override
  String get decisionVerdictLegend => 'Karar';

  @override
  String get decisionRationaleLabel => 'Gerekçe';

  @override
  String get decisionRationaleHint => 'Örn. üç rakibin hiçbiri mobilde değil…';

  @override
  String get decisionOwnWords => 'Kendi cümlenle yaz. Öneriden kopyalanmaz.';

  @override
  String get decisionRejectedLabel => 'Reddedilen alternatif';

  @override
  String get decisionRejectedHint => 'Örn. önce yalnızca web sürümü…';

  @override
  String get decisionRevisitLabel => 'Yeniden bakma tarihi';

  @override
  String get decisionRevisitPick => 'Tarih seç (isteğe bağlı)';

  @override
  String get decisionSubmit => 'Kararı kaydet';

  @override
  String get goOnlyFromResearch =>
      'Go kararı yalnızca araştırmadaki fikre verilir.';

  @override
  String get decidedTitle => 'Karara bağlanan';

  @override
  String get filterAll => 'Tümü';

  @override
  String get queued => 'sırada';

  @override
  String tagWithNote(String tag, String note) {
    return '$tag · $note';
  }

  @override
  String revisitLine(String date) {
    return 'Yeniden bak: $date';
  }

  @override
  String revisitOn(String date) {
    return '$date tarihinde yeniden bak';
  }

  @override
  String get emptyDecided => 'Henüz karara bağlanan fikir yok.';

  @override
  String get decisionCardTitle => 'Karar';

  @override
  String get staleIdea => 'Bu fikir başka yerde değişti.';

  @override
  String get refresh => 'Yenile';

  @override
  String unexpectedError(String code) {
    return 'Bir şey ters gitti ($code).';
  }

  @override
  String get fieldErrorTitle => 'Başlık 1-120 karakter olmalı.';

  @override
  String get fieldErrorRationale => 'Gerekçe boş olamaz.';

  @override
  String get fieldErrorRejected => 'Go kararında reddedilen alternatifi yaz.';

  @override
  String get fieldErrorReason => 'Gerekçe boş olamaz.';

  @override
  String get ideaDetailTitle => 'Fikir';

  @override
  String whenDate(String date, String time) {
    return '$date $time';
  }

  @override
  String historyToday(String time) {
    return 'Bugün $time';
  }

  @override
  String historyYesterday(String time) {
    return 'Dün $time';
  }

  @override
  String get back => 'Geri';
}

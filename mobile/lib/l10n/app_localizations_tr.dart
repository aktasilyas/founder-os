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
  String get evBriefSubmitted => 'Araştırma dosyası geldi';

  @override
  String get evBriefAccepted => 'Araştırma dosyası kabul edildi';

  @override
  String get evBriefRejected => 'Araştırma dosyası reddedildi';

  @override
  String evBriefRejectedReason(String reason) {
    return 'Araştırma dosyası reddedildi: $reason';
  }

  @override
  String evEvidenceAdded(String polarity) {
    String _temp0 = intl.Intl.selectLogic(polarity, {
      'supports': 'destekler',
      'contradicts': 'çelişir',
      'other': '',
    });
    return 'Kanıt eklendi: $_temp0';
  }

  @override
  String evEvidenceImported(int added, int skipped) {
    return 'Dosyadan aktarıldı: $added kanıt eklendi, $skipped atlandı';
  }

  @override
  String evHypothesisAdded(String kind) {
    return 'Hipotez eklendi: $kind';
  }

  @override
  String get evExperimentAdded => 'Deney açıldı';

  @override
  String evExperimentResult(String source) {
    return 'Deney sonucu yazıldı: $source';
  }

  @override
  String hypothesisKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'icp': 'Hedef müşteri',
      'problem': 'Sorun',
      'channel': 'Kanal',
      'price': 'Fiyat',
      'willingness_to_pay': 'Ödeme isteği',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get hypothesisSheetTitle => 'Hipotez ekle';

  @override
  String get hypothesisKindLegend => 'Tür';

  @override
  String get hypothesisStatementLabel => 'Hipotez';

  @override
  String get hypothesisStatementHint => 'Kim, neyi, neden yapacak?';

  @override
  String get hypothesisImmutable => 'Hipotez kaydedilince değişmez.';

  @override
  String get hypothesisSubmit => 'Hipotezi kaydet';

  @override
  String get hypothesisStatementInvalid =>
      'Hipotez 1–280 karakter olmalı; denetim karakteri içeremez.';

  @override
  String get experimentSectionTitle => 'Deney';

  @override
  String get hypothesisAdd => 'Hipotez ekle';

  @override
  String get hypothesisEmpty =>
      'Henüz hipotez yok. Fikrin tutması için neyin doğru olması gerektiğini yaz.';

  @override
  String get experimentAdd => 'Deney aç';

  @override
  String get experimentEmpty => 'Bu hipotez henüz denenmedi.';

  @override
  String experimentMeta(String metric, String date) {
    return '$metric · Son gün $date';
  }

  @override
  String experimentRowSemantics(String tag, String metric, String date) {
    return '$tag, $metric, Son gün $date';
  }

  @override
  String get experimentTagSuccess => 'Başarılı';

  @override
  String get experimentTagSuccessSynthetic => 'Başarılı, gerçek değil';

  @override
  String get experimentTagSuccessUnknown => 'Başarılı, kaynağı bilinmiyor';

  @override
  String get experimentTagStopHit => 'Başarısız';

  @override
  String get experimentTagInconclusive => 'Belirsiz';

  @override
  String get experimentTagOverdue => 'Süresi geçti';

  @override
  String get experimentTagRunning => 'Sürüyor';

  @override
  String get experimentSheetTitle => 'Deney aç';

  @override
  String get experimentMethodLabel => 'Yöntem';

  @override
  String get experimentMethodHint => 'Nasıl deneyeceksin?';

  @override
  String get experimentMetricLabel => 'Ölçüt';

  @override
  String get experimentMetricHint => 'Neyi sayacaksın?';

  @override
  String get experimentUnitLabel => 'Birim';

  @override
  String get experimentUnitHint => 'kişi, TL, %';

  @override
  String get experimentDirectionLegend => 'Hangisi iyi?';

  @override
  String experimentDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'higher_is_better': 'Yüksek',
      'lower_is_better': 'Düşük',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get experimentSuccessLabel => 'Başarı eşiği';

  @override
  String get experimentStopLabel => 'Bırakma eşiği';

  @override
  String get experimentDeadlineLabel => 'Son gün';

  @override
  String get experimentDeadlinePick => 'Gün seç';

  @override
  String get experimentImmutable =>
      'Ölçüt, eşikler ve son gün kaydedilince değişmez.';

  @override
  String get experimentSubmit => 'Deneyi başlat';

  @override
  String experimentTextInvalid(String field, int limit) {
    return '$field 1–$limit karakter olmalı; denetim karakteri içeremez.';
  }

  @override
  String get experimentNumberInvalid =>
      'Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma.';

  @override
  String get experimentStopInvalid =>
      'Bırakma eşiği başarı eşiğinden kötü olmalı.';

  @override
  String get experimentDeadlineInvalid => 'Son gün bugünden önce olamaz.';

  @override
  String experimentSuccessLine(String direction, String value, String unit) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'higher_is_better': 'Başarı: en az $value $unit',
      'lower_is_better': 'Başarı: en çok $value $unit',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String experimentStopLine(String direction, String value, String unit) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'higher_is_better': 'Bırakma: en çok $value $unit',
      'lower_is_better': 'Bırakma: en az $value $unit',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String experimentResultLine(String value, String unit) {
    return 'Sonuç: $value $unit';
  }

  @override
  String experimentResultSourceLine(String source) {
    return 'Kaynak: $source';
  }

  @override
  String experimentResultSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'real': 'Gerçek',
      'synthetic': 'Sentetik',
      'unknown': 'Bilinmiyor',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get experimentResultTitle => 'Sonucu yaz';

  @override
  String get experimentResultValueLabel => 'Değer';

  @override
  String get experimentResultSourceLegend => 'Sonuç nereden?';

  @override
  String get experimentResultRefOptional => 'Kaynak (isteğe bağlı)';

  @override
  String get experimentResultRefHint => 'Adres ya da not';

  @override
  String get experimentResultRealNote =>
      'Gerçek, senin beyanındır; uygulama doğrulamaz.';

  @override
  String get experimentResultRefRequired => 'Gerçek sonuç için kaynak yaz.';

  @override
  String get experimentResultImmutable => 'Sonuç bir kez yazılır, değişmez.';

  @override
  String get experimentResultSubmit => 'Sonucu kaydet';

  @override
  String get experimentResultExists => 'Bu deneyin sonucu zaten yazılmış.';

  @override
  String get experimentResultClockInvalid =>
      'Telefonun saati deneyin kaydından geri. Saati düzelt.';

  @override
  String experimentDecisionName(String decision) {
    String _temp0 = intl.Intl.selectLogic(decision, {
      'go': 'Devam',
      'pivot': 'Pivot',
      'stop': 'Bırak',
      'risk_proceed': 'Riskle ilerle',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String experimentDecisionEvent(String decision) {
    return 'Deney kararı: $decision';
  }

  @override
  String get experimentDecisionTitle => 'Deney kararı';

  @override
  String experimentDecisionDescription(String decision) {
    String _temp0 = intl.Intl.selectLogic(decision, {
      'go': 'Gerçek sonuç eşiği geçti ve kanıtla destekleniyor.',
      'pivot': 'Bu hipotezi bırakıp yenisini yaz.',
      'stop': 'Bu hipotezin peşini bırak. Fikir Go\'da kalır.',
      'risk_proceed': 'Doğrulanmadan ilerle. Doğrulanmış sayılmaz; bu deneyde sonradan Devam seçilemez.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get experimentDecisionNeedsResult => 'Önce sonucu yaz.';

  @override
  String get experimentDecisionBelowThreshold =>
      'Sonuç başarı eşiğini karşılamıyor.';

  @override
  String get experimentDecisionNotReal => 'Sonuç gerçek olarak işaretlenmemiş.';

  @override
  String get experimentDecisionIdeaNotGo => 'Fikir artık Go durumunda değil.';

  @override
  String get experimentDecisionNoEvidence => 'Uygun kanıt yok.';

  @override
  String get experimentDecisionStopLocked =>
      'Sonuç yazılınca ya da son gün geçince açılır.';

  @override
  String get experimentDecisionPivotTitle => 'Yeni hipotez';

  @override
  String get experimentDecisionImmutable => 'Karar bir kez verilir, değişmez.';

  @override
  String get experimentDecisionScopeNote =>
      'Bu karar deney içindir. Fikrin Go kararını değiştirmez ve ticari onay değildir.';

  @override
  String get experimentDecisionExists => 'Bu deneyin kararı zaten verilmiş.';

  @override
  String get experimentDecisionNotAllowed => 'Bu karar şu an verilemiyor.';

  @override
  String get experimentDecisionEvidenceTitle => 'Dayandığın kanıt';

  @override
  String get experimentDecisionEvidenceNeeded =>
      'Devam için elle girilmiş, destekleyen, en az orta güçte bir kanıt gerekir. Dosyadan aktarılan kanıt sayılmaz.';

  @override
  String experimentDecisionEvidencePending(String time) {
    return 'Bugün tarihli kanıt saat $time\'ten sonra seçilebilir.';
  }

  @override
  String experimentNoticeStopped(String hypothesis) {
    return 'Bu deneyde bırakma kararı verdin: “$hypothesis”.';
  }

  @override
  String experimentNoticeFailed(String hypothesis) {
    return 'Deney başarısız: “$hypothesis”.';
  }

  @override
  String experimentNoticeInconclusive(String hypothesis) {
    return 'Deneyin sonucu belirsiz: “$hypothesis”.';
  }

  @override
  String experimentNoticeOverdue(String hypothesis) {
    return 'Deneyin süresi geçti, sonucu yazılmadı: “$hypothesis”.';
  }

  @override
  String experimentNoticeUnverifiedSuccess(String hypothesis) {
    return 'Deney eşiği geçti ama sonucun gerçek olduğu yazılmadı: “$hypothesis”.';
  }

  @override
  String experimentNoticeRiskAccepted(String hypothesis) {
    return 'Riskle ilerleme kararı verdin; hipotez doğrulanmadı: “$hypothesis”.';
  }

  @override
  String experimentNoticeUntested(String hypothesis) {
    return 'Bu hipotez henüz denenmedi: “$hypothesis”.';
  }

  @override
  String experimentNoticeRunning(String date, String hypothesis) {
    return 'Deney sürüyor, son gün $date: “$hypothesis”.';
  }

  @override
  String experimentNoticeSucceeded(String hypothesis) {
    return 'Deney başarılı, kararını bekliyor: “$hypothesis”.';
  }

  @override
  String experimentNoticePivoted(String hypothesis) {
    return 'Pivot kararı verdin: “$hypothesis”.';
  }

  @override
  String experimentNoticeContinued(String hypothesis) {
    return 'Deney hipotezi destekledi, devam kararı verdin: “$hypothesis”.';
  }

  @override
  String get experimentNoticeNoHypothesis => 'Bu fikir için deney yapılmadı.';

  @override
  String get experimentNoticeLoadFailed =>
      'Deneyler yüklenemedi; sonucu görmeden ilerliyorsun.';

  @override
  String get experimentNoticeResultFailed => 'Sonuç başarısız.';

  @override
  String experimentNoticeRemaining(int count) {
    return 'Deney bölümünde $count kayıt daha var.';
  }

  @override
  String get reopen => 'Havuza geri al';

  @override
  String get convertToProject => 'Projeye dönüştür';

  @override
  String get goToProject => 'Projeye git';

  @override
  String projectSeedRationale(String text) {
    return 'Karar gerekçesi: $text';
  }

  @override
  String projectSeedBriefSummary(String text) {
    return 'Araştırma özeti: $text';
  }

  @override
  String get projectSeedEvidenceTitle => 'Kanıtlar:';

  @override
  String projectSeedEvidenceLine(
    String polarity,
    String strength,
    String source,
    String claim,
  ) {
    return '- $polarity · $strength · $source: $claim';
  }

  @override
  String projectSeedEvidenceOmitted(int count) {
    return 'Yer kalmadığı için $count kanıt yazılmadı.';
  }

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
  String get ruleKanitTitle => 'Destekleyen kanıt yok';

  @override
  String get ruleKanitBody =>
      'Go için fikri destekleyen en az bir kanıt gerekir. Önce kanıt ekle ya da gerekçeyle aş.';

  @override
  String get ruleKanitViolation =>
      'Destekleyen kanıt yok. Go kararı en az bir destekleyen kanıta dayanmalı.';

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
  String get decisionEvidenceTitle => 'Kanıt';

  @override
  String decisionEvidenceCounts(int supports, int contradicts, int score) {
    return '$supports destekleyen · $contradicts çelişen · puan $score';
  }

  @override
  String get decisionEvidenceNone => 'Henüz kanıt yok.';

  @override
  String get decisionEvidenceContradictsHeading => 'Çelişen iddialar';

  @override
  String get decisionEvidenceError => 'Kanıtlar yüklenemedi.';

  @override
  String decisionEvidenceContradictNote(int count) {
    return '$count çelişen kanıt var; gerekçende bunlara değin.';
  }

  @override
  String get decisionEvidenceGoMeaning =>
      'Go, fikri doğrulamaya aday yapar. Ticari onay değildir; deney ve kanıt sonra gelir.';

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

  @override
  String get handToAgent => 'Ajana ver';

  @override
  String get copied => 'Kopyalandı';

  @override
  String get review => 'İncele';

  @override
  String get briefWaiting => 'Araştırma dosyası bekleniyor';

  @override
  String get briefArrived => 'Dosya geldi, karar bekliyor';

  @override
  String get briefRejectedLine => 'Dosya reddedildi, yenisi bekleniyor';

  @override
  String get briefAcceptedLine => 'Dosya kabul edildi, karar bekliyor';

  @override
  String get briefCardTitle => 'Araştırma dosyası';

  @override
  String get briefTagWaiting => 'Bekleniyor';

  @override
  String get briefTagRejected => 'Reddedildi';

  @override
  String get briefTagSuggested => 'Ajan önerisi';

  @override
  String get briefTagAccepted => 'Kabul edildi';

  @override
  String briefRejectedWith(String reason) {
    return 'Önceki dosya reddedildi: $reason';
  }

  @override
  String get briefStep1Title => 'İstemi ajana ver';

  @override
  String get briefStep1Body =>
      'Fikir bağlamı ve araştırma kuralları tek metin olarak paylaşılır.';

  @override
  String get briefStep1Rejected => 'Ret gerekçesi isteme eklenir.';

  @override
  String get briefStep2Title => 'Ajan araştırsın';

  @override
  String get briefStep2Body =>
      'Claude ya da Codex güncel kaynaklarla dosyayı hazırlar.';

  @override
  String get briefStep3Title => 'Dosyayı içe aktar';

  @override
  String get briefStep3Body => 'Panodan, dosyadan ya da paylaşarak.';

  @override
  String get importAction => 'İçe aktar';

  @override
  String get briefAgentNote => 'Ajan yalnızca öneri yazar; karar sende.';

  @override
  String get importSheetTitle => 'Dosyayı içe aktar';

  @override
  String get close => 'Kapat';

  @override
  String get importFromClipboard => 'Panodan yapıştır';

  @override
  String get importPickFile => 'Dosya seç';

  @override
  String get importDone => 'Dosya içe aktarıldı';

  @override
  String briefIssuesTitle(int count) {
    return 'Dosya $count yerde şemaya uymuyor';
  }

  @override
  String get briefIssuesHint =>
      'Hataları ajana geri ver, düzeltilmiş dosyayı yeniden içe aktar.';

  @override
  String get copyIssues => 'Hataları kopyala';

  @override
  String get retry => 'Yeniden dene';

  @override
  String briefIssuesForAgent(int count) {
    return 'Founder OS araştırma dosyası doğrulamadan geçmedi ($count hata). Düzeltip JSON bloğunu yeniden ver:';
  }

  @override
  String get importClipboardEmpty => 'Panoda metin yok.';

  @override
  String get importFileUnreadable => 'Dosya okunamadı.';

  @override
  String get importShareUnreadable => 'Paylaşılan içerik okunamadı.';

  @override
  String get importTooLarge => 'Dosya çok büyük (en fazla 1 MB).';

  @override
  String get importEmpty => 'Metin boş.';

  @override
  String get importNoJsonBlock =>
      'Metinde JSON bloğu yok. Ajanın yanıtındaki ```json bloğunu kopyala.';

  @override
  String get importInvalidJson => 'JSON okunamadı. Bloğu eksiksiz kopyala.';

  @override
  String get briefSummary => 'Özet';

  @override
  String get briefCompetitors => 'Rakipler';

  @override
  String briefComplaintsRow(int count) {
    return 'Şikâyetler · $count';
  }

  @override
  String briefSearchLogRow(int count) {
    return 'Arama kaydı · $count';
  }

  @override
  String briefAgentVerdict(String verdict) {
    return 'Ajanın önerisi: $verdict';
  }

  @override
  String briefTotals(int competitors, int complaints, int sources) {
    return '$competitors rakip · $complaints şikâyet · $sources kaynak';
  }

  @override
  String get briefAccept => 'Kabul et';

  @override
  String get briefReject => 'Reddet';

  @override
  String get briefAcceptedNotice => 'Dosya kabul edildi';

  @override
  String get briefRejectTitle => 'Dosyayı reddet';

  @override
  String get briefRejectBody => 'Ret gerekçesi bir sonraki isteme eklenir.';

  @override
  String get briefRejectReasonLabel => 'Neden reddediyorsun?';

  @override
  String get briefViaClipboard => 'Panodan';

  @override
  String get briefViaFile => 'Dosyadan';

  @override
  String get briefViaShare => 'Paylaşımla';

  @override
  String briefMeta(String source, String time) {
    return '$source · $time';
  }

  @override
  String get briefProblem => 'Sorun';

  @override
  String get briefWho => 'Kim';

  @override
  String get briefPain => 'Acı';

  @override
  String get briefAlternatives => 'Bugünkü çözümler';

  @override
  String get briefDemand => 'Talep sinyalleri';

  @override
  String briefStrength(String strength) {
    String _temp0 = intl.Intl.selectLogic(strength, {
      'weak': 'zayıf',
      'medium': 'orta',
      'strong': 'güçlü',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String briefPricing(String value) {
    return 'Fiyat: $value';
  }

  @override
  String briefGap(String value) {
    return 'Boşluk: $value';
  }

  @override
  String get briefComplaints => 'Şikâyetler';

  @override
  String get briefRegulatory => 'Düzenleme ve KVKK';

  @override
  String briefRisk(String value) {
    return 'Risk: $value';
  }

  @override
  String briefMitigation(String value) {
    return 'Önlem: $value';
  }

  @override
  String get briefLegalNote =>
      'Hukuki görüş değildir. Karardan önce bir uzmana danış.';

  @override
  String get briefTrends => 'Trendler';

  @override
  String get briefWeakSignal => 'zayıf sinyal';

  @override
  String get briefPlatforms => 'Platform seçenekleri';

  @override
  String briefWhy(String value) {
    return 'Neden: $value';
  }

  @override
  String briefTradeoff(String value) {
    return 'Bedel: $value';
  }

  @override
  String get briefRisks => 'Riskler';

  @override
  String get briefOpenQuestions => 'Açık sorular';

  @override
  String briefConfidence(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'low': 'düşük',
      'medium': 'orta',
      'high': 'yüksek',
      'other': '',
    });
    return 'Güven: $_temp0';
  }

  @override
  String get briefSearchLog => 'Arama kaydı';

  @override
  String get briefEmpty => 'Kayıt yok.';

  @override
  String briefCount(int count) {
    return '$count kayıt';
  }

  @override
  String get sourceOpenFailed => 'Bağlantı açılamadı.';

  @override
  String get sourceCopied => 'Adres kopyalandı';

  @override
  String get briefDecisionAccepted => 'Araştırma dosyası kabul edildi';

  @override
  String get ruleBackToBrief => 'Araştırma dosyasına dön';

  @override
  String shareImportFailed(String code) {
    return 'Paylaşılan dosya içe alınamadı ($code).';
  }

  @override
  String briefAccessed(String date) {
    return 'erişim $date';
  }

  @override
  String briefDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(direction, {
      'up': 'yükseliyor',
      'flat': 'yatay',
      'down': 'düşüyor',
      'unknown': 'bilinmiyor',
      'other': '',
    });
    return 'Yön: $_temp0';
  }

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsBridgeSection => 'Köprü';

  @override
  String get settingsAddressLabel => 'Adres';

  @override
  String get settingsAddressHint => 'http://100.x.y.z:5080';

  @override
  String get settingsAddressInvalid =>
      'Adres http:// ya da https:// ile başlamalı.';

  @override
  String get settingsStatusNotPaired => 'Eşleştirilmedi';

  @override
  String get settingsStatusPaired => 'Eşleştirildi';

  @override
  String get settingsStatusConnected => 'Köprüye bağlı';

  @override
  String get settingsStatusUnreachable => 'Köprüye ulaşılamadı';

  @override
  String get settingsStatusUnauthorized => 'Belirteç geçersiz';

  @override
  String get settingsPair => 'Eşleştir';

  @override
  String get settingsTest => 'Bağlantıyı dene';

  @override
  String get settingsUnpair => 'Eşleşmeyi kaldır';

  @override
  String get pairInstruction =>
      'Bilgisayarda köprü penceresinde yazan 6 haneli kodu gir.';

  @override
  String get pairCodeLabel => 'Kod';

  @override
  String get pairedNotice => 'Eşleştirildi';

  @override
  String get pairWrongCode =>
      'Kod yanlış ya da süresi dolmuş. Köprüyü yeniden başlatıp yeni kodu gir.';

  @override
  String get bridgeUnreachableHint =>
      'Köprüye ulaşılamadı. Bilgisayar açık ve Tailscale bağlı mı?';

  @override
  String get projectsTitle => 'Projeler';

  @override
  String get projectsNew => 'Yeni proje';

  @override
  String get projectsEmpty => 'Henüz proje yok.';

  @override
  String projectsActive(int n, int max) {
    return 'Aktif $n/$max';
  }

  @override
  String get projectsGroupAwaiting => 'Kararını bekleyen';

  @override
  String get projectsGroupFailed => 'Takıldı';

  @override
  String get projectsGroupWorking => 'Çalışıyor';

  @override
  String get projectsGroupDone => 'Tamamlanan';

  @override
  String get archiveLink => 'Arşiv';

  @override
  String get archiveTitle => 'Arşivlenen projeler';

  @override
  String get archiveEmpty => 'Arşivde proje yok.';

  @override
  String archiveArchivedOn(String date) {
    return 'Kaldırıldı: $date';
  }

  @override
  String archiveLastStage(String stage) {
    return 'Son evre: $stage';
  }

  @override
  String get bridgeNotConfigured => 'Köprü bağlantısı kurulmadı.';

  @override
  String get bridgeUnauthorized => 'Belirteç geçersiz, yeniden eşleştir';

  @override
  String get goToSettings => 'Ayarlara git';

  @override
  String get teamAgoNow => 'az önce';

  @override
  String get teamNow => 'şimdi';

  @override
  String teamAgoMinutes(int count) {
    return '$count dk önce';
  }

  @override
  String teamAgoHours(int count) {
    return '$count sa önce';
  }

  @override
  String teamAgoDays(int count) {
    return '$count gün önce';
  }

  @override
  String get teamStageResearch => 'Araştırma';

  @override
  String get teamStageScope => 'Kapsam';

  @override
  String get teamStagePlan => 'Plan';

  @override
  String get teamStageSpec => 'Görev tanımı';

  @override
  String get teamStageDevelop => 'Geliştirme';

  @override
  String get teamStageVerify => 'Doğrulama';

  @override
  String get teamStageReview => 'İnceleme';

  @override
  String get teamStageMerge => 'Birleştirme';

  @override
  String get teamUnknown => 'Bilinmiyor';

  @override
  String get teamAgentResearcher => 'Araştırmacı';

  @override
  String get teamAgentChief => 'Şef';

  @override
  String get teamAgentArchitect => 'Mimar';

  @override
  String get teamAgentDeveloper => 'Geliştirici';

  @override
  String get teamAgentReviewer => 'İnceleyici';

  @override
  String get teamAgentBridge => 'Köprü';

  @override
  String get teamAgentUser => 'Sen';

  @override
  String teamPhaseWorking(String stage) {
    return '$stage sürüyor';
  }

  @override
  String get teamPhaseAwaitingDecision => 'Kararını bekliyor';

  @override
  String get teamPhaseFailed => 'Takıldı';

  @override
  String get teamPhaseStopped => 'Durduruldu';

  @override
  String get teamPhaseMerged => 'Birleştirildi';

  @override
  String get newProjectName => 'Ad';

  @override
  String get newProjectIdea => 'Fikir';

  @override
  String newProjectCounter(int count, int max) {
    return '$count / $max';
  }

  @override
  String get newProjectIntro =>
      'Fikrini yaz, ekip araştırmadan başlasın. İlk kararı kapsam geldiğinde sen vereceksin.';

  @override
  String get newProjectStarts => 'Araştırmacı hemen başlayacak';

  @override
  String get newProjectSubmit => 'Ekibe ver';

  @override
  String get projectMenu => 'Seçenekler';

  @override
  String get projectCancelJob => 'İşi iptal et';

  @override
  String get projectCancelJobBody =>
      'Süren iş durur. Sonra yeniden deneyebilirsin.';

  @override
  String get projectArchive => 'Projeyi kaldır';

  @override
  String get projectArchiveBody =>
      'Proje listeden kalkar; bilgisayardaki klasör silinmez.';

  @override
  String get teamMemberWorking => 'Çalışıyor';

  @override
  String get teamMemberDone => 'Bitti';

  @override
  String get teamMemberFailed => 'Takıldı';

  @override
  String get gateApprove => 'Onayla';

  @override
  String get gateReject => 'Reddet';

  @override
  String get gateApproved => 'Onaylandı';

  @override
  String get gateRejectTitle => 'Projeyi durdur';

  @override
  String get gateRejectBody => 'Reddedersen proje durur.';

  @override
  String get gateRejectReason => 'Neden reddediyorsun?';

  @override
  String get failureCancelled => 'İş iptal edildi.';

  @override
  String get failureUnknown => 'İş hata verdi.';

  @override
  String get feedTitle => 'Akış';

  @override
  String get feedEmpty => 'Henüz olay yok.';

  @override
  String get feedNewEvents => 'Yeni olaylar ↑';

  @override
  String get feedReconnecting => 'Bağlantı koptu, yeniden deneniyor…';

  @override
  String get documentMessage => 'İleti';

  @override
  String get documentError => 'Hata';

  @override
  String get documentCopy => 'Kopyala';

  @override
  String get documentCopied => 'Kopyalandı';

  @override
  String get documentMissing => 'Belge bulunamadı.';

  @override
  String activityWebSearch(String query) {
    return 'Web\'de arama yaptı: $query';
  }

  @override
  String activityWebSearchNow(String query) {
    return 'Web\'de arama yapıyor: $query';
  }

  @override
  String activityWebFetch(String domain) {
    return 'Sayfa okudu: $domain';
  }

  @override
  String activityWebFetchNow(String domain) {
    return 'Sayfa okuyor: $domain';
  }

  @override
  String activityFileRead(String file) {
    return '$file dosyasını okudu';
  }

  @override
  String activityFileReadNow(String file) {
    return '$file dosyasını okuyor';
  }

  @override
  String activityFileWrite(String file) {
    return '$file dosyasını yazdı';
  }

  @override
  String activityFileWriteNow(String file) {
    return '$file dosyasını yazıyor';
  }

  @override
  String activityFileEdit(String file) {
    return '$file dosyasını düzenledi';
  }

  @override
  String activityFileEditNow(String file) {
    return '$file dosyasını düzenliyor';
  }

  @override
  String get activityFileSearch => 'Dosyalarda arama yaptı';

  @override
  String get activityFileSearchNow => 'Dosyalarda arama yapıyor';

  @override
  String get activityTestsRun => 'Testleri çalıştırdı';

  @override
  String get activityTestsRunNow => 'Testleri çalıştırıyor';

  @override
  String get activityAnalyzeRun => 'Kodu denetledi';

  @override
  String get activityAnalyzeRunNow => 'Kodu denetliyor';

  @override
  String get activityProjectCreated => 'Flutter projesini kurdu';

  @override
  String get activityProjectCreatedNow => 'Flutter projesini kuruyor';

  @override
  String get activityPackagesFetched => 'Paketleri indirdi';

  @override
  String get activityPackagesVerified => 'Paketler indirildi';

  @override
  String get activityPackagesFetchedNow => 'Paketleri indiriyor';

  @override
  String get activityCodeFormatted => 'Kodu biçimlendirdi';

  @override
  String get activityCodeFormattedNow => 'Kodu biçimlendiriyor';

  @override
  String activityCommandRun(String command) {
    return 'Komut çalıştırdı: $command';
  }

  @override
  String activityCommandRunNow(String command) {
    return 'Komut çalıştırıyor: $command';
  }

  @override
  String activityDenied(String tool) {
    return 'Bir komut reddedildi: $tool';
  }

  @override
  String get activityTestsPassed => 'Testler geçti';

  @override
  String get activityTestsFailed => 'Testler başarısız';

  @override
  String get activityAnalyzePassed => 'Kod denetimi temiz';

  @override
  String get activityAnalyzeFailed => 'Kod denetimi başarısız';

  @override
  String get activityResearchFinished => 'Araştırmayı bitirdi';

  @override
  String get activityScopeFinished => 'Kapsamı yazdı';

  @override
  String get activityDevelopFinished => 'Geliştirmeyi bitirdi';

  @override
  String get activityReviewFinished => 'İncelemeyi bitirdi';

  @override
  String get activityAwaitingScope => 'Kararını bekliyor: kapsam';

  @override
  String get activityAwaitingMerge => 'Kararını bekliyor: birleştirme';

  @override
  String get activityApprovedScope => 'Kapsamı onayladın';

  @override
  String get activityApprovedMerge => 'Birleştirmeyi onayladın';

  @override
  String get activityRejectedScope => 'Kapsamı reddettin';

  @override
  String get activityRejectedMerge => 'Birleştirmeyi reddettin';

  @override
  String activityTruncated(String command) {
    return '$command…';
  }

  @override
  String activityWithRole(String role, String sentence) {
    return '$role $sentence';
  }

  @override
  String get teamPhaseGateScope => 'Kapsam kararı';

  @override
  String get teamPhaseGateMerge => 'Birleştirme kararı';

  @override
  String teamStageCaption(int n, String stage) {
    return '$n/6 · $stage';
  }

  @override
  String teamStageCaptionPre(int n, String stage) {
    return '$n/3 · $stage';
  }

  @override
  String teamStageSemanticsPre(int n, String stage) {
    return 'Aşama $n/3: $stage';
  }

  @override
  String teamRoadmapCaption(int n, int total, String title) {
    return 'İş $n/$total · $title';
  }

  @override
  String teamRoadmapCaptionNoTitle(int n, int total) {
    return 'İş $n/$total';
  }

  @override
  String teamRoadmapCaptionMerged(int total) {
    return 'İş $total/$total · Birleşti';
  }

  @override
  String teamRoadmapSemantics(int n, int total, String title, String step) {
    return 'İş $n/$total: $title, adım $step';
  }

  @override
  String teamRoadmapSemanticsNoStep(int n, int total, String title) {
    return 'İş $n/$total: $title';
  }

  @override
  String teamStageSemantics(int n, String stage) {
    return 'Aşama $n/6: $stage';
  }

  @override
  String get teamMemberQueued => 'Sırada';

  @override
  String get teamMemberAwaiting => 'Seni bekliyor';

  @override
  String get projectDetailTitle => 'Proje';

  @override
  String nowWorking(String role) {
    return '$role çalışıyor';
  }

  @override
  String teamDotPair(String first, String second) {
    return '$first · $second';
  }

  @override
  String teamDurationMinutes(int count) {
    return '$count dk';
  }

  @override
  String get teamDurationUnderMinute => '1 dk\'dan az';

  @override
  String teamDurationHours(int count) {
    return '$count sa';
  }

  @override
  String feedAllSteps(int count) {
    return 'Tüm adımlar ($count)';
  }

  @override
  String get scopeQuestion => 'Kapsamı onaylıyor musun?';

  @override
  String get scopeChiefRecommendation => 'Şefin önerisi';

  @override
  String get recommendationGo => 'Go';

  @override
  String get recommendationNoGo => 'No-go';

  @override
  String get recommendationUnclear => 'Belirsiz';

  @override
  String get scopeBoxTitle => 'v1 kapsamı';

  @override
  String scopeFirstFeature(String feature) {
    return 'İlk yazılacak: $feature';
  }

  @override
  String get scopeReadAll => 'Kapsam belgesinin tamamını oku';

  @override
  String get mergeQuestion => 'Ana dala birleştirilsin mi?';

  @override
  String get mergeReviewerVerdict => 'İnceleyicinin hükmü';

  @override
  String get verdictMergeable => 'Birleştirilebilir';

  @override
  String get verdictNeedsFix => 'Düzeltme gerekli';

  @override
  String get verifyPassedTag => 'Geçti';

  @override
  String get verifyNotRunTag => 'Koşulmadı';

  @override
  String get mergeBuilt => 'Yazılan';

  @override
  String mergeFinding(String finding) {
    return 'Bulgu: $finding';
  }

  @override
  String get mergeApprove => 'Birleştir';

  @override
  String get documentResearch => 'Araştırma dosyası';

  @override
  String get documentScope => 'Kapsam belgesi';

  @override
  String get documentPlan => 'Mimari belgesi';

  @override
  String get documentDevelop => 'Geliştirme özeti';

  @override
  String get documentVerify => 'Doğrulama raporu';

  @override
  String get documentReview => 'İnceleme raporu';

  @override
  String get failureSeeDetails => 'Hata ayrıntısını gör';

  @override
  String get resultMergedTitle => 'Geliştirme tamamlandı';

  @override
  String resultMergedBody(String projectId) {
    return 'Son iş ana dala birleştirildi. Kod bilgisayarındaki proje kökünde, $projectId klasöründe.';
  }

  @override
  String resultMergedUntested(int count) {
    return 'Testleri koşulmadan birleşen iş: $count.';
  }

  @override
  String get resultAddRequest => 'İstek ekle';

  @override
  String get resultStoppedAtScope => 'Kapsam kararında reddettin.';

  @override
  String get resultStoppedAtPlan => 'Plan kararında reddettin.';

  @override
  String get resultStoppedAtMerge => 'Birleştirme kararında reddettin.';

  @override
  String get resultStoppedGeneric => 'Proje durduruldu.';

  @override
  String resultStoppedNote(String note) {
    return 'Notun: $note';
  }

  @override
  String get resultStoppedNext =>
      'Projeyi kaldırınca aynı fikirden yeni proje açabilirsin.';

  @override
  String get projectStop => 'Projeyi durdur';

  @override
  String get roadmapTitle => 'Yol haritası';

  @override
  String roadmapCounts(int total, int merged, int active, int pending) {
    return '$total iş · $merged birleşti, $active sürüyor, $pending sırada';
  }

  @override
  String roadmapCountsStuck(
    int total,
    int merged,
    int active,
    int pending,
    int stuck,
  ) {
    return '$total iş · $merged birleşti, $active sürüyor, $pending sırada, $stuck takıldı';
  }

  @override
  String get roadmapEmpty => 'Yol haritası henüz yok.';

  @override
  String get roadmapStatusMerged => 'Birleşti';

  @override
  String get roadmapStatusPending => 'Sırada';

  @override
  String get roadmapStatusWaiting => 'Kararını bekliyor';

  @override
  String get roadmapStatusStuck => 'Takıldı';

  @override
  String get roadmapKindRequest => 'İstek';

  @override
  String get roadmapKindFix => 'Düzeltme';

  @override
  String get roadmapDrop => 'Çıkar';

  @override
  String roadmapDropSemantics(String title) {
    return '$title işini çıkar';
  }

  @override
  String get roadmapDropTitle => 'İşi çıkar';

  @override
  String roadmapDropBody(String title) {
    return '$title yol haritasından çıkarılacak. Bu iş yapılmayacak.';
  }

  @override
  String roadmapAll(int count) {
    return 'Tümü ($count)';
  }

  @override
  String get planQuestion => 'Planı onaylıyor musun?';

  @override
  String get planArchitectLabel => 'Mimarın planı';

  @override
  String get planReadAll => 'Mimari belgesinin tamamını oku';

  @override
  String get documentTitlePlan => 'Mimari';

  @override
  String get teamPhaseGatePlan => 'Plan kararı';

  @override
  String get mergeQualityIssues => 'Eşiği geçemeyen';

  @override
  String get activityPlanFinished => 'Planı yazdı';

  @override
  String activitySpecWritten(String feature) {
    return 'Görev tanımını yazdı: $feature';
  }

  @override
  String get activitySpecWrittenBare => 'Görev tanımını yazdı';

  @override
  String activityFeatureMerged(String feature) {
    return '$feature birleştirildi';
  }

  @override
  String get activityAwaitingPlan => 'Kararını bekliyor: plan';

  @override
  String get activityApprovedPlan => 'Planı onayladın';

  @override
  String get activityRejectedPlan => 'Planı reddettin';

  @override
  String get allStepsTitle => 'Tüm adımlar';

  @override
  String documentWrittenBy(String role) {
    return '$role yazdı';
  }

  @override
  String documentToday(String time) {
    return 'bugün $time';
  }

  @override
  String get documentRecommendationGo => 'Öneri: go';

  @override
  String get documentRecommendationNoGo => 'Öneri: no-go';

  @override
  String get documentRecommendationUnclear => 'Öneri: belirsiz';

  @override
  String get documentVerdictMergeable => 'Hüküm: birleştirilebilir';

  @override
  String get documentVerdictNeedsFix => 'Hüküm: düzeltme gerekli';

  @override
  String get settingsConnectedHint => 'Bilgisayarın açık';

  @override
  String settingsTriedAgo(String ago) {
    return '$ago denendi';
  }

  @override
  String get settingsUnreachableHint =>
      'Bilgisayar açık ve Tailscale bağlı mı?';

  @override
  String get settingsNotPairedHint => 'Köprü penceresindeki kodu gir.';

  @override
  String get settingsUnauthorizedHint => 'Yeniden eşleştir.';

  @override
  String get settingsPairedHint => 'Bağlantı henüz denenmedi.';

  @override
  String get settingsPairingTitle => 'Eşleştirme';

  @override
  String get settingsPairedLine => 'Bu telefon eşleştirildi';

  @override
  String get settingsPairedTag => 'Eşleşti';

  @override
  String get settingsRepair => 'Yeniden eşleştir';

  @override
  String get settingsPairNote =>
      'Eşleştirmek için bilgisayarda köprü penceresinde yazan 6 haneli kodu girersin. Kod 10 dakika geçerlidir.';

  @override
  String get settingsMenu => 'Seçenekler';

  @override
  String get todayTitle => 'Bugün';

  @override
  String officeAwaiting(String role) {
    return '$role kararını bekliyor';
  }

  @override
  String get officeStuck => 'Ekip takıldı';

  @override
  String get officeIdle => 'Ekip boşta';

  @override
  String get officeIdleHint => 'Yeni bir proje ver, araştırmacı başlasın.';

  @override
  String get officeWaitingBubble => 'Kararını bekliyorum';

  @override
  String get todayPendingTitle => 'Senden beklenen';

  @override
  String get todayDecide => 'Kararı ver';

  @override
  String get todayChooseNext => 'Ne yapacağını seç';

  @override
  String get pendingScopeWritten => 'Şef kapsamı yazdı.';

  @override
  String pendingScopeRecommends(String recommendation) {
    return 'Şef kapsamı yazdı ve “$recommendation” öneriyor.';
  }

  @override
  String get pendingReviewWritten => 'İnceleyici incelemeyi yazdı.';

  @override
  String pendingReviewRecommends(String recommendation) {
    return 'İnceleyici incelemeyi yazdı ve “$recommendation” öneriyor.';
  }

  @override
  String get pendingQualityFailed => 'Kalite eşiği geçmedi.';

  @override
  String pendingQualityFailedReason(String reason) {
    return 'Kalite eşiği geçmedi: $reason.';
  }

  @override
  String pendingFailed(String role) {
    return '$role takıldı.';
  }

  @override
  String pendingFailedReason(String role, String error) {
    return '$role takıldı: $error.';
  }

  @override
  String get pendingCancelled =>
      'İşi durdurdun. Yeniden başlatabilir ya da arşivleyebilirsin.';

  @override
  String pendingCardSemantics(
    String name,
    String tag,
    String sentence,
    String ago,
  ) {
    return '$name, $tag, $sentence, $ago';
  }

  @override
  String get todayPlanTitle => 'Bugünün planı';

  @override
  String todayPlanMore(int count) {
    return '+$count proje daha';
  }

  @override
  String planRunning(String role) {
    return '$role çalışıyor.';
  }

  @override
  String planRunningItem(String role, String title) {
    return '$role çalışıyor: $title.';
  }

  @override
  String planQueued(String role) {
    return 'Önceki iş bitince $role başlar.';
  }

  @override
  String planIdle(String stage) {
    return '$stage sürüyor.';
  }

  @override
  String planMerged(int merged, int total) {
    return '$merged/$total iş birleşti';
  }

  @override
  String planMergedNext(int merged, int total, String title) {
    return '$merged/$total iş birleşti · Sırada: $title';
  }

  @override
  String planCardSemantics(String name, String tag, String sentence) {
    return '$name, $tag, $sentence';
  }

  @override
  String planCardSemanticsProgress(
    String name,
    String tag,
    String sentence,
    String progress,
  ) {
    return '$name, $tag, $sentence, $progress';
  }

  @override
  String pendingWithTime(String sentence, String ago) {
    return '$sentence $ago';
  }

  @override
  String get recommendationWordGo => 'go';

  @override
  String get recommendationWordNoGo => 'no-go';

  @override
  String get recommendationWordUnclear => 'belirsiz';

  @override
  String get verdictWordMergeable => 'birleştirme';

  @override
  String get verdictWordNeedsFix => 'düzeltme';

  @override
  String noteCounter(int count, int max) {
    return '$count/$max';
  }

  @override
  String get gateRevise => 'Düzelt';

  @override
  String get gateRejectStop => 'Reddet ve durdur';

  @override
  String get reviseTitleScope => 'Kapsamı düzelt';

  @override
  String get reviseTitlePlan => 'Planı düzelt';

  @override
  String get reviseTitleMerge => 'İşi düzelt';

  @override
  String get reviseBodyScope =>
      'Notunu yaz, şef kapsamı bu notla yeniden yazsın. Proje durmaz; yeni kapsam yine sana gelir.';

  @override
  String get reviseBodyPlan =>
      'Notunu yaz, mimar planı bu notla yeniden yazsın. Proje durmaz; yeni plan yine sana gelir.';

  @override
  String get reviseBodyMerge =>
      'Notunu yaz, geliştirici aynı dalda bu notla yeniden çalışsın. Proje durmaz; iş yine sana gelir.';

  @override
  String get reviseHintScope => 'Şef kapsamı yeniden yazacak';

  @override
  String get reviseHintPlan => 'Mimar planı yeniden yazacak';

  @override
  String get reviseHintMerge => 'Geliştirici aynı dalda yeniden çalışacak';

  @override
  String get noteLabel => 'Not';

  @override
  String get reviseSubmit => 'Düzeltmeye gönder';

  @override
  String get activityRevised => 'Düzeltme istedin';

  @override
  String activityRevisedNote(String note) {
    return 'Düzeltme istedin · $note';
  }

  @override
  String get roadmapRequestFix => 'Düzeltme iste';

  @override
  String roadmapRequestFixSemantics(String title) {
    return '$title için düzeltme iste';
  }

  @override
  String get roadmapFixTitle => 'Düzeltme iste';

  @override
  String roadmapFixBody(String title) {
    return '“$title” birleşti. Notun yol haritasının başına düzeltme işi olarak girer; birleştirme geri alınmaz.';
  }

  @override
  String get roadmapFixLabel => 'Ne düzeltilsin?';

  @override
  String get roadmapFixHint => 'Koşan iş bitince sıra buna gelir';

  @override
  String get roadmapFixSubmit => 'Düzeltme işi ekle';

  @override
  String get roadmapAddRequest => 'İstek ekle';

  @override
  String get roadmapRequestTitle => 'İstek ekle';

  @override
  String get roadmapRequestBody =>
      'Notun yol haritasına yeni iş olarak girer; sırası gelince mimar görev tanımını yazar.';

  @override
  String get roadmapRequestLabel => 'Ne eklensin?';

  @override
  String get roadmapRequestHint => 'Sıradaki işler bitince sıra buna gelir';

  @override
  String get roadmapRequestSubmit => 'İsteği ekle';

  @override
  String get projectUsage => 'Harcama';

  @override
  String get usageTitle => 'Harcama';

  @override
  String usageSubtitle(int runs) {
    return 'Proje başından bugüne · $runs koşu';
  }

  @override
  String tokensThousand(String value) {
    return '$value bin';
  }

  @override
  String tokensMillion(String value) {
    return '$value Mn';
  }

  @override
  String get usageTokenLabel => 'token';

  @override
  String get usageDurationLabel => 'ajan süresi';

  @override
  String get usageJobsLabel => 'iş';

  @override
  String usageJobsValue(int merged, int total) {
    return '$merged/$total';
  }

  @override
  String get usageFree => 'Aboneliğinle çalışıyor, ek ücret yok.';

  @override
  String usageApiCost(String amount) {
    return 'API fiyatıyla karşılığı yaklaşık $amount \$.';
  }

  @override
  String get usageByAgent => 'Role göre';

  @override
  String get usageByFeature => 'İşe göre';

  @override
  String usageTokens(String tokens) {
    return '$tokens token';
  }

  @override
  String usageFixRounds(int count) {
    return '$count düzeltme turu';
  }

  @override
  String get usageRunning => 'sürüyor';

  @override
  String get usageStuck => 'takıldı';

  @override
  String get usageSetup => 'Kuruluş';

  @override
  String get usageSetupBadge => 'K';

  @override
  String get usageEmpty => 'Bu projede henüz harcama yok.';

  @override
  String get feedConnecting => 'Akışa bağlanılıyor…';

  @override
  String get teamDotSeparator => ' · ';

  @override
  String get actionNotSent => 'Gönderilemedi. Ekran güncellendi, yeniden dene.';

  @override
  String get retryFix => 'Geliştiriciye geri gönder';

  @override
  String get retryFixTitle => 'Geliştiriciye geri gönder';

  @override
  String get retryFixBody =>
      'Doğrulama iki kez düştü. Geliştirici aynı dalda doğrulama raporundaki hataları düzeltecek. İstersen ne yapması gerektiğini yaz; boş bırakabilirsin.';

  @override
  String get retryFixHint =>
      'Geliştirici aynı dalda yeniden çalışacak, sonra doğrulama yeniden koşar';

  @override
  String get retryDevelopBody =>
      'Geliştirme tamamlanamadı. Not yazarsan geliştirici aynı dalda notuna göre sürdürür; boş bırakırsan iş olduğu gibi yeniden denenir.';

  @override
  String get retryDevelopHint =>
      'Geliştirici yeniden çalışacak, sonra doğrulama koşar';

  @override
  String get retryFixSubmit => 'Gönder';

  @override
  String get retryFixSent => 'Geliştiriciye gönderildi';

  @override
  String get retryQueued => 'Yeniden sıraya kondu';

  @override
  String retryRejected(String reason) {
    return 'Yeniden denenemedi: $reason';
  }

  @override
  String get goalsTitle => 'Hedefler';

  @override
  String get goalsEmpty => 'Henüz hedef yok';

  @override
  String get goalsAdd => 'Hedef ekle';

  @override
  String get goalHorizonDay => 'Bugün';

  @override
  String get goalHorizonWeek => 'Bu hafta';

  @override
  String get goalHorizonMonth => 'Bu ay';

  @override
  String get goalHorizonQuarter => 'Üç ay';

  @override
  String get goalDone => 'Tamamlandı';

  @override
  String goalDoneSemantics(String title) {
    return '$title hedefini tamamlandı olarak işaretle';
  }

  @override
  String get goalAddField => 'Hedef';

  @override
  String get goalAddHorizon => 'Ufuk';

  @override
  String get goalAddSubmit => 'Ekle';

  @override
  String get digestTitle => 'Son 24 saat';

  @override
  String get digestDone => 'Biten';

  @override
  String get digestWaiting => 'Bekleyen';

  @override
  String get digestFailed => 'Düşen';

  @override
  String get digestActiveProjects => 'Etkin proje';

  @override
  String digestStatSemantics(String label, int count) {
    return '$label: $count';
  }

  @override
  String get evidenceTitle => 'Kanıt';

  @override
  String evidenceSummary(int supports, int contradicts, int score) {
    return '$supports destekler · $contradicts çelişir · Puan $score';
  }

  @override
  String get evidenceEmpty =>
      'Henüz kanıt yok. Bir gözlem ekle ya da araştırma dosyasından aktar.';

  @override
  String get evidenceAdd => 'Kanıt ekle';

  @override
  String get evidenceImport => 'Dosyadan aktar';

  @override
  String evidenceImported(int added, int skipped) {
    return '$added kanıt eklendi, $skipped atlandı';
  }

  @override
  String get evidenceSupports => 'Destekler';

  @override
  String get evidenceContradicts => 'Çelişir';

  @override
  String evidenceStrength(String strength) {
    String _temp0 = intl.Intl.selectLogic(strength, {
      'weak': 'Zayıf',
      'medium': 'Orta',
      'strong': 'Güçlü',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get evidenceSheetTitle => 'Kanıt ekle';

  @override
  String get evidencePolarityLegend => 'Yön';

  @override
  String get evidenceStrengthLegend => 'Güç';

  @override
  String get evidenceClaimLabel => 'İddia';

  @override
  String get evidenceClaimHint => 'Ne gözlemledin?';

  @override
  String get evidenceSourceLabel => 'Kaynak';

  @override
  String get evidenceSourceHint => 'Adres ya da not: \"Görüşme 3\"';

  @override
  String get evidenceDateLabel => 'Tarih';

  @override
  String get evidenceDateChange => 'Değiştir';

  @override
  String get evidenceSubmit => 'Kanıtı kaydet';

  @override
  String get evidenceClaimInvalid =>
      'İddia 1–280 karakter olmalı; denetim karakteri içeremez.';

  @override
  String get evidenceSourceInvalid =>
      'Kaynak 1–500 karakter olmalı; denetim karakteri içeremez.';

  @override
  String evidenceDuplicate(String kind, String strength) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'manual': 'elle',
      'brief': 'dosyadan',
      'other': '',
    });
    String _temp1 = intl.Intl.selectLogic(strength, {
      'weak': 'zayıf',
      'medium': 'orta',
      'strong': 'güçlü',
      'other': '',
    });
    return 'Bu kanıt zaten kayıtlı ($_temp0, $_temp1).';
  }

  @override
  String get evidenceShortlist => 'Kısa liste';

  @override
  String evidenceScore(int score) {
    return 'Puan $score';
  }

  @override
  String evidenceMeta(String strength, String date) {
    return '$strength · $date';
  }
}

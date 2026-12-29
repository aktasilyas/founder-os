import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('tr')];

  /// Uygulama adı.
  ///
  /// In tr, this message translates to:
  /// **'Founder OS'**
  String get appName;

  /// Adsız selamlama.
  ///
  /// In tr, this message translates to:
  /// **'Merhaba'**
  String get greeting;

  /// Adlı selamlama.
  ///
  /// In tr, this message translates to:
  /// **'Merhaba {name}'**
  String greetingNamed(String name);

  /// Alt gezinme: bugün sekmesi.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get navToday;

  /// Alt gezinme: fikirler sekmesi.
  ///
  /// In tr, this message translates to:
  /// **'Fikirler'**
  String get navIdeas;

  /// Alt gezinme: projeler sekmesi.
  ///
  /// In tr, this message translates to:
  /// **'Projeler'**
  String get navProjects;

  /// Alt gezinme: ayarlar sekmesi.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// Yakalama düğmesinin erişilebilirlik etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Fikir yakala'**
  String get navCapture;

  /// Sayaç etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmada'**
  String get counterResearching;

  /// Sayaç etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Havuzda'**
  String get counterPool;

  /// Sayaç etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Karar'**
  String get counterDecided;

  /// Araştırmadaki fikir sayısı / üst sınır.
  ///
  /// In tr, this message translates to:
  /// **'{count}/{max}'**
  String researchingRatio(int count, int max);

  /// Bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Şu an araştırmada'**
  String get researchingNow;

  /// Bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Havuz'**
  String get sectionPool;

  /// Boş havuz mesajı.
  ///
  /// In tr, this message translates to:
  /// **'Havuz boş. Aklındaki fikri + ile yaz.'**
  String get emptyPool;

  /// Bekleme çipi.
  ///
  /// In tr, this message translates to:
  /// **'{hours} sa sonra'**
  String cooldownChip(int hours);

  /// Durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Havuzda'**
  String get statusPool;

  /// Durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmada'**
  String get statusResearching;

  /// Durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Go'**
  String get statusGo;

  /// Durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'No-go'**
  String get statusNoGo;

  /// Durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Park'**
  String get statusParked;

  /// Önem seçicisinin etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Önem'**
  String get importanceLegend;

  /// Önem seçeneği.
  ///
  /// In tr, this message translates to:
  /// **'Düşük'**
  String get importanceLow;

  /// Önem seçeneği.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get importanceMedium;

  /// Önem seçeneği.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek'**
  String get importanceHigh;

  /// Önem noktalarının ekran okuyucu etiketi. level: low, medium ya da high.
  ///
  /// In tr, this message translates to:
  /// **'Önem: {level, select, low{düşük} medium{orta} high{yüksek} other{}}'**
  String importanceSemantics(String level);

  /// Yakalama sayfasının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yeni fikir'**
  String get captureTitle;

  /// Başlık alanının yer tutucusu.
  ///
  /// In tr, this message translates to:
  /// **'Tek satır yeter. Ayrıntıyı sonra eklersin.'**
  String get captureTitleHint;

  /// Açıklama alanını açan eylem.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama ekle'**
  String get captureAddPitch;

  /// Açıklama alanının yer tutucusu.
  ///
  /// In tr, this message translates to:
  /// **'Tek cümlelik açıklama'**
  String get capturePitchHint;

  /// Yakalama sayfasındaki bilgi kutusu.
  ///
  /// In tr, this message translates to:
  /// **'Havuzda 24 saat bekler, sonra araştırmaya alınabilir.'**
  String get capturePoolInfo;

  /// Yakalama gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Havuza at'**
  String get captureSubmit;

  /// Vazgeçme düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// İlk açılış başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İlk fikrini yaz'**
  String get firstRunTitle;

  /// İlk açılış açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Fikir önce havuza girer, 24 saat bekler, sonra araştırılır. Karar hep sende.'**
  String get firstRunBody;

  /// İlk açılış eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Fikir yakala'**
  String get firstRunAction;

  /// İlk açılış: birinci adım.
  ///
  /// In tr, this message translates to:
  /// **'Yakala'**
  String get firstRunStepCapture;

  /// İlk açılış: ikinci adım.
  ///
  /// In tr, this message translates to:
  /// **'Araştır'**
  String get firstRunStepResearch;

  /// İlk açılış: üçüncü adım.
  ///
  /// In tr, this message translates to:
  /// **'Karar ver'**
  String get firstRunStepDecide;

  /// Fikri araştırmaya alma eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmaya al'**
  String get startResearch;

  /// Karar verme eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Karar ver'**
  String get decide;

  /// Bekleme kutusu.
  ///
  /// In tr, this message translates to:
  /// **'{hours} saat sonra araştırmaya alınabilir'**
  String cooldownBox(int hours);

  /// Havuza giriş satırı.
  ///
  /// In tr, this message translates to:
  /// **'Havuza girdi: {when}'**
  String pooledAtLine(String when);

  /// Bugün için zaman ifadesi.
  ///
  /// In tr, this message translates to:
  /// **'bugün {time}'**
  String whenToday(String time);

  /// Dün için zaman ifadesi.
  ///
  /// In tr, this message translates to:
  /// **'dün {time}'**
  String whenYesterday(String time);

  /// Olay geçmişi başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get history;

  /// Olay: yakalandı.
  ///
  /// In tr, this message translates to:
  /// **'Fikir yakalandı'**
  String get evCaptured;

  /// Olay: önem değişti. level: low, medium ya da high.
  ///
  /// In tr, this message translates to:
  /// **'Önem değişti: {level, select, low{düşük} medium{orta} high{yüksek} other{}}'**
  String evImportance(String level);

  /// Olay: araştırma başladı.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmaya alındı'**
  String get evResearch;

  /// Olay: kural aşıldı.
  ///
  /// In tr, this message translates to:
  /// **'{rule} gerekçeyle aşıldı: {reason}'**
  String evOverride(String rule, String reason);

  /// Olay: karar verildi.
  ///
  /// In tr, this message translates to:
  /// **'Karar: {verdict}'**
  String evDecided(String verdict);

  /// Olay: havuza geri alındı.
  ///
  /// In tr, this message translates to:
  /// **'Havuza geri alındı: {reason}'**
  String evReopened(String reason);

  /// Olay: araştırma dosyası geldi.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası geldi'**
  String get evBriefSubmitted;

  /// Olay: araştırma dosyası kabul edildi.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası kabul edildi'**
  String get evBriefAccepted;

  /// Olay: araştırma dosyası reddedildi, gerekçe yok.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası reddedildi'**
  String get evBriefRejected;

  /// Olay: araştırma dosyası gerekçeyle reddedildi.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası reddedildi: {reason}'**
  String evBriefRejectedReason(String reason);

  /// Olay: kanıt eklendi. polarity: supports ya da contradicts.
  ///
  /// In tr, this message translates to:
  /// **'Kanıt eklendi: {polarity, select, supports{destekler} contradicts{çelişir} other{}}'**
  String evEvidenceAdded(String polarity);

  /// Olay: araştırma dosyasından kanıt aktarıldı.
  ///
  /// In tr, this message translates to:
  /// **'Dosyadan aktarıldı: {added} kanıt eklendi, {skipped} atlandı'**
  String evEvidenceImported(int added, int skipped);

  /// Olay: hipotez eklendi. kind: hipotez türünün Türkçe adı.
  ///
  /// In tr, this message translates to:
  /// **'Hipotez eklendi: {kind}'**
  String evHypothesisAdded(String kind);

  /// Olay: deney açıldı.
  ///
  /// In tr, this message translates to:
  /// **'Deney açıldı'**
  String get evExperimentAdded;

  /// Olay: deney sonucu yazıldı. source: kaynak türünün Türkçe adı.
  ///
  /// In tr, this message translates to:
  /// **'Deney sonucu yazıldı: {source}'**
  String evExperimentResult(String source);

  /// Hipotez türü. kind: icp, problem, channel, price ya da willingness_to_pay.
  ///
  /// In tr, this message translates to:
  /// **'{kind, select, icp{Hedef müşteri} problem{Sorun} channel{Kanal} price{Fiyat} willingness_to_pay{Ödeme isteği} other{}}'**
  String hypothesisKind(String kind);

  /// Hipotez ekleme sayfasının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Hipotez ekle'**
  String get hypothesisSheetTitle;

  /// Hipotez ekleme: tür seçimi başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Tür'**
  String get hypothesisKindLegend;

  /// Hipotez ekleme: cümle alanı.
  ///
  /// In tr, this message translates to:
  /// **'Hipotez'**
  String get hypothesisStatementLabel;

  /// Hipotez ekleme: cümle alanı ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Kim, neyi, neden yapacak?'**
  String get hypothesisStatementHint;

  /// Hipotez ekleme: kaydet düğmesinin üstündeki uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Hipotez kaydedilince değişmez.'**
  String get hypothesisImmutable;

  /// Hipotez ekleme: kaydet düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Hipotezi kaydet'**
  String get hypothesisSubmit;

  /// Hipotez ekleme: cümle alan hatası.
  ///
  /// In tr, this message translates to:
  /// **'Hipotez 1–280 karakter olmalı; denetim karakteri içeremez.'**
  String get hypothesisStatementInvalid;

  /// Fikir ayrıntısı: deney bölümünün başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Deney'**
  String get experimentSectionTitle;

  /// Deney bölümü: hipotez ekleme sayfasını açan düğme.
  ///
  /// In tr, this message translates to:
  /// **'Hipotez ekle'**
  String get hypothesisAdd;

  /// Deney bölümü: boş durum.
  ///
  /// In tr, this message translates to:
  /// **'Henüz hipotez yok. Fikrin tutması için neyin doğru olması gerektiğini yaz.'**
  String get hypothesisEmpty;

  /// Deney bölümü: hipotezin altında deney açma sayfasını açan düğme.
  ///
  /// In tr, this message translates to:
  /// **'Deney aç'**
  String get experimentAdd;

  /// Deney bölümü: deneyi olmayan hipotez.
  ///
  /// In tr, this message translates to:
  /// **'Bu hipotez henüz denenmedi.'**
  String get experimentEmpty;

  /// Deney satırı: ölçüt ve son gün.
  ///
  /// In tr, this message translates to:
  /// **'{metric} · Son gün {date}'**
  String experimentMeta(String metric, String date);

  /// Deney satırının ekran okuyucu metni. tag: durum etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{tag}, {metric}, Son gün {date}'**
  String experimentRowSemantics(String tag, String metric, String date);

  /// Deney etiketi: eşik karşılandı, sonuç gerçek.
  ///
  /// In tr, this message translates to:
  /// **'Başarılı'**
  String get experimentTagSuccess;

  /// Deney etiketi: eşik karşılandı, sonuç sentetik.
  ///
  /// In tr, this message translates to:
  /// **'Başarılı, gerçek değil'**
  String get experimentTagSuccessSynthetic;

  /// Deney etiketi: eşik karşılandı, sonucun kaynağı bilinmiyor.
  ///
  /// In tr, this message translates to:
  /// **'Başarılı, kaynağı bilinmiyor'**
  String get experimentTagSuccessUnknown;

  /// Deney etiketi: sonuç bırakma eşiğine değdi.
  ///
  /// In tr, this message translates to:
  /// **'Başarısız'**
  String get experimentTagStopHit;

  /// Deney etiketi: sonuç iki eşiğin arasında.
  ///
  /// In tr, this message translates to:
  /// **'Belirsiz'**
  String get experimentTagInconclusive;

  /// Deney etiketi: sonuç yok, son gün geçti.
  ///
  /// In tr, this message translates to:
  /// **'Süresi geçti'**
  String get experimentTagOverdue;

  /// Deney etiketi: sonuç yok, süre var.
  ///
  /// In tr, this message translates to:
  /// **'Sürüyor'**
  String get experimentTagRunning;

  /// Deney açma sayfasının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Deney aç'**
  String get experimentSheetTitle;

  /// Deney açma: yöntem alanı.
  ///
  /// In tr, this message translates to:
  /// **'Yöntem'**
  String get experimentMethodLabel;

  /// Deney açma: yöntem alanı ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Nasıl deneyeceksin?'**
  String get experimentMethodHint;

  /// Deney açma: ölçüt alanı.
  ///
  /// In tr, this message translates to:
  /// **'Ölçüt'**
  String get experimentMetricLabel;

  /// Deney açma: ölçüt alanı ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Neyi sayacaksın?'**
  String get experimentMetricHint;

  /// Deney açma: birim alanı.
  ///
  /// In tr, this message translates to:
  /// **'Birim'**
  String get experimentUnitLabel;

  /// Deney açma: birim alanı ipucu.
  ///
  /// In tr, this message translates to:
  /// **'kişi, TL, %'**
  String get experimentUnitHint;

  /// Deney açma: yön seçimi başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Hangisi iyi?'**
  String get experimentDirectionLegend;

  /// Ölçütün iyi yönü. direction: higher_is_better ya da lower_is_better.
  ///
  /// In tr, this message translates to:
  /// **'{direction, select, higher_is_better{Yüksek} lower_is_better{Düşük} other{}}'**
  String experimentDirection(String direction);

  /// Deney açma: başarı eşiği alanı.
  ///
  /// In tr, this message translates to:
  /// **'Başarı eşiği'**
  String get experimentSuccessLabel;

  /// Deney açma: bırakma eşiği alanı.
  ///
  /// In tr, this message translates to:
  /// **'Bırakma eşiği'**
  String get experimentStopLabel;

  /// Deney açma: son gün alanı.
  ///
  /// In tr, this message translates to:
  /// **'Son gün'**
  String get experimentDeadlineLabel;

  /// Deney açma: gün seçiciyi açan düğme.
  ///
  /// In tr, this message translates to:
  /// **'Gün seç'**
  String get experimentDeadlinePick;

  /// Deney açma: kaydet düğmesinin üstündeki uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Ölçüt, eşikler ve son gün kaydedilince değişmez.'**
  String get experimentImmutable;

  /// Deney açma: kaydet düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Deneyi başlat'**
  String get experimentSubmit;

  /// Deney açma: metin alanı hatası. field: alanın adı; limit: en çok uzunluk.
  ///
  /// In tr, this message translates to:
  /// **'{field} 1–{limit} karakter olmalı; denetim karakteri içeremez.'**
  String experimentTextInvalid(String field, int limit);

  /// Deney açma: sayı alanı hatası.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma.'**
  String get experimentNumberInvalid;

  /// Deney açma: eşik sırası hatası.
  ///
  /// In tr, this message translates to:
  /// **'Bırakma eşiği başarı eşiğinden kötü olmalı.'**
  String get experimentStopInvalid;

  /// Deney açma: son gün hatası.
  ///
  /// In tr, this message translates to:
  /// **'Son gün bugünden önce olamaz.'**
  String get experimentDeadlineInvalid;

  /// Deney ayrıntısı: başarı eşiği. direction: higher_is_better ya da lower_is_better.
  ///
  /// In tr, this message translates to:
  /// **'{direction, select, higher_is_better{Başarı: en az {value} {unit}} lower_is_better{Başarı: en çok {value} {unit}} other{}}'**
  String experimentSuccessLine(String direction, String value, String unit);

  /// Deney ayrıntısı: bırakma eşiği. direction: higher_is_better ya da lower_is_better.
  ///
  /// In tr, this message translates to:
  /// **'{direction, select, higher_is_better{Bırakma: en çok {value} {unit}} lower_is_better{Bırakma: en az {value} {unit}} other{}}'**
  String experimentStopLine(String direction, String value, String unit);

  /// Deney ayrıntısı: yazılmış sonuç.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç: {value} {unit}'**
  String experimentResultLine(String value, String unit);

  /// Deney ayrıntısı: sonucun kaynağı. source: kaynak türünün adı, varsa kaynak metniyle.
  ///
  /// In tr, this message translates to:
  /// **'Kaynak: {source}'**
  String experimentResultSourceLine(String source);

  /// Sonucun kaynak türü. source: real, synthetic ya da unknown.
  ///
  /// In tr, this message translates to:
  /// **'{source, select, real{Gerçek} synthetic{Sentetik} unknown{Bilinmiyor} other{}}'**
  String experimentResultSource(String source);

  /// Sonuç yazma sayfasının başlığı ve onu açan düğme.
  ///
  /// In tr, this message translates to:
  /// **'Sonucu yaz'**
  String get experimentResultTitle;

  /// Sonuç yazma: değer alanı.
  ///
  /// In tr, this message translates to:
  /// **'Değer'**
  String get experimentResultValueLabel;

  /// Sonuç yazma: kaynak türü seçimi başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç nereden?'**
  String get experimentResultSourceLegend;

  /// Sonuç yazma: sonuç gerçek değilken kaynak alanı.
  ///
  /// In tr, this message translates to:
  /// **'Kaynak (isteğe bağlı)'**
  String get experimentResultRefOptional;

  /// Sonuç yazma: kaynak alanı ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Adres ya da not'**
  String get experimentResultRefHint;

  /// Sonuç yazma: kaynak türü seçiminin altındaki not.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek, senin beyanındır; uygulama doğrulamaz.'**
  String get experimentResultRealNote;

  /// Sonuç yazma: sonuç gerçekken kaynak boş.
  ///
  /// In tr, this message translates to:
  /// **'Gerçek sonuç için kaynak yaz.'**
  String get experimentResultRefRequired;

  /// Sonuç yazma: kaydet düğmesinin üstündeki uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç bir kez yazılır, değişmez.'**
  String get experimentResultImmutable;

  /// Sonuç yazma: kaydet düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Sonucu kaydet'**
  String get experimentResultSubmit;

  /// Sonuç yazma: sonuç daha önce yazılmış.
  ///
  /// In tr, this message translates to:
  /// **'Bu deneyin sonucu zaten yazılmış.'**
  String get experimentResultExists;

  /// Sonuç yazma: saat deneyin kayıt anından geri.
  ///
  /// In tr, this message translates to:
  /// **'Telefonun saati deneyin kaydından geri. Saati düzelt.'**
  String get experimentResultClockInvalid;

  /// Deney kararının adı. decision: go, pivot, stop ya da risk_proceed.
  ///
  /// In tr, this message translates to:
  /// **'{decision, select, go{Devam} pivot{Pivot} stop{Bırak} risk_proceed{Riskle ilerle} other{}}'**
  String experimentDecisionName(String decision);

  /// Olay: deney kararı verildi. decision: kararın Türkçe adı.
  ///
  /// In tr, this message translates to:
  /// **'Deney kararı: {decision}'**
  String experimentDecisionEvent(String decision);

  /// Karar ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Deney kararı'**
  String get experimentDecisionTitle;

  /// Karar ekranı: seçeneğin açıklaması. decision: go, pivot, stop ya da risk_proceed.
  ///
  /// In tr, this message translates to:
  /// **'{decision, select, go{Gerçek sonuç eşiği geçti ve kanıtla destekleniyor.} pivot{Bu hipotezi bırakıp yenisini yaz.} stop{Bu hipotezin peşini bırak. Fikir Go\'da kalır.} risk_proceed{Doğrulanmadan ilerle. Doğrulanmış sayılmaz; bu deneyde sonradan Devam seçilemez.} other{}}'**
  String experimentDecisionDescription(String decision);

  /// Karar ekranı: sonuç olmadığı için kapalı seçenek.
  ///
  /// In tr, this message translates to:
  /// **'Önce sonucu yaz.'**
  String get experimentDecisionNeedsResult;

  /// Karar ekranı: sonuç eşiği geçmediği için kapalı seçenek.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç başarı eşiğini karşılamıyor.'**
  String get experimentDecisionBelowThreshold;

  /// Karar ekranı: sonucun kaynağı gerçek olmadığı için kapalı seçenek.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç gerçek olarak işaretlenmemiş.'**
  String get experimentDecisionNotReal;

  /// Karar ekranı: fikir Go olmadığı için kapalı seçenek.
  ///
  /// In tr, this message translates to:
  /// **'Fikir artık Go durumunda değil.'**
  String get experimentDecisionIdeaNotGo;

  /// Karar ekranı: uygun kanıt olmadığı için kapalı seçenek.
  ///
  /// In tr, this message translates to:
  /// **'Uygun kanıt yok.'**
  String get experimentDecisionNoEvidence;

  /// Karar ekranı: kapalı Bırak seçeneği.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç yazılınca ya da son gün geçince açılır.'**
  String get experimentDecisionStopLocked;

  /// Karar ekranı: Pivot seçilince açılan bölümün başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yeni hipotez'**
  String get experimentDecisionPivotTitle;

  /// Karar ekranı: kaydet düğmesinin üstündeki uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Karar bir kez verilir, değişmez.'**
  String get experimentDecisionImmutable;

  /// Karar ekranı: sabit not.
  ///
  /// In tr, this message translates to:
  /// **'Bu karar deney içindir. Fikrin Go kararını değiştirmez ve ticari onay değildir.'**
  String get experimentDecisionScopeNote;

  /// Karar ekranı: karar daha önce verilmiş.
  ///
  /// In tr, this message translates to:
  /// **'Bu deneyin kararı zaten verilmiş.'**
  String get experimentDecisionExists;

  /// Karar ekranı: kural karara izin vermedi.
  ///
  /// In tr, this message translates to:
  /// **'Bu karar şu an verilemiyor.'**
  String get experimentDecisionNotAllowed;

  /// Karar ekranı: Devam kararının dayanacağı kanıtın seçildiği bölümün başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Dayandığın kanıt'**
  String get experimentDecisionEvidenceTitle;

  /// Karar ekranı: uygun kanıt yokken ne gerektiği.
  ///
  /// In tr, this message translates to:
  /// **'Devam için elle girilmiş, destekleyen, en az orta güçte bir kanıt gerekir. Dosyadan aktarılan kanıt sayılmaz.'**
  String get experimentDecisionEvidenceNeeded;

  /// Karar ekranı: bugün tarihli kanıtın seçilebileceği yerel saat (HH:mm).
  ///
  /// In tr, this message translates to:
  /// **'Bugün tarihli kanıt saat {time}\'ten sonra seçilebilir.'**
  String experimentDecisionEvidencePending(String time);

  /// Projeye dönüştürme uyarısı: karar "Bırak".
  ///
  /// In tr, this message translates to:
  /// **'Bu deneyde bırakma kararı verdin: “{hypothesis}”.'**
  String experimentNoticeStopped(String hypothesis);

  /// Projeye dönüştürme uyarısı: sonuç bırakma eşiğinde, karar yok.
  ///
  /// In tr, this message translates to:
  /// **'Deney başarısız: “{hypothesis}”.'**
  String experimentNoticeFailed(String hypothesis);

  /// Projeye dönüştürme uyarısı: sonuç iki eşiğin arasında, karar yok.
  ///
  /// In tr, this message translates to:
  /// **'Deneyin sonucu belirsiz: “{hypothesis}”.'**
  String experimentNoticeInconclusive(String hypothesis);

  /// Projeye dönüştürme uyarısı: süre geçti, sonuç yok.
  ///
  /// In tr, this message translates to:
  /// **'Deneyin süresi geçti, sonucu yazılmadı: “{hypothesis}”.'**
  String experimentNoticeOverdue(String hypothesis);

  /// Projeye dönüştürme uyarısı: eşik geçildi ama kaynak gerçek değil, karar yok.
  ///
  /// In tr, this message translates to:
  /// **'Deney eşiği geçti ama sonucun gerçek olduğu yazılmadı: “{hypothesis}”.'**
  String experimentNoticeUnverifiedSuccess(String hypothesis);

  /// Projeye dönüştürme uyarısı: karar "Riskle ilerle".
  ///
  /// In tr, this message translates to:
  /// **'Riskle ilerleme kararı verdin; hipotez doğrulanmadı: “{hypothesis}”.'**
  String experimentNoticeRiskAccepted(String hypothesis);

  /// Projeye dönüştürme uyarısı: hipotezin deneyi yok.
  ///
  /// In tr, this message translates to:
  /// **'Bu hipotez henüz denenmedi: “{hypothesis}”.'**
  String experimentNoticeUntested(String hypothesis);

  /// Projeye dönüştürme uyarısı: deney sürüyor.
  ///
  /// In tr, this message translates to:
  /// **'Deney sürüyor, son gün {date}: “{hypothesis}”.'**
  String experimentNoticeRunning(String date, String hypothesis);

  /// Projeye dönüştürme uyarısı: gerçek ve başarılı sonuç, karar yok.
  ///
  /// In tr, this message translates to:
  /// **'Deney başarılı, kararını bekliyor: “{hypothesis}”.'**
  String experimentNoticeSucceeded(String hypothesis);

  /// Projeye dönüştürme uyarısı: karar "Pivot".
  ///
  /// In tr, this message translates to:
  /// **'Pivot kararı verdin: “{hypothesis}”.'**
  String experimentNoticePivoted(String hypothesis);

  /// Projeye dönüştürme uyarısı: karar "Devam".
  ///
  /// In tr, this message translates to:
  /// **'Deney hipotezi destekledi, devam kararı verdin: “{hypothesis}”.'**
  String experimentNoticeContinued(String hypothesis);

  /// Projeye dönüştürme uyarısı: fikrin hipotezi yok.
  ///
  /// In tr, this message translates to:
  /// **'Bu fikir için deney yapılmadı.'**
  String get experimentNoticeNoHypothesis;

  /// Projeye dönüştürme uyarısı: deneyler okunamadı.
  ///
  /// In tr, this message translates to:
  /// **'Deneyler yüklenemedi; sonucu görmeden ilerliyorsun.'**
  String get experimentNoticeLoadFailed;

  /// Projeye dönüştürme uyarısı: "Riskle ilerle" cümlesinin eki, sonuç bırakma eşiğindeyken.
  ///
  /// In tr, this message translates to:
  /// **'Sonuç başarısız.'**
  String get experimentNoticeResultFailed;

  /// Projeye dönüştürme uyarısı: cümlenin eki, yazılmayan kayıt sayısı.
  ///
  /// In tr, this message translates to:
  /// **'Deney bölümünde {count} kayıt daha var.'**
  String experimentNoticeRemaining(int count);

  /// Geri alma eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Havuza geri al'**
  String get reopen;

  /// RADAR-1: go kararlı fikrin detayında birincil eylem; yeni proje sayfasını doldurulmuş açar.
  ///
  /// In tr, this message translates to:
  /// **'Projeye dönüştür'**
  String get convertToProject;

  /// RADAR-2b: go kararlı fikirden açılmış aktif proje varsa fikir detayındaki birincil eylem; o projeyi açar.
  ///
  /// In tr, this message translates to:
  /// **'Projeye git'**
  String get goToProject;

  /// Fikirden doldurulan proje metninde karar gerekçesi satırı.
  ///
  /// In tr, this message translates to:
  /// **'Karar gerekçesi: {text}'**
  String projectSeedRationale(String text);

  /// Fikirden doldurulan proje metninde kabul edilmiş araştırma dosyasının özeti satırı.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma özeti: {text}'**
  String projectSeedBriefSummary(String text);

  /// Fikirden doldurulan proje metninde kanıt bölümünün başlık satırı.
  ///
  /// In tr, this message translates to:
  /// **'Kanıtlar:'**
  String get projectSeedEvidenceTitle;

  /// Fikirden doldurulan proje metninde tek kanıt satırı: yön, güç, kaynak ve iddia.
  ///
  /// In tr, this message translates to:
  /// **'- {polarity} · {strength} · {source}: {claim}'**
  String projectSeedEvidenceLine(
    String polarity,
    String strength,
    String source,
    String claim,
  );

  /// Fikirden doldurulan proje metninde sınıra sığmayan kanıtların sayısı.
  ///
  /// In tr, this message translates to:
  /// **'Yer kalmadığı için {count} kanıt yazılmadı.'**
  String projectSeedEvidenceOmitted(int count);

  /// Geri alma sayfasının açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Fikir havuza döner ve 24 saat bekleme yeniden başlar.'**
  String get reopenBody;

  /// Geri alma gerekçesi etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Neden geri alıyorsun?'**
  String get reopenReasonLabel;

  /// Geri alma onay düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get reopenSubmit;

  /// Kural sayfası: beklemeyi seç.
  ///
  /// In tr, this message translates to:
  /// **'Bekle'**
  String get ruleWait;

  /// Kural sayfası: gerekçeyle aş.
  ///
  /// In tr, this message translates to:
  /// **'Gerekçeyle aş'**
  String get ruleOverride;

  /// İstisna gerekçesi alan etiketi.
  ///
  /// In tr, this message translates to:
  /// **'İstisna gerekçesi'**
  String get ruleReasonLabel;

  /// İstisna gerekçesi yer tutucusu.
  ///
  /// In tr, this message translates to:
  /// **'Örn. rakip dün çıktı, beklemek pahalı…'**
  String get ruleReasonHint;

  /// İstisna notu.
  ///
  /// In tr, this message translates to:
  /// **'İstisna olay kaydına yazılır.'**
  String get ruleOverrideNote;

  /// K1 kural sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmada zaten bir fikir var'**
  String get ruleK1Title;

  /// K2 kural sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İki aktif proje var'**
  String get ruleK2Title;

  /// K3 kural sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Kabul edilmiş araştırma dosyası yok'**
  String get ruleK3Title;

  /// K4 kural sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Bu fikir havuzda yeni'**
  String get ruleK4Title;

  /// K5 kural sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Bir projede {days} gündür kanıt yok'**
  String ruleK5Title(int days);

  /// K5 kural sayfası başlığı, hiç kanıt yokken.
  ///
  /// In tr, this message translates to:
  /// **'Bir projede hiç kanıt yok'**
  String get ruleK5TitleNoEvidence;

  /// K1 kural sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Aynı anda tek fikir araştırılır. Önce onu karara bağla.'**
  String get ruleK1Body;

  /// K2 kural sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Yeni proje için birini duraklat. Üçüncü proje ilk ikisini yavaşlatır.'**
  String get ruleK2Body;

  /// K3 kural sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Go kararı araştırmaya dayanır. No-go ve park her zaman serbest.'**
  String get ruleK3Body;

  /// K4 kural sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'{hours} saat sonra araştırmaya alınabilir. Bekleme, hevesi gerçek ihtiyaçtan ayırmak için var.'**
  String ruleK4Body(int hours);

  /// K5 kural sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Yeni araştırma başlamadan önce o işi ilerlet ya da dürüstçe duraklat.'**
  String get ruleK5Body;

  /// K1 kural sayfasındaki eylem: araştırmadaki fikre gider.
  ///
  /// In tr, this message translates to:
  /// **'Fikre git'**
  String get ruleGoToIdea;

  /// K1 ihlal metni.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmada zaten bir fikir var. Önce onu karara bağla.'**
  String get violationK1;

  /// K2 ihlal metni.
  ///
  /// In tr, this message translates to:
  /// **'İki aktif proje var. Yeni proje için birini duraklat.'**
  String get violationK2;

  /// K3 ihlal metni.
  ///
  /// In tr, this message translates to:
  /// **'Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.'**
  String get violationK3;

  /// K4 ihlal metni.
  ///
  /// In tr, this message translates to:
  /// **'Bu fikir havuzda yeni. {hours} saat sonra araştırmaya alınabilir.'**
  String violationK4(int hours);

  /// K5 ihlal metni.
  ///
  /// In tr, this message translates to:
  /// **'Aktif bir projede {days} gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.'**
  String violationK5(int days);

  /// K5 ihlal metni, hiç kanıt yokken.
  ///
  /// In tr, this message translates to:
  /// **'Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.'**
  String get violationK5NoEvidence;

  /// KANIT kural sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Destekleyen kanıt yok'**
  String get ruleKanitTitle;

  /// KANIT kural sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Go için fikri destekleyen en az bir kanıt gerekir. Önce kanıt ekle ya da gerekçeyle aş.'**
  String get ruleKanitBody;

  /// KANIT ihlal metni.
  ///
  /// In tr, this message translates to:
  /// **'Destekleyen kanıt yok. Go kararı en az bir destekleyen kanıta dayanmalı.'**
  String get ruleKanitViolation;

  /// Karar sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Bu fikir yapılmalı mı?'**
  String get decisionTitle;

  /// Karar sayfası: Go, No-go, Park seçeneklerinin etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Karar'**
  String get decisionVerdictLegend;

  /// Karar gerekçesi etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Gerekçe'**
  String get decisionRationaleLabel;

  /// Karar gerekçesi yer tutucusu.
  ///
  /// In tr, this message translates to:
  /// **'Örn. üç rakibin hiçbiri mobilde değil…'**
  String get decisionRationaleHint;

  /// Karar sayfası notu.
  ///
  /// In tr, this message translates to:
  /// **'Kendi cümlenle yaz. Öneriden kopyalanmaz.'**
  String get decisionOwnWords;

  /// Reddedilen alternatif etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Reddedilen alternatif'**
  String get decisionRejectedLabel;

  /// Reddedilen alternatif yer tutucusu.
  ///
  /// In tr, this message translates to:
  /// **'Örn. önce yalnızca web sürümü…'**
  String get decisionRejectedHint;

  /// Yeniden bakma tarihi etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden bakma tarihi'**
  String get decisionRevisitLabel;

  /// Tarih seçme eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Tarih seç (isteğe bağlı)'**
  String get decisionRevisitPick;

  /// Karar gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Kararı kaydet'**
  String get decisionSubmit;

  /// Karar ekranı kanıt özeti kartının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Kanıt'**
  String get decisionEvidenceTitle;

  /// Karar ekranı kanıt özeti sayıları.
  ///
  /// In tr, this message translates to:
  /// **'{supports} destekleyen · {contradicts} çelişen · puan {score}'**
  String decisionEvidenceCounts(int supports, int contradicts, int score);

  /// Karar ekranı: fikrin hiç kanıtı yok.
  ///
  /// In tr, this message translates to:
  /// **'Henüz kanıt yok.'**
  String get decisionEvidenceNone;

  /// Karar ekranı kanıt kartında çelişen iddiaların başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Çelişen iddialar'**
  String get decisionEvidenceContradictsHeading;

  /// Karar ekranı: kanıt akışı hata verdi.
  ///
  /// In tr, this message translates to:
  /// **'Kanıtlar yüklenemedi.'**
  String get decisionEvidenceError;

  /// Go seçiliyken çelişen kanıt varsa çıkan not; denetim yapmaz.
  ///
  /// In tr, this message translates to:
  /// **'{count} çelişen kanıt var; gerekçende bunlara değin.'**
  String decisionEvidenceContradictNote(int count);

  /// Karar ekranı: Go'nun anlamı.
  ///
  /// In tr, this message translates to:
  /// **'Go, fikri doğrulamaya aday yapar. Ticari onay değildir; deney ve kanıt sonra gelir.'**
  String get decisionEvidenceGoMeaning;

  /// Go kuralı notu.
  ///
  /// In tr, this message translates to:
  /// **'Go kararı yalnızca araştırmadaki fikre verilir.'**
  String get goOnlyFromResearch;

  /// Karar listesi başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Karara bağlanan'**
  String get decidedTitle;

  /// Filtre: hepsi.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get filterAll;

  /// Sırada bekleyen karar etiketi.
  ///
  /// In tr, this message translates to:
  /// **'sırada'**
  String get queued;

  /// Karar etiketi ve kısa not (ör. "Go · sırada").
  ///
  /// In tr, this message translates to:
  /// **'{tag} · {note}'**
  String tagWithNote(String tag, String note);

  /// Park kartında etiketin altındaki ayrı satır.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden bak: {date}'**
  String revisitLine(String date);

  /// Yeniden bakma satırı.
  ///
  /// In tr, this message translates to:
  /// **'{date} tarihinde yeniden bak'**
  String revisitOn(String date);

  /// Boş karar listesi.
  ///
  /// In tr, this message translates to:
  /// **'Henüz karara bağlanan fikir yok.'**
  String get emptyDecided;

  /// Karar kartı başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Karar'**
  String get decisionCardTitle;

  /// Bayat durum uyarısı.
  ///
  /// In tr, this message translates to:
  /// **'Bu fikir başka yerde değişti.'**
  String get staleIdea;

  /// Yenileme eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get refresh;

  /// Beklenmeyen hata mesajı.
  ///
  /// In tr, this message translates to:
  /// **'Bir şey ters gitti ({code}).'**
  String unexpectedError(String code);

  /// Başlık doğrulama hatası.
  ///
  /// In tr, this message translates to:
  /// **'Başlık 1-120 karakter olmalı.'**
  String get fieldErrorTitle;

  /// Gerekçe doğrulama hatası.
  ///
  /// In tr, this message translates to:
  /// **'Gerekçe boş olamaz.'**
  String get fieldErrorRationale;

  /// Reddedilen alternatif doğrulama hatası.
  ///
  /// In tr, this message translates to:
  /// **'Go kararında reddedilen alternatifi yaz.'**
  String get fieldErrorRejected;

  /// Neden doğrulama hatası.
  ///
  /// In tr, this message translates to:
  /// **'Gerekçe boş olamaz.'**
  String get fieldErrorReason;

  /// Fikir detayı ekranının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Fikir'**
  String get ideaDetailTitle;

  /// Bugün ya da dün olmayan zaman ifadesi (ör. "20 Kasım 2026 20:05").
  ///
  /// In tr, this message translates to:
  /// **'{date} {time}'**
  String whenDate(String date, String time);

  /// Geçmiş satırının zamanı: bugün.
  ///
  /// In tr, this message translates to:
  /// **'Bugün {time}'**
  String historyToday(String time);

  /// Geçmiş satırının zamanı: dün.
  ///
  /// In tr, this message translates to:
  /// **'Dün {time}'**
  String historyYesterday(String time);

  /// Geri düğmesinin etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Geri'**
  String get back;

  /// Araştırma istemini paylaşım sayfasına verir ve panoya kopyalar (A1, A5).
  ///
  /// In tr, this message translates to:
  /// **'Ajana ver'**
  String get handToAgent;

  /// Panoya kopyalama bildirimi.
  ///
  /// In tr, this message translates to:
  /// **'Kopyalandı'**
  String get copied;

  /// Odak kartında gelen ya da kabul edilmiş dosyayı açar (A1).
  ///
  /// In tr, this message translates to:
  /// **'İncele'**
  String get review;

  /// A1 odak kartı dosya durumu: dosya yok.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası bekleniyor'**
  String get briefWaiting;

  /// A1 odak kartı dosya durumu: bekleyen dosya.
  ///
  /// In tr, this message translates to:
  /// **'Dosya geldi, karar bekliyor'**
  String get briefArrived;

  /// A1 odak kartı dosya durumu: reddedilmiş dosya.
  ///
  /// In tr, this message translates to:
  /// **'Dosya reddedildi, yenisi bekleniyor'**
  String get briefRejectedLine;

  /// A1 odak kartı dosya durumu: kabul edilmiş dosya.
  ///
  /// In tr, this message translates to:
  /// **'Dosya kabul edildi, karar bekliyor'**
  String get briefAcceptedLine;

  /// A5 dosya kartı başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası'**
  String get briefCardTitle;

  /// A5 dosya kartı etiketi: dosya yok.
  ///
  /// In tr, this message translates to:
  /// **'Bekleniyor'**
  String get briefTagWaiting;

  /// A5 dosya kartı etiketi: dosya reddedildi.
  ///
  /// In tr, this message translates to:
  /// **'Reddedildi'**
  String get briefTagRejected;

  /// Dosya kartı etiketi: bekleyen dosya.
  ///
  /// In tr, this message translates to:
  /// **'Ajan önerisi'**
  String get briefTagSuggested;

  /// Dosya kartı etiketi: kabul edilmiş dosya.
  ///
  /// In tr, this message translates to:
  /// **'Kabul edildi'**
  String get briefTagAccepted;

  /// A5 kartının üstündeki ret gerekçesi satırı.
  ///
  /// In tr, this message translates to:
  /// **'Önceki dosya reddedildi: {reason}'**
  String briefRejectedWith(String reason);

  /// A5 adım 1 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İstemi ajana ver'**
  String get briefStep1Title;

  /// A5 adım 1 açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Fikir bağlamı ve araştırma kuralları tek metin olarak paylaşılır.'**
  String get briefStep1Body;

  /// A5 adım 1 açıklaması: önceki dosya reddedildiyse.
  ///
  /// In tr, this message translates to:
  /// **'Ret gerekçesi isteme eklenir.'**
  String get briefStep1Rejected;

  /// A5 adım 2 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Ajan araştırsın'**
  String get briefStep2Title;

  /// A5 adım 2 açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Claude ya da Codex güncel kaynaklarla dosyayı hazırlar.'**
  String get briefStep2Body;

  /// A5 adım 3 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Dosyayı içe aktar'**
  String get briefStep3Title;

  /// A5 adım 3 açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Panodan, dosyadan ya da paylaşarak.'**
  String get briefStep3Body;

  /// A5 adım 3 düğmesi; A6 sayfasını açar.
  ///
  /// In tr, this message translates to:
  /// **'İçe aktar'**
  String get importAction;

  /// A5 kartının altındaki not.
  ///
  /// In tr, this message translates to:
  /// **'Ajan yalnızca öneri yazar; karar sende.'**
  String get briefAgentNote;

  /// A6 alt sayfa başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Dosyayı içe aktar'**
  String get importSheetTitle;

  /// Alt sayfayı kapatma düğmesinin etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// A6 kaynak seçeneği: pano.
  ///
  /// In tr, this message translates to:
  /// **'Panodan yapıştır'**
  String get importFromClipboard;

  /// A6 kaynak seçeneği: dosya seçici.
  ///
  /// In tr, this message translates to:
  /// **'Dosya seç'**
  String get importPickFile;

  /// İçe aktarma başarı bildirimi.
  ///
  /// In tr, this message translates to:
  /// **'Dosya içe aktarıldı'**
  String get importDone;

  /// A6 hata kutusu başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Dosya {count} yerde şemaya uymuyor'**
  String briefIssuesTitle(int count);

  /// A6 hata kutusunun altındaki ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Hataları ajana geri ver, düzeltilmiş dosyayı yeniden içe aktar.'**
  String get briefIssuesHint;

  /// A6: ajana verilecek hata metnini panoya koyar.
  ///
  /// In tr, this message translates to:
  /// **'Hataları kopyala'**
  String get copyIssues;

  /// Yeniden deneme düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden dene'**
  String get retry;

  /// "Hataları kopyala" metninin ilk satırı (KAPSAM §5.3).
  ///
  /// In tr, this message translates to:
  /// **'Founder OS araştırma dosyası doğrulamadan geçmedi ({count} hata). Düzeltip JSON bloğunu yeniden ver:'**
  String briefIssuesForAgent(int count);

  /// İçe aktarma hatası: pano boş.
  ///
  /// In tr, this message translates to:
  /// **'Panoda metin yok.'**
  String get importClipboardEmpty;

  /// İçe aktarma hatası: seçilen dosya okunamadı.
  ///
  /// In tr, this message translates to:
  /// **'Dosya okunamadı.'**
  String get importFileUnreadable;

  /// İçe aktarma hatası: paylaşım okunamadı.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılan içerik okunamadı.'**
  String get importShareUnreadable;

  /// İçe aktarma hatası: 1 MB sınırı.
  ///
  /// In tr, this message translates to:
  /// **'Dosya çok büyük (en fazla 1 MB).'**
  String get importTooLarge;

  /// İçe aktarma hatası: boş metin.
  ///
  /// In tr, this message translates to:
  /// **'Metin boş.'**
  String get importEmpty;

  /// İçe aktarma hatası: JSON bloğu yok.
  ///
  /// In tr, this message translates to:
  /// **'Metinde JSON bloğu yok. Ajanın yanıtındaki ```json bloğunu kopyala.'**
  String get importNoJsonBlock;

  /// İçe aktarma hatası: bozuk JSON.
  ///
  /// In tr, this message translates to:
  /// **'JSON okunamadı. Bloğu eksiksiz kopyala.'**
  String get importInvalidJson;

  /// A7/A8 bölüm başlığı: özet.
  ///
  /// In tr, this message translates to:
  /// **'Özet'**
  String get briefSummary;

  /// A7/A8 bölüm başlığı: rakipler.
  ///
  /// In tr, this message translates to:
  /// **'Rakipler'**
  String get briefCompetitors;

  /// A7 satırı: şikâyet sayısı; A8'i açar.
  ///
  /// In tr, this message translates to:
  /// **'Şikâyetler · {count}'**
  String briefComplaintsRow(int count);

  /// A7 satırı: arama sorgusu sayısı; A8'i açar.
  ///
  /// In tr, this message translates to:
  /// **'Arama kaydı · {count}'**
  String briefSearchLogRow(int count);

  /// A7/A8 nötr kutu başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Ajanın önerisi: {verdict}'**
  String briefAgentVerdict(String verdict);

  /// A7 nötr kutu alt satırı; kaynak = farklı adres sayısı.
  ///
  /// In tr, this message translates to:
  /// **'{competitors} rakip · {complaints} şikâyet · {sources} kaynak'**
  String briefTotals(int competitors, int complaints, int sources);

  /// Dosyayı kabul et düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Kabul et'**
  String get briefAccept;

  /// Dosyayı reddet düğmesi ve ret sayfası onayı.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get briefReject;

  /// Kabulden sonra kısa bildirim.
  ///
  /// In tr, this message translates to:
  /// **'Dosya kabul edildi'**
  String get briefAcceptedNotice;

  /// Ret gerekçesi sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Dosyayı reddet'**
  String get briefRejectTitle;

  /// Ret gerekçesi sayfası açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Ret gerekçesi bir sonraki isteme eklenir.'**
  String get briefRejectBody;

  /// Ret gerekçesi alanı etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Neden reddediyorsun?'**
  String get briefRejectReasonLabel;

  /// A8 üst satırı: dosya panodan geldi.
  ///
  /// In tr, this message translates to:
  /// **'Panodan'**
  String get briefViaClipboard;

  /// A8 üst satırı: dosya dosya seçiciden geldi.
  ///
  /// In tr, this message translates to:
  /// **'Dosyadan'**
  String get briefViaFile;

  /// A8 üst satırı: dosya paylaşımla geldi.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşımla'**
  String get briefViaShare;

  /// A8 üst satırı: geliş yolu ve zaman.
  ///
  /// In tr, this message translates to:
  /// **'{source} · {time}'**
  String briefMeta(String source, String time);

  /// A8 bölümü: sorun.
  ///
  /// In tr, this message translates to:
  /// **'Sorun'**
  String get briefProblem;

  /// A8 sorun: kim.
  ///
  /// In tr, this message translates to:
  /// **'Kim'**
  String get briefWho;

  /// A8 sorun: acı.
  ///
  /// In tr, this message translates to:
  /// **'Acı'**
  String get briefPain;

  /// A8 sorun: bugünkü çözümler.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü çözümler'**
  String get briefAlternatives;

  /// A8 bölümü: talep sinyalleri.
  ///
  /// In tr, this message translates to:
  /// **'Talep sinyalleri'**
  String get briefDemand;

  /// Talep sinyali gücü etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{strength, select, weak{zayıf} medium{orta} strong{güçlü} other{}}'**
  String briefStrength(String strength);

  /// Rakip fiyatı satırı.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat: {value}'**
  String briefPricing(String value);

  /// Rakip boşluğu satırı.
  ///
  /// In tr, this message translates to:
  /// **'Boşluk: {value}'**
  String briefGap(String value);

  /// A8 bölümü: şikâyetler.
  ///
  /// In tr, this message translates to:
  /// **'Şikâyetler'**
  String get briefComplaints;

  /// A8 bölümü: düzenleme ve KVKK.
  ///
  /// In tr, this message translates to:
  /// **'Düzenleme ve KVKK'**
  String get briefRegulatory;

  /// Düzenleme kaydı risk satırı.
  ///
  /// In tr, this message translates to:
  /// **'Risk: {value}'**
  String briefRisk(String value);

  /// Düzenleme kaydı önlem satırı.
  ///
  /// In tr, this message translates to:
  /// **'Önlem: {value}'**
  String briefMitigation(String value);

  /// Düzenleme bölümünün altındaki not.
  ///
  /// In tr, this message translates to:
  /// **'Hukuki görüş değildir. Karardan önce bir uzmana danış.'**
  String get briefLegalNote;

  /// A8 bölümü: trendler.
  ///
  /// In tr, this message translates to:
  /// **'Trendler'**
  String get briefTrends;

  /// Her trend kaydının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'zayıf sinyal'**
  String get briefWeakSignal;

  /// A8 bölümü: platform seçenekleri.
  ///
  /// In tr, this message translates to:
  /// **'Platform seçenekleri'**
  String get briefPlatforms;

  /// Platform seçeneği neden satırı.
  ///
  /// In tr, this message translates to:
  /// **'Neden: {value}'**
  String briefWhy(String value);

  /// Platform seçeneği bedel satırı.
  ///
  /// In tr, this message translates to:
  /// **'Bedel: {value}'**
  String briefTradeoff(String value);

  /// A8 bölümü: riskler.
  ///
  /// In tr, this message translates to:
  /// **'Riskler'**
  String get briefRisks;

  /// A8 bölümü: açık sorular.
  ///
  /// In tr, this message translates to:
  /// **'Açık sorular'**
  String get briefOpenQuestions;

  /// Ajanın önerisi güven etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Güven: {level, select, low{düşük} medium{orta} high{yüksek} other{}}'**
  String briefConfidence(String level);

  /// A8 bölümü: arama kaydı.
  ///
  /// In tr, this message translates to:
  /// **'Arama kaydı'**
  String get briefSearchLog;

  /// A8 boş bölüm metni.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt yok.'**
  String get briefEmpty;

  /// Bölüm sayacının ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{count} kayıt'**
  String briefCount(int count);

  /// Kaynak linki dış tarayıcıda açılamadı.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı açılamadı.'**
  String get sourceOpenFailed;

  /// Kaynak linki uzun basınca panoya kopyalandı.
  ///
  /// In tr, this message translates to:
  /// **'Adres kopyalandı'**
  String get sourceCopied;

  /// A9 fikir kartı: bu turda kabul edilmiş dosya var.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası kabul edildi'**
  String get briefDecisionAccepted;

  /// K3 kural sayfası: fikrin detayına dön.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyasına dön'**
  String get ruleBackToBrief;

  /// Paylaşımla içe almada beklenmeyen hata.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşılan dosya içe alınamadı ({code}).'**
  String shareImportFailed(String code);

  /// Kaynak çipinin yanında erişim tarihi (web ile aynı).
  ///
  /// In tr, this message translates to:
  /// **'erişim {date}'**
  String briefAccessed(String date);

  /// Trend yönü satırı (web ile aynı adlar).
  ///
  /// In tr, this message translates to:
  /// **'Yön: {direction, select, up{yükseliyor} flat{yatay} down{düşüyor} unknown{bilinmiyor} other{}}'**
  String briefDirection(String direction);

  /// P5 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settingsTitle;

  /// P5 bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Köprü'**
  String get settingsBridgeSection;

  /// P5 adres alanı etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Adres'**
  String get settingsAddressLabel;

  /// P5 adres alanı örneği.
  ///
  /// In tr, this message translates to:
  /// **'http://100.x.y.z:5080'**
  String get settingsAddressHint;

  /// P5 geçersiz adres hatası.
  ///
  /// In tr, this message translates to:
  /// **'Adres http:// ya da https:// ile başlamalı.'**
  String get settingsAddressInvalid;

  /// P5 durum: eşleşme yok.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirilmedi'**
  String get settingsStatusNotPaired;

  /// P5 durum: eşleşmiş, henüz denenmedi.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirildi'**
  String get settingsStatusPaired;

  /// D9 bağlantı kartı başlığı: bağlı.
  ///
  /// In tr, this message translates to:
  /// **'Köprüye bağlı'**
  String get settingsStatusConnected;

  /// P5 durum: köprüye ulaşılamadı.
  ///
  /// In tr, this message translates to:
  /// **'Köprüye ulaşılamadı'**
  String get settingsStatusUnreachable;

  /// D9 bağlantı kartı başlığı: belirteç geçersiz.
  ///
  /// In tr, this message translates to:
  /// **'Belirteç geçersiz'**
  String get settingsStatusUnauthorized;

  /// P5 düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştir'**
  String get settingsPair;

  /// P5 düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantıyı dene'**
  String get settingsTest;

  /// P5 düğmesi; belirteci siler.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşmeyi kaldır'**
  String get settingsUnpair;

  /// Eşleştirme alt sayfası yönergesi.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarda köprü penceresinde yazan 6 haneli kodu gir.'**
  String get pairInstruction;

  /// Eşleştirme kodu alanı etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Kod'**
  String get pairCodeLabel;

  /// Eşleştirme başarı bildirimi.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirildi'**
  String get pairedNotice;

  /// Eşleştirme yanlış kod iletisi.
  ///
  /// In tr, this message translates to:
  /// **'Kod yanlış ya da süresi dolmuş. Köprüyü yeniden başlatıp yeni kodu gir.'**
  String get pairWrongCode;

  /// Köprüye ulaşılamadığında ileti.
  ///
  /// In tr, this message translates to:
  /// **'Köprüye ulaşılamadı. Bilgisayar açık ve Tailscale bağlı mı?'**
  String get bridgeUnreachableHint;

  /// P1 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Projeler'**
  String get projectsTitle;

  /// D2 "Yeni proje" düğmesi, D8 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yeni proje'**
  String get projectsNew;

  /// P1 boş durum.
  ///
  /// In tr, this message translates to:
  /// **'Henüz proje yok.'**
  String get projectsEmpty;

  /// D2 başlık etiketi: aktif proje sayısı ve köprünün sınırı.
  ///
  /// In tr, this message translates to:
  /// **'Aktif {n}/{max}'**
  String projectsActive(int n, int max);

  /// D2 grup başlığı: karar bekleyen projeler.
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekleyen'**
  String get projectsGroupAwaiting;

  /// D2 grup başlığı: takılan projeler.
  ///
  /// In tr, this message translates to:
  /// **'Takıldı'**
  String get projectsGroupFailed;

  /// D2 grup başlığı: süren projeler.
  ///
  /// In tr, this message translates to:
  /// **'Çalışıyor'**
  String get projectsGroupWorking;

  /// D2 grup başlığı: birleştirilen ve durdurulan projeler.
  ///
  /// In tr, this message translates to:
  /// **'Tamamlanan'**
  String get projectsGroupDone;

  /// D2 ikincil bağlantı: arşivlenmiş projeler ekranını açar (ARSIV-1).
  ///
  /// In tr, this message translates to:
  /// **'Arşiv'**
  String get archiveLink;

  /// Arşivlenmiş projeler ekranının başlığı (ARSIV-1).
  ///
  /// In tr, this message translates to:
  /// **'Arşivlenen projeler'**
  String get archiveTitle;

  /// Arşivlenmiş projeler ekranı boş durum (ARSIV-1).
  ///
  /// In tr, this message translates to:
  /// **'Arşivde proje yok.'**
  String get archiveEmpty;

  /// Arşiv satırında projenin kaldırılma tarihi (ARSIV-1).
  ///
  /// In tr, this message translates to:
  /// **'Kaldırıldı: {date}'**
  String archiveArchivedOn(String date);

  /// Arşiv satırında projenin son evresi (ARSIV-1).
  ///
  /// In tr, this message translates to:
  /// **'Son evre: {stage}'**
  String archiveLastStage(String stage);

  /// Köprü adresi ya da belirteci yok.
  ///
  /// In tr, this message translates to:
  /// **'Köprü bağlantısı kurulmadı.'**
  String get bridgeNotConfigured;

  /// Köprü 401 döndü.
  ///
  /// In tr, this message translates to:
  /// **'Belirteç geçersiz, yeniden eşleştir'**
  String get bridgeUnauthorized;

  /// Ayarlar'a götüren düğme.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlara git'**
  String get goToSettings;

  /// Göreli zaman: bir dakikadan az.
  ///
  /// In tr, this message translates to:
  /// **'az önce'**
  String get teamAgoNow;

  /// D2 kartı: süren projenin son olayının zamanı.
  ///
  /// In tr, this message translates to:
  /// **'şimdi'**
  String get teamNow;

  /// Göreli zaman: dakika.
  ///
  /// In tr, this message translates to:
  /// **'{count} dk önce'**
  String teamAgoMinutes(int count);

  /// Göreli zaman: saat.
  ///
  /// In tr, this message translates to:
  /// **'{count} sa önce'**
  String teamAgoHours(int count);

  /// Göreli zaman: gün.
  ///
  /// In tr, this message translates to:
  /// **'{count} gün önce'**
  String teamAgoDays(int count);

  /// No description provided for @teamStageResearch.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma'**
  String get teamStageResearch;

  /// No description provided for @teamStageScope.
  ///
  /// In tr, this message translates to:
  /// **'Kapsam'**
  String get teamStageScope;

  /// No description provided for @teamStagePlan.
  ///
  /// In tr, this message translates to:
  /// **'Plan'**
  String get teamStagePlan;

  /// No description provided for @teamStageSpec.
  ///
  /// In tr, this message translates to:
  /// **'Görev tanımı'**
  String get teamStageSpec;

  /// No description provided for @teamStageDevelop.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirme'**
  String get teamStageDevelop;

  /// No description provided for @teamStageVerify.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama'**
  String get teamStageVerify;

  /// No description provided for @teamStageReview.
  ///
  /// In tr, this message translates to:
  /// **'İnceleme'**
  String get teamStageReview;

  /// No description provided for @teamStageMerge.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirme'**
  String get teamStageMerge;

  /// Bilinmeyen aşama ya da evre.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmiyor'**
  String get teamUnknown;

  /// No description provided for @teamAgentResearcher.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmacı'**
  String get teamAgentResearcher;

  /// No description provided for @teamAgentChief.
  ///
  /// In tr, this message translates to:
  /// **'Şef'**
  String get teamAgentChief;

  /// No description provided for @teamAgentArchitect.
  ///
  /// In tr, this message translates to:
  /// **'Mimar'**
  String get teamAgentArchitect;

  /// No description provided for @teamAgentDeveloper.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirici'**
  String get teamAgentDeveloper;

  /// No description provided for @teamAgentReviewer.
  ///
  /// In tr, this message translates to:
  /// **'İnceleyici'**
  String get teamAgentReviewer;

  /// No description provided for @teamAgentBridge.
  ///
  /// In tr, this message translates to:
  /// **'Köprü'**
  String get teamAgentBridge;

  /// No description provided for @teamAgentUser.
  ///
  /// In tr, this message translates to:
  /// **'Sen'**
  String get teamAgentUser;

  /// Evre etiketi: iş sürüyor.
  ///
  /// In tr, this message translates to:
  /// **'{stage} sürüyor'**
  String teamPhaseWorking(String stage);

  /// No description provided for @teamPhaseAwaitingDecision.
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekliyor'**
  String get teamPhaseAwaitingDecision;

  /// No description provided for @teamPhaseFailed.
  ///
  /// In tr, this message translates to:
  /// **'Takıldı'**
  String get teamPhaseFailed;

  /// No description provided for @teamPhaseStopped.
  ///
  /// In tr, this message translates to:
  /// **'Durduruldu'**
  String get teamPhaseStopped;

  /// No description provided for @teamPhaseMerged.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirildi'**
  String get teamPhaseMerged;

  /// No description provided for @newProjectName.
  ///
  /// In tr, this message translates to:
  /// **'Ad'**
  String get newProjectName;

  /// No description provided for @newProjectIdea.
  ///
  /// In tr, this message translates to:
  /// **'Fikir'**
  String get newProjectIdea;

  /// P2 fikir alanı karakter sayacı.
  ///
  /// In tr, this message translates to:
  /// **'{count} / {max}'**
  String newProjectCounter(int count, int max);

  /// D8 açıklama metni.
  ///
  /// In tr, this message translates to:
  /// **'Fikrini yaz, ekip araştırmadan başlasın. İlk kararı kapsam geldiğinde sen vereceksin.'**
  String get newProjectIntro;

  /// D8 avatar satırının yanındaki yazı.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmacı hemen başlayacak'**
  String get newProjectStarts;

  /// P2 gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Ekibe ver'**
  String get newProjectSubmit;

  /// P3 menü düğmesi ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Seçenekler'**
  String get projectMenu;

  /// P3 menü: koşan ya da sıradaki işi iptal et.
  ///
  /// In tr, this message translates to:
  /// **'İşi iptal et'**
  String get projectCancelJob;

  /// İptal onayı gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Süren iş durur. Sonra yeniden deneyebilirsin.'**
  String get projectCancelJobBody;

  /// P3 menü: projeyi listeden kaldır.
  ///
  /// In tr, this message translates to:
  /// **'Projeyi kaldır'**
  String get projectArchive;

  /// Kaldırma onayı gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Proje listeden kalkar; bilgisayardaki klasör silinmez.'**
  String get projectArchiveBody;

  /// D3 takım şeridi: rol çalışıyor.
  ///
  /// In tr, this message translates to:
  /// **'Çalışıyor'**
  String get teamMemberWorking;

  /// D3 takım şeridi: rolün işi bitti.
  ///
  /// In tr, this message translates to:
  /// **'Bitti'**
  String get teamMemberDone;

  /// D3 takım şeridi: rolün işi düştü.
  ///
  /// In tr, this message translates to:
  /// **'Takıldı'**
  String get teamMemberFailed;

  /// Karar kartı: onay.
  ///
  /// In tr, this message translates to:
  /// **'Onayla'**
  String get gateApprove;

  /// Karar kartı: ret.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get gateReject;

  /// Onay bildirimi.
  ///
  /// In tr, this message translates to:
  /// **'Onaylandı'**
  String get gateApproved;

  /// Ret alt sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Projeyi durdur'**
  String get gateRejectTitle;

  /// Ret alt sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'Reddedersen proje durur.'**
  String get gateRejectBody;

  /// Ret gerekçe alanı etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Neden reddediyorsun?'**
  String get gateRejectReason;

  /// Takıldı kartı: iş iptal edildi, hata metni yok.
  ///
  /// In tr, this message translates to:
  /// **'İş iptal edildi.'**
  String get failureCancelled;

  /// Takıldı kartı: hata metni yok.
  ///
  /// In tr, this message translates to:
  /// **'İş hata verdi.'**
  String get failureUnknown;

  /// P3 akış başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Akış'**
  String get feedTitle;

  /// P3 akış boş.
  ///
  /// In tr, this message translates to:
  /// **'Henüz olay yok.'**
  String get feedEmpty;

  /// D10: kullanıcı aşağıdayken yeni olay geldi (yeni olaylar üstte).
  ///
  /// In tr, this message translates to:
  /// **'Yeni olaylar ↑'**
  String get feedNewEvents;

  /// Akış koptuğunda şerit.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı koptu, yeniden deneniyor…'**
  String get feedReconnecting;

  /// P4 başlığı: ileti olayı.
  ///
  /// In tr, this message translates to:
  /// **'İleti'**
  String get documentMessage;

  /// P4 başlığı: hata metni.
  ///
  /// In tr, this message translates to:
  /// **'Hata'**
  String get documentError;

  /// P4 kopyala düğmesi ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Kopyala'**
  String get documentCopy;

  /// P4 kopyalama bildirimi.
  ///
  /// In tr, this message translates to:
  /// **'Kopyalandı'**
  String get documentCopied;

  /// P4: belge içeriği yok.
  ///
  /// In tr, this message translates to:
  /// **'Belge bulunamadı.'**
  String get documentMissing;

  /// İnsan diliyle etkinlik (geçmiş zaman): WebSearch.
  ///
  /// In tr, this message translates to:
  /// **'Web\'de arama yaptı: {query}'**
  String activityWebSearch(String query);

  /// İnsan diliyle etkinlik (şimdiki zaman): WebSearch.
  ///
  /// In tr, this message translates to:
  /// **'Web\'de arama yapıyor: {query}'**
  String activityWebSearchNow(String query);

  /// İnsan diliyle etkinlik (geçmiş zaman): WebFetch.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa okudu: {domain}'**
  String activityWebFetch(String domain);

  /// İnsan diliyle etkinlik (şimdiki zaman): WebFetch.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa okuyor: {domain}'**
  String activityWebFetchNow(String domain);

  /// İnsan diliyle etkinlik (geçmiş zaman): FileRead.
  ///
  /// In tr, this message translates to:
  /// **'{file} dosyasını okudu'**
  String activityFileRead(String file);

  /// İnsan diliyle etkinlik (şimdiki zaman): FileRead.
  ///
  /// In tr, this message translates to:
  /// **'{file} dosyasını okuyor'**
  String activityFileReadNow(String file);

  /// İnsan diliyle etkinlik (geçmiş zaman): FileWrite.
  ///
  /// In tr, this message translates to:
  /// **'{file} dosyasını yazdı'**
  String activityFileWrite(String file);

  /// İnsan diliyle etkinlik (şimdiki zaman): FileWrite.
  ///
  /// In tr, this message translates to:
  /// **'{file} dosyasını yazıyor'**
  String activityFileWriteNow(String file);

  /// İnsan diliyle etkinlik (geçmiş zaman): FileEdit.
  ///
  /// In tr, this message translates to:
  /// **'{file} dosyasını düzenledi'**
  String activityFileEdit(String file);

  /// İnsan diliyle etkinlik (şimdiki zaman): FileEdit.
  ///
  /// In tr, this message translates to:
  /// **'{file} dosyasını düzenliyor'**
  String activityFileEditNow(String file);

  /// İnsan diliyle etkinlik (geçmiş zaman): FileSearch.
  ///
  /// In tr, this message translates to:
  /// **'Dosyalarda arama yaptı'**
  String get activityFileSearch;

  /// İnsan diliyle etkinlik (şimdiki zaman): FileSearch.
  ///
  /// In tr, this message translates to:
  /// **'Dosyalarda arama yapıyor'**
  String get activityFileSearchNow;

  /// İnsan diliyle etkinlik (geçmiş zaman): TestsRun.
  ///
  /// In tr, this message translates to:
  /// **'Testleri çalıştırdı'**
  String get activityTestsRun;

  /// İnsan diliyle etkinlik (şimdiki zaman): TestsRun.
  ///
  /// In tr, this message translates to:
  /// **'Testleri çalıştırıyor'**
  String get activityTestsRunNow;

  /// İnsan diliyle etkinlik (geçmiş zaman): AnalyzeRun.
  ///
  /// In tr, this message translates to:
  /// **'Kodu denetledi'**
  String get activityAnalyzeRun;

  /// İnsan diliyle etkinlik (şimdiki zaman): AnalyzeRun.
  ///
  /// In tr, this message translates to:
  /// **'Kodu denetliyor'**
  String get activityAnalyzeRunNow;

  /// İnsan diliyle etkinlik (geçmiş zaman): ProjectCreated.
  ///
  /// In tr, this message translates to:
  /// **'Flutter projesini kurdu'**
  String get activityProjectCreated;

  /// İnsan diliyle etkinlik (şimdiki zaman): ProjectCreated.
  ///
  /// In tr, this message translates to:
  /// **'Flutter projesini kuruyor'**
  String get activityProjectCreatedNow;

  /// İnsan diliyle etkinlik (geçmiş zaman): PackagesFetched.
  ///
  /// In tr, this message translates to:
  /// **'Paketleri indirdi'**
  String get activityPackagesFetched;

  /// Etkinlik: köprünün paket doğrulama satırı.
  ///
  /// In tr, this message translates to:
  /// **'Paketler indirildi'**
  String get activityPackagesVerified;

  /// İnsan diliyle etkinlik (şimdiki zaman): PackagesFetched.
  ///
  /// In tr, this message translates to:
  /// **'Paketleri indiriyor'**
  String get activityPackagesFetchedNow;

  /// İnsan diliyle etkinlik (geçmiş zaman): CodeFormatted.
  ///
  /// In tr, this message translates to:
  /// **'Kodu biçimlendirdi'**
  String get activityCodeFormatted;

  /// İnsan diliyle etkinlik (şimdiki zaman): CodeFormatted.
  ///
  /// In tr, this message translates to:
  /// **'Kodu biçimlendiriyor'**
  String get activityCodeFormattedNow;

  /// İnsan diliyle etkinlik (geçmiş zaman): CommandRun.
  ///
  /// In tr, this message translates to:
  /// **'Komut çalıştırdı: {command}'**
  String activityCommandRun(String command);

  /// İnsan diliyle etkinlik (şimdiki zaman): CommandRun.
  ///
  /// In tr, this message translates to:
  /// **'Komut çalıştırıyor: {command}'**
  String activityCommandRunNow(String command);

  /// Etkinlik: reddedilen araç (soluk gösterilir).
  ///
  /// In tr, this message translates to:
  /// **'Bir komut reddedildi: {tool}'**
  String activityDenied(String tool);

  /// Etkinlik: köprünün doğrulama satırı.
  ///
  /// In tr, this message translates to:
  /// **'Testler geçti'**
  String get activityTestsPassed;

  /// Etkinlik: köprünün doğrulama satırı.
  ///
  /// In tr, this message translates to:
  /// **'Testler başarısız'**
  String get activityTestsFailed;

  /// Etkinlik: köprünün doğrulama satırı.
  ///
  /// In tr, this message translates to:
  /// **'Kod denetimi temiz'**
  String get activityAnalyzePassed;

  /// Etkinlik: köprünün doğrulama satırı.
  ///
  /// In tr, this message translates to:
  /// **'Kod denetimi başarısız'**
  String get activityAnalyzeFailed;

  /// Etkinlik: araştırma aşaması bitti.
  ///
  /// In tr, this message translates to:
  /// **'Araştırmayı bitirdi'**
  String get activityResearchFinished;

  /// Etkinlik: kapsam aşaması bitti.
  ///
  /// In tr, this message translates to:
  /// **'Kapsamı yazdı'**
  String get activityScopeFinished;

  /// Etkinlik: geliştirme aşaması bitti.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirmeyi bitirdi'**
  String get activityDevelopFinished;

  /// Etkinlik: inceleme aşaması bitti.
  ///
  /// In tr, this message translates to:
  /// **'İncelemeyi bitirdi'**
  String get activityReviewFinished;

  /// Etkinlik: kapsam kapısı açıldı.
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekliyor: kapsam'**
  String get activityAwaitingScope;

  /// Etkinlik: birleştirme kapısı açıldı.
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekliyor: birleştirme'**
  String get activityAwaitingMerge;

  /// Etkinlik: kullanıcı kapsamı onayladı.
  ///
  /// In tr, this message translates to:
  /// **'Kapsamı onayladın'**
  String get activityApprovedScope;

  /// Etkinlik: kullanıcı birleştirmeyi onayladı.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirmeyi onayladın'**
  String get activityApprovedMerge;

  /// Etkinlik: kullanıcı kapsamı reddetti.
  ///
  /// In tr, this message translates to:
  /// **'Kapsamı reddettin'**
  String get activityRejectedScope;

  /// Etkinlik: kullanıcı birleştirmeyi reddetti.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirmeyi reddettin'**
  String get activityRejectedMerge;

  /// Kısaltılmış olabilecek komut metninin sonuna üç nokta.
  ///
  /// In tr, this message translates to:
  /// **'{command}…'**
  String activityTruncated(String command);

  /// Etkinlik cümlesinin önüne rolün adı.
  ///
  /// In tr, this message translates to:
  /// **'{role} {sentence}'**
  String activityWithRole(String role, String sentence);

  /// Liste etiketi: kapsam kapısı bekliyor.
  ///
  /// In tr, this message translates to:
  /// **'Kapsam kararı'**
  String get teamPhaseGateScope;

  /// Liste etiketi: birleştirme kapısı bekliyor.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirme kararı'**
  String get teamPhaseGateMerge;

  /// Aşama çubuğunun altındaki yazı.
  ///
  /// In tr, this message translates to:
  /// **'{n}/6 · {stage}'**
  String teamStageCaption(int n, String stage);

  /// Plan onayından önceki üç parçalı çubuğun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'{n}/3 · {stage}'**
  String teamStageCaptionPre(int n, String stage);

  /// Üç parçalı çubuk ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Aşama {n}/3: {stage}'**
  String teamStageSemanticsPre(int n, String stage);

  /// Yol haritası çubuğunun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'İş {n}/{total} · {title}'**
  String teamRoadmapCaption(int n, int total, String title);

  /// Yol haritası çubuğunun yazısı; işin adı bilinmiyorsa.
  ///
  /// In tr, this message translates to:
  /// **'İş {n}/{total}'**
  String teamRoadmapCaptionNoTitle(int n, int total);

  /// Bütün işler birleşince çubuğun yazısı.
  ///
  /// In tr, this message translates to:
  /// **'İş {total}/{total} · Birleşti'**
  String teamRoadmapCaptionMerged(int total);

  /// Yol haritası çubuğu ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'İş {n}/{total}: {title}, adım {step}'**
  String teamRoadmapSemantics(int n, int total, String title, String step);

  /// Yol haritası çubuğu ekran okuyucu etiketi; adım yoksa.
  ///
  /// In tr, this message translates to:
  /// **'İş {n}/{total}: {title}'**
  String teamRoadmapSemanticsNoStep(int n, int total, String title);

  /// Aşama çubuğu ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Aşama {n}/6: {stage}'**
  String teamStageSemantics(int n, String stage);

  /// D3 takım şeridi: rol sırada.
  ///
  /// In tr, this message translates to:
  /// **'Sırada'**
  String get teamMemberQueued;

  /// D3 takım şeridi: rolün işi kararını bekliyor.
  ///
  /// In tr, this message translates to:
  /// **'Seni bekliyor'**
  String get teamMemberAwaiting;

  /// D3-D6 üst çubuk başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Proje'**
  String get projectDetailTitle;

  /// D3 "Şu an" kartı başlığı.
  ///
  /// In tr, this message translates to:
  /// **'{role} çalışıyor'**
  String nowWorking(String role);

  /// İki parçayı orta noktayla birleştirir (etkinlik · süre, saat · aşama).
  ///
  /// In tr, this message translates to:
  /// **'{first} · {second}'**
  String teamDotPair(String first, String second);

  /// "Şu an" kartında işin süresi (dakika).
  ///
  /// In tr, this message translates to:
  /// **'{count} dk'**
  String teamDurationMinutes(int count);

  /// "Şu an" kartında bir dakikadan kısa süre.
  ///
  /// In tr, this message translates to:
  /// **'1 dk\'dan az'**
  String get teamDurationUnderMinute;

  /// "Şu an" kartında işin süresi (saat).
  ///
  /// In tr, this message translates to:
  /// **'{count} sa'**
  String teamDurationHours(int count);

  /// D3 akış başlığının sağında: D10'u açar.
  ///
  /// In tr, this message translates to:
  /// **'Tüm adımlar ({count})'**
  String feedAllSteps(int count);

  /// D4 karar kartı başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Kapsamı onaylıyor musun?'**
  String get scopeQuestion;

  /// D4: şef satırı.
  ///
  /// In tr, this message translates to:
  /// **'Şefin önerisi'**
  String get scopeChiefRecommendation;

  /// D4 öneri etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Go'**
  String get recommendationGo;

  /// D4 öneri etiketi.
  ///
  /// In tr, this message translates to:
  /// **'No-go'**
  String get recommendationNoGo;

  /// D4 öneri etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Belirsiz'**
  String get recommendationUnclear;

  /// D4 özet kutusu başlığı.
  ///
  /// In tr, this message translates to:
  /// **'v1 kapsamı'**
  String get scopeBoxTitle;

  /// D4 özet kutusunun alt satırı.
  ///
  /// In tr, this message translates to:
  /// **'İlk yazılacak: {feature}'**
  String scopeFirstFeature(String feature);

  /// D4: kapsam belgesini D7'de açar.
  ///
  /// In tr, this message translates to:
  /// **'Kapsam belgesinin tamamını oku'**
  String get scopeReadAll;

  /// D5 karar kartı başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Ana dala birleştirilsin mi?'**
  String get mergeQuestion;

  /// D5: inceleyici satırı.
  ///
  /// In tr, this message translates to:
  /// **'İnceleyicinin hükmü'**
  String get mergeReviewerVerdict;

  /// D5 hüküm etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirilebilir'**
  String get verdictMergeable;

  /// D5 hüküm etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme gerekli'**
  String get verdictNeedsFix;

  /// D5 doğrulama etiketi: son verify işi bitti.
  ///
  /// In tr, this message translates to:
  /// **'Geçti'**
  String get verifyPassedTag;

  /// D5 doğrulama etiketi: verify yok ya da koşulmadı.
  ///
  /// In tr, this message translates to:
  /// **'Koşulmadı'**
  String get verifyNotRunTag;

  /// D5 özet kutusu başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yazılan'**
  String get mergeBuilt;

  /// D5 bulgu satırı.
  ///
  /// In tr, this message translates to:
  /// **'Bulgu: {finding}'**
  String mergeFinding(String finding);

  /// D5 eylem çubuğu: birleştirmeyi onayla.
  ///
  /// In tr, this message translates to:
  /// **'Birleştir'**
  String get mergeApprove;

  /// Belgeler kartı satırı.
  ///
  /// In tr, this message translates to:
  /// **'Araştırma dosyası'**
  String get documentResearch;

  /// Belgeler kartı satırı.
  ///
  /// In tr, this message translates to:
  /// **'Kapsam belgesi'**
  String get documentScope;

  /// Belgeler kartı satırı.
  ///
  /// In tr, this message translates to:
  /// **'Mimari belgesi'**
  String get documentPlan;

  /// Belgeler kartı satırı.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirme özeti'**
  String get documentDevelop;

  /// Belgeler kartı satırı.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama raporu'**
  String get documentVerify;

  /// Belgeler kartı satırı.
  ///
  /// In tr, this message translates to:
  /// **'İnceleme raporu'**
  String get documentReview;

  /// D6: hata metnini D7'de açar.
  ///
  /// In tr, this message translates to:
  /// **'Hata ayrıntısını gör'**
  String get failureSeeDetails;

  /// BİTİŞ-1: birleşmiş projede sonuç kartı başlığı. Ürün hazır, yayın ya da çalışan ürün iddiası değildir.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirme tamamlandı'**
  String get resultMergedTitle;

  /// BİTİŞ-1: birleşmiş projede sonuç kartı gövdesi; yalnız proje kimliği, bilgisayar yolu yok.
  ///
  /// In tr, this message translates to:
  /// **'Son iş ana dala birleştirildi. Kod bilgisayarındaki proje kökünde, {projectId} klasöründe.'**
  String resultMergedBody(String projectId);

  /// PF-3: birleşmiş projede doğrulaması hiçbir komut koşmadan biten maddelerin sayısı; sayı 0 ise gösterilmez.
  ///
  /// In tr, this message translates to:
  /// **'Testleri koşulmadan birleşen iş: {count}.'**
  String resultMergedUntested(int count);

  /// BİTİŞ-1: birleşmiş projede sonuç kartı düğmesi; yol haritasını açar.
  ///
  /// In tr, this message translates to:
  /// **'İstek ekle'**
  String get resultAddRequest;

  /// BİTİŞ-1: durdurulmuş proje, kapsam kapısında reddedildi.
  ///
  /// In tr, this message translates to:
  /// **'Kapsam kararında reddettin.'**
  String get resultStoppedAtScope;

  /// BİTİŞ-1: durdurulmuş proje, plan kapısında reddedildi.
  ///
  /// In tr, this message translates to:
  /// **'Plan kararında reddettin.'**
  String get resultStoppedAtPlan;

  /// BİTİŞ-1: durdurulmuş proje, birleştirme kapısında reddedildi.
  ///
  /// In tr, this message translates to:
  /// **'Birleştirme kararında reddettin.'**
  String get resultStoppedAtMerge;

  /// BİTİŞ-1: durdurulmuş proje, reddedilen kapı bulunamadı.
  ///
  /// In tr, this message translates to:
  /// **'Proje durduruldu.'**
  String get resultStoppedGeneric;

  /// BİTİŞ-1: son reddedilmiş işin kurucu notu, düz metin.
  ///
  /// In tr, this message translates to:
  /// **'Notun: {note}'**
  String resultStoppedNote(String note);

  /// BİTİŞ-1: durdurulmuş projede tek yönlendirme; kendiliğinden yeniden başlatma yok.
  ///
  /// In tr, this message translates to:
  /// **'Projeyi kaldırınca aynı fikirden yeni proje açabilirsin.'**
  String get resultStoppedNext;

  /// Kapı eylem çubuğundaki ret bağlantısı (plan ve birleştirme kapısı).
  ///
  /// In tr, this message translates to:
  /// **'Projeyi durdur'**
  String get projectStop;

  /// D13 üst çubuk başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yol haritası'**
  String get roadmapTitle;

  /// D13 proje adının altındaki sayı satırı.
  ///
  /// In tr, this message translates to:
  /// **'{total} iş · {merged} birleşti, {active} sürüyor, {pending} sırada'**
  String roadmapCounts(int total, int merged, int active, int pending);

  /// D13 sayı satırı, takılan madde varken (M7: takılan "sürüyor"a sayılmaz).
  ///
  /// In tr, this message translates to:
  /// **'{total} iş · {merged} birleşti, {active} sürüyor, {pending} sırada, {stuck} takıldı'**
  String roadmapCountsStuck(
    int total,
    int merged,
    int active,
    int pending,
    int stuck,
  );

  /// D13: görünen madde yokken kartın yerindeki cümle.
  ///
  /// In tr, this message translates to:
  /// **'Yol haritası henüz yok.'**
  String get roadmapEmpty;

  /// D13 satır etiketi (go).
  ///
  /// In tr, this message translates to:
  /// **'Birleşti'**
  String get roadmapStatusMerged;

  /// D13 satır etiketi (neutral).
  ///
  /// In tr, this message translates to:
  /// **'Sırada'**
  String get roadmapStatusPending;

  /// D13 satır etiketi: süren işin kapısı açık (hold).
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekliyor'**
  String get roadmapStatusWaiting;

  /// D13 satır etiketi: süren iş düştü ya da iptal edildi (noGo).
  ///
  /// In tr, this message translates to:
  /// **'Takıldı'**
  String get roadmapStatusStuck;

  /// D13: İlyas'ın eklediği madde etiketi (pool).
  ///
  /// In tr, this message translates to:
  /// **'İstek'**
  String get roadmapKindRequest;

  /// D13: düzeltme maddesi etiketi (pool).
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme'**
  String get roadmapKindFix;

  /// D13: bekleyen maddeyi yol haritasından çıkarma eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Çıkar'**
  String get roadmapDrop;

  /// D13 "Çıkar" eyleminin ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{title} işini çıkar'**
  String roadmapDropSemantics(String title);

  /// D13 onay sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İşi çıkar'**
  String get roadmapDropTitle;

  /// D13 onay sayfası gövdesi.
  ///
  /// In tr, this message translates to:
  /// **'{title} yol haritasından çıkarılacak. Bu iş yapılmayacak.'**
  String roadmapDropBody(String title);

  /// D12 "Yol haritası" başlığının sağında: D13'ü açar; sayı görünen madde sayısı.
  ///
  /// In tr, this message translates to:
  /// **'Tümü ({count})'**
  String roadmapAll(int count);

  /// Plan kapısı karar kartı başlığı (D11 yerine ara çözüm).
  ///
  /// In tr, this message translates to:
  /// **'Planı onaylıyor musun?'**
  String get planQuestion;

  /// Plan kapısı karar kartında mimar satırı.
  ///
  /// In tr, this message translates to:
  /// **'Mimarın planı'**
  String get planArchitectLabel;

  /// Plan kapısı karar kartı: mimarın belgesini D7'de açar.
  ///
  /// In tr, this message translates to:
  /// **'Mimari belgesinin tamamını oku'**
  String get planReadAll;

  /// D7 başlığı: mimarın plan belgesi.
  ///
  /// In tr, this message translates to:
  /// **'Mimari'**
  String get documentTitlePlan;

  /// Listede (D1, D2) plan kapısındaki projenin etiketi (hold).
  ///
  /// In tr, this message translates to:
  /// **'Plan kararı'**
  String get teamPhaseGatePlan;

  /// D5 birleştirme kartı: köprünün kalite eşiği maddeleri kutusunun başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Eşiği geçemeyen'**
  String get mergeQualityIssues;

  /// Akış: mimarın plan sonucu.
  ///
  /// In tr, this message translates to:
  /// **'Planı yazdı'**
  String get activityPlanFinished;

  /// Akış: mimarın görev tanımı sonucu; maddenin adıyla.
  ///
  /// In tr, this message translates to:
  /// **'Görev tanımını yazdı: {feature}'**
  String activitySpecWritten(String feature);

  /// Akış: mimarın görev tanımı sonucu; maddenin adı bilinmiyorsa.
  ///
  /// In tr, this message translates to:
  /// **'Görev tanımını yazdı'**
  String get activitySpecWrittenBare;

  /// Akış: köprü maddeyi kendiliğinden ana dala birleştirdi.
  ///
  /// In tr, this message translates to:
  /// **'{feature} birleştirildi'**
  String activityFeatureMerged(String feature);

  /// Akış: plan kapısı açıldı.
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekliyor: plan'**
  String get activityAwaitingPlan;

  /// Akış: kullanıcı planı onayladı.
  ///
  /// In tr, this message translates to:
  /// **'Planı onayladın'**
  String get activityApprovedPlan;

  /// Akış: kullanıcı planı reddetti.
  ///
  /// In tr, this message translates to:
  /// **'Planı reddettin'**
  String get activityRejectedPlan;

  /// D10 üst çubuk başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Tüm adımlar'**
  String get allStepsTitle;

  /// D7 üst bilgi.
  ///
  /// In tr, this message translates to:
  /// **'{role} yazdı'**
  String documentWrittenBy(String role);

  /// D7 üst bilgi: bugün yazılan belgenin saati.
  ///
  /// In tr, this message translates to:
  /// **'bugün {time}'**
  String documentToday(String time);

  /// D7 öneri etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Öneri: go'**
  String get documentRecommendationGo;

  /// D7 öneri etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Öneri: no-go'**
  String get documentRecommendationNoGo;

  /// D7 öneri etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Öneri: belirsiz'**
  String get documentRecommendationUnclear;

  /// D7 hüküm etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Hüküm: birleştirilebilir'**
  String get documentVerdictMergeable;

  /// D7 hüküm etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Hüküm: düzeltme gerekli'**
  String get documentVerdictNeedsFix;

  /// D9 bağlı kartı alt yazısının ilk parçası.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayarın açık'**
  String get settingsConnectedHint;

  /// D9 bağlı kartı: bağlantının ne zaman denendiği ("az önce denendi").
  ///
  /// In tr, this message translates to:
  /// **'{ago} denendi'**
  String settingsTriedAgo(String ago);

  /// D9 ulaşılamadı kartı alt yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar açık ve Tailscale bağlı mı?'**
  String get settingsUnreachableHint;

  /// D9 eşleşmemiş kartı alt yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Köprü penceresindeki kodu gir.'**
  String get settingsNotPairedHint;

  /// D9 belirteç geçersiz kartı alt yazısı.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden eşleştir.'**
  String get settingsUnauthorizedHint;

  /// D9: eşleşmiş ama bağlantı denenmemiş kartın alt yazısı (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Bağlantı henüz denenmedi.'**
  String get settingsPairedHint;

  /// D9 köprü kartında eşleştirme satırının başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirme'**
  String get settingsPairingTitle;

  /// D9 eşleştirme satırı: eşleşmiş.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefon eşleştirildi'**
  String get settingsPairedLine;

  /// D9 eşleştirme satırı etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşti'**
  String get settingsPairedTag;

  /// D9: eşleşmişken eşleştirme düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden eşleştir'**
  String get settingsRepair;

  /// D9 köprü kartının altındaki not.
  ///
  /// In tr, this message translates to:
  /// **'Eşleştirmek için bilgisayarda köprü penceresinde yazan 6 haneli kodu girersin. Kod 10 dakika geçerlidir.'**
  String get settingsPairNote;

  /// D9 üç nokta menüsünün erişilebilirlik etiketi (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Seçenekler'**
  String get settingsMenu;

  /// D1 başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get todayTitle;

  /// D1 durum satırı: karar bekleniyor.
  ///
  /// In tr, this message translates to:
  /// **'{role} kararını bekliyor'**
  String officeAwaiting(String role);

  /// D1 durum satırı: takıldı.
  ///
  /// In tr, this message translates to:
  /// **'Ekip takıldı'**
  String get officeStuck;

  /// D1 durum satırı: odak proje yok.
  ///
  /// In tr, this message translates to:
  /// **'Ekip boşta'**
  String get officeIdle;

  /// D1 durum satırı alt yazısı: odak proje yok.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir proje ver, araştırmacı başlasın.'**
  String get officeIdleHint;

  /// D1 ofis: kapıda bekleyen karakterin balonu.
  ///
  /// In tr, this message translates to:
  /// **'Kararını bekliyorum'**
  String get officeWaitingBubble;

  /// D1 bölüm başlığı: karar bekleyen projeler.
  ///
  /// In tr, this message translates to:
  /// **'Senden beklenen'**
  String get todayPendingTitle;

  /// D1 karar kartı düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Kararı ver'**
  String get todayDecide;

  /// D1 düşen ve durdurulan kalemin düğmesi (K5, K6); proje detayını açar.
  ///
  /// In tr, this message translates to:
  /// **'Ne yapacağını seç'**
  String get todayChooseNext;

  /// D1 karar kartı: öneri okunamadığında kapsam cümlesi.
  ///
  /// In tr, this message translates to:
  /// **'Şef kapsamı yazdı.'**
  String get pendingScopeWritten;

  /// D1 karar kartı: kapsam cümlesi.
  ///
  /// In tr, this message translates to:
  /// **'Şef kapsamı yazdı ve “{recommendation}” öneriyor.'**
  String pendingScopeRecommends(String recommendation);

  /// D1 karar kartı: hüküm okunamadığında birleştirme cümlesi (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'İnceleyici incelemeyi yazdı.'**
  String get pendingReviewWritten;

  /// D1 karar kartı: birleştirme cümlesi (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'İnceleyici incelemeyi yazdı ve “{recommendation}” öneriyor.'**
  String pendingReviewRecommends(String recommendation);

  /// D1 karar kartı: kalite eşiği geçmedi, neden yok (K4).
  ///
  /// In tr, this message translates to:
  /// **'Kalite eşiği geçmedi.'**
  String get pendingQualityFailed;

  /// D1 karar kartı: kalite eşiği geçmedi ve ilk neden (K4). Neden sondaki noktası atılarak verilir.
  ///
  /// In tr, this message translates to:
  /// **'Kalite eşiği geçmedi: {reason}.'**
  String pendingQualityFailedReason(String reason);

  /// D1 düşen kalem: hata yok (K5).
  ///
  /// In tr, this message translates to:
  /// **'{role} takıldı.'**
  String pendingFailed(String role);

  /// D1 düşen kalem ve hatanın ilk satırı (K5). Hata sondaki noktası atılarak verilir.
  ///
  /// In tr, this message translates to:
  /// **'{role} takıldı: {error}.'**
  String pendingFailedReason(String role, String error);

  /// D1 durdurulan kalem (K6).
  ///
  /// In tr, this message translates to:
  /// **'İşi durdurdun. Yeniden başlatabilir ya da arşivleyebilirsin.'**
  String get pendingCancelled;

  /// D1 karar kartının ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{name}, {tag}, {sentence}, {ago}'**
  String pendingCardSemantics(
    String name,
    String tag,
    String sentence,
    String ago,
  );

  /// D1 bölüm başlığı: günlük plan (F1).
  ///
  /// In tr, this message translates to:
  /// **'Bugünün planı'**
  String get todayPlanTitle;

  /// D1 planının altındaki satır: sınıra sığmayan projeler; Projeler'i açar (F1).
  ///
  /// In tr, this message translates to:
  /// **'+{count} proje daha'**
  String todayPlanMore(int count);

  /// D1 plan kartı: koşan iş, süren madde yok (P1).
  ///
  /// In tr, this message translates to:
  /// **'{role} çalışıyor.'**
  String planRunning(String role);

  /// D1 plan kartı: koşan iş ve süren madde (P1). Başlık sondaki noktası atılarak verilir.
  ///
  /// In tr, this message translates to:
  /// **'{role} çalışıyor: {title}.'**
  String planRunningItem(String role, String title);

  /// D1 plan kartı: sıradaki iş (P2). Rol küçük harfle başlar.
  ///
  /// In tr, this message translates to:
  /// **'Önceki iş bitince {role} başlar.'**
  String planQueued(String role);

  /// D1 plan kartı: ara an ya da ayrıntısız proje (P3).
  ///
  /// In tr, this message translates to:
  /// **'{stage} sürüyor.'**
  String planIdle(String stage);

  /// D1 plan kartının ikinci satırı: bekleyen madde yok (P4).
  ///
  /// In tr, this message translates to:
  /// **'{merged}/{total} iş birleşti'**
  String planMerged(int merged, int total);

  /// D1 plan kartının ikinci satırı ve ilk bekleyen madde (P4).
  ///
  /// In tr, this message translates to:
  /// **'{merged}/{total} iş birleşti · Sırada: {title}'**
  String planMergedNext(int merged, int total, String title);

  /// D1 plan kartının ekran okuyucu etiketi: ikinci satır yok.
  ///
  /// In tr, this message translates to:
  /// **'{name}, {tag}, {sentence}'**
  String planCardSemantics(String name, String tag, String sentence);

  /// D1 plan kartının ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{name}, {tag}, {sentence}, {progress}'**
  String planCardSemanticsProgress(
    String name,
    String tag,
    String sentence,
    String progress,
  );

  /// D1 karar kartı: cümle ve göreli zaman.
  ///
  /// In tr, this message translates to:
  /// **'{sentence} {ago}'**
  String pendingWithTime(String sentence, String ago);

  /// D1 karar cümlesinde öneri: go.
  ///
  /// In tr, this message translates to:
  /// **'go'**
  String get recommendationWordGo;

  /// D1 karar cümlesinde öneri: no-go (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'no-go'**
  String get recommendationWordNoGo;

  /// D1 karar cümlesinde öneri: belirsiz (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'belirsiz'**
  String get recommendationWordUnclear;

  /// D1 karar cümlesinde hüküm: birleştirilebilir (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'birleştirme'**
  String get verdictWordMergeable;

  /// D1 karar cümlesinde hüküm: düzeltme gerekli (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'düzeltme'**
  String get verdictWordNeedsFix;

  /// D14-D15 not sayfası: karakter sayacı.
  ///
  /// In tr, this message translates to:
  /// **'{count}/{max}'**
  String noteCounter(int count, int max);

  /// Kapı eylem çubuğu: ikincil düğme (not sayfasını açar).
  ///
  /// In tr, this message translates to:
  /// **'Düzelt'**
  String get gateRevise;

  /// Kapsam kapısı: alt metin düğmesi (ret gerekçe sayfası).
  ///
  /// In tr, this message translates to:
  /// **'Reddet ve durdur'**
  String get gateRejectStop;

  /// D14 not sayfası başlığı: kapsam kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Kapsamı düzelt'**
  String get reviseTitleScope;

  /// D14 not sayfası başlığı: plan kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Planı düzelt'**
  String get reviseTitlePlan;

  /// D14 not sayfası başlığı: birleştirme kapısı (maddeli iş).
  ///
  /// In tr, this message translates to:
  /// **'İşi düzelt'**
  String get reviseTitleMerge;

  /// D14 açıklama: kapsam kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Notunu yaz, şef kapsamı bu notla yeniden yazsın. Proje durmaz; yeni kapsam yine sana gelir.'**
  String get reviseBodyScope;

  /// D14 açıklama: plan kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Notunu yaz, mimar planı bu notla yeniden yazsın. Proje durmaz; yeni plan yine sana gelir.'**
  String get reviseBodyPlan;

  /// D14 açıklama: birleştirme kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Notunu yaz, geliştirici aynı dalda bu notla yeniden çalışsın. Proje durmaz; iş yine sana gelir.'**
  String get reviseBodyMerge;

  /// D14 ipucu satırı: kapsam kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Şef kapsamı yeniden yazacak'**
  String get reviseHintScope;

  /// D14 ipucu satırı: plan kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Mimar planı yeniden yazacak'**
  String get reviseHintPlan;

  /// D14 ipucu satırı: birleştirme kapısı.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirici aynı dalda yeniden çalışacak'**
  String get reviseHintMerge;

  /// D14 not alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Not'**
  String get noteLabel;

  /// D14 gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Düzeltmeye gönder'**
  String get reviseSubmit;

  /// Akış: kullanıcı kapıda düzeltme istedi (notsuz).
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme istedin'**
  String get activityRevised;

  /// Akış: kullanıcı kapıda düzeltme istedi; notun ilk satırı.
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme istedin · {note}'**
  String activityRevisedNote(String note);

  /// D13 birleşmiş satırın eylemi (D15 sayfasını açar).
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme iste'**
  String get roadmapRequestFix;

  /// D13 "Düzeltme iste" ekran okuyucu etiketi.
  ///
  /// In tr, this message translates to:
  /// **'{title} için düzeltme iste'**
  String roadmapRequestFixSemantics(String title);

  /// D15 not sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme iste'**
  String get roadmapFixTitle;

  /// D15 açıklama.
  ///
  /// In tr, this message translates to:
  /// **'“{title}” birleşti. Notun yol haritasının başına düzeltme işi olarak girer; birleştirme geri alınmaz.'**
  String roadmapFixBody(String title);

  /// D15 not alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Ne düzeltilsin?'**
  String get roadmapFixLabel;

  /// D15 ipucu satırı.
  ///
  /// In tr, this message translates to:
  /// **'Koşan iş bitince sıra buna gelir'**
  String get roadmapFixHint;

  /// D15 gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Düzeltme işi ekle'**
  String get roadmapFixSubmit;

  /// D13 alttaki birincil düğme.
  ///
  /// In tr, this message translates to:
  /// **'İstek ekle'**
  String get roadmapAddRequest;

  /// İstek ekle not sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İstek ekle'**
  String get roadmapRequestTitle;

  /// İstek ekle not sayfası açıklaması (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Notun yol haritasına yeni iş olarak girer; sırası gelince mimar görev tanımını yazar.'**
  String get roadmapRequestBody;

  /// İstek ekle not alanının etiketi (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Ne eklensin?'**
  String get roadmapRequestLabel;

  /// İstek ekle ipucu satırı (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Sıradaki işler bitince sıra buna gelir'**
  String get roadmapRequestHint;

  /// İstek ekle gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'İsteği ekle'**
  String get roadmapRequestSubmit;

  /// Proje menüsü: D17 harcama ekranı.
  ///
  /// In tr, this message translates to:
  /// **'Harcama'**
  String get projectUsage;

  /// D17 üst çubuk başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Harcama'**
  String get usageTitle;

  /// D17 başlık altı; koşu = usage taşıyan iş sayısı.
  ///
  /// In tr, this message translates to:
  /// **'Proje başından bugüne · {runs} koşu'**
  String usageSubtitle(int runs);

  /// Kısaltılmış token sayısı: bin.
  ///
  /// In tr, this message translates to:
  /// **'{value} bin'**
  String tokensThousand(String value);

  /// Kısaltılmış token sayısı: milyon.
  ///
  /// In tr, this message translates to:
  /// **'{value} Mn'**
  String tokensMillion(String value);

  /// D17 özet kutusu: toplam token.
  ///
  /// In tr, this message translates to:
  /// **'token'**
  String get usageTokenLabel;

  /// D17 özet kutusu: ajan süresi.
  ///
  /// In tr, this message translates to:
  /// **'ajan süresi'**
  String get usageDurationLabel;

  /// D17 özet kutusu: biten iş.
  ///
  /// In tr, this message translates to:
  /// **'iş'**
  String get usageJobsLabel;

  /// D17 özet kutusu: birleşen/toplam iş.
  ///
  /// In tr, this message translates to:
  /// **'{merged}/{total}'**
  String usageJobsValue(int merged, int total);

  /// D17 özet kartı alt metni.
  ///
  /// In tr, this message translates to:
  /// **'Aboneliğinle çalışıyor, ek ücret yok.'**
  String get usageFree;

  /// D17 özet kartı: API fiyatı karşılığı.
  ///
  /// In tr, this message translates to:
  /// **'API fiyatıyla karşılığı yaklaşık {amount} \$.'**
  String usageApiCost(String amount);

  /// D17 bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Role göre'**
  String get usageByAgent;

  /// D17 bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İşe göre'**
  String get usageByFeature;

  /// D17 işe göre alt yazısında token.
  ///
  /// In tr, this message translates to:
  /// **'{tokens} token'**
  String usageTokens(String tokens);

  /// D17 işe göre: düzeltme turu sayısı.
  ///
  /// In tr, this message translates to:
  /// **'{count} düzeltme turu'**
  String usageFixRounds(int count);

  /// D17 işe göre: süren madde.
  ///
  /// In tr, this message translates to:
  /// **'sürüyor'**
  String get usageRunning;

  /// D17 işe göre: süren maddenin son işi düştü.
  ///
  /// In tr, this message translates to:
  /// **'takıldı'**
  String get usageStuck;

  /// D17 işe göre: yol haritası öncesi koşular.
  ///
  /// In tr, this message translates to:
  /// **'Kuruluş'**
  String get usageSetup;

  /// D17 Kuruluş satırının rozeti.
  ///
  /// In tr, this message translates to:
  /// **'K'**
  String get usageSetupBadge;

  /// D17 boş durum (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Bu projede henüz harcama yok.'**
  String get usageEmpty;

  /// D3 akış kartı: ilk okuma bitti, iş koşuyor, akış henüz bağlanmadı (yeni metin).
  ///
  /// In tr, this message translates to:
  /// **'Akışa bağlanılıyor…'**
  String get feedConnecting;

  /// D3 "Şu an" kartı: etkinlik ile süre arasındaki ayraç.
  ///
  /// In tr, this message translates to:
  /// **' · '**
  String get teamDotSeparator;

  /// Not sayfası: istek gönderilmedi (kapı kalktı ya da başka eylem sürüyor); not korunur (R1).
  ///
  /// In tr, this message translates to:
  /// **'Gönderilemedi. Ekran güncellendi, yeniden dene.'**
  String get actionNotSent;

  /// MA-2: doğrulaması düşen, düzeltilebilir işte takıldı ekranının ana düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Geliştiriciye geri gönder'**
  String get retryFix;

  /// MA-2 not sayfası başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Geliştiriciye geri gönder'**
  String get retryFixTitle;

  /// MA-2 not sayfası açıklaması; not isteğe bağlı.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama iki kez düştü. Geliştirici aynı dalda doğrulama raporundaki hataları düzeltecek. İstersen ne yapması gerektiğini yaz; boş bırakabilirsin.'**
  String get retryFixBody;

  /// MA-2 not sayfası ipucu satırı.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirici aynı dalda yeniden çalışacak, sonra doğrulama yeniden koşar'**
  String get retryFixHint;

  /// F1-UU2 not sayfası açıklaması: geliştirme işi düştü; not isteğe bağlı.
  ///
  /// In tr, this message translates to:
  /// **'Geliştirme tamamlanamadı. Not yazarsan geliştirici aynı dalda notuna göre sürdürür; boş bırakırsan iş olduğu gibi yeniden denenir.'**
  String get retryDevelopBody;

  /// F1-UU2 not sayfası ipucu satırı (geliştirme düşüşü).
  ///
  /// In tr, this message translates to:
  /// **'Geliştirici yeniden çalışacak, sonra doğrulama koşar'**
  String get retryDevelopHint;

  /// MA-2 not sayfası gönder düğmesi.
  ///
  /// In tr, this message translates to:
  /// **'Gönder'**
  String get retryFixSubmit;

  /// MA-2: köprü düzeltme işi açtı (dönen işin nedeni kurucu düzeltmesi).
  ///
  /// In tr, this message translates to:
  /// **'Geliştiriciye gönderildi'**
  String get retryFixSent;

  /// MA-2: köprü düzeltmeye göndermedi, işi yeniden sıraya koydu (eski köprü ya da öteki durum).
  ///
  /// In tr, this message translates to:
  /// **'Yeniden sıraya kondu'**
  String get retryQueued;

  /// MA-2: takıldı kartının altında son retry'ın köprü reddi; kalıcı.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden denenemedi: {reason}'**
  String retryRejected(String reason);

  /// D1 "Hedefler" bölümünün başlığı (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Hedefler'**
  String get goalsTitle;

  /// D1 Hedefler: etkin hedef yokken (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Henüz hedef yok'**
  String get goalsEmpty;

  /// D1 Hedefler: alt sayfayı açan düğme ve alt sayfanın başlığı (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Hedef ekle'**
  String get goalsAdd;

  /// Hedef ufku: day (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get goalHorizonDay;

  /// Hedef ufku: week (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Bu hafta'**
  String get goalHorizonWeek;

  /// Hedef ufku: month (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Bu ay'**
  String get goalHorizonMonth;

  /// Hedef ufku: quarter (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Üç ay'**
  String get goalHorizonQuarter;

  /// D1 Hedefler: hedefi arşivleyen eylem; onay sorusu yok (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Tamamlandı'**
  String get goalDone;

  /// D1 Hedefler: "Tamamlandı" eyleminin ekran okuyucu etiketi (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'{title} hedefini tamamlandı olarak işaretle'**
  String goalDoneSemantics(String title);

  /// Hedef ekle alt sayfası: başlık alanının etiketi (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Hedef'**
  String get goalAddField;

  /// Hedef ekle alt sayfası: ufuk seçiminin etiketi (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Ufuk'**
  String get goalAddHorizon;

  /// Hedef ekle alt sayfası: gönder düğmesi (F1-3).
  ///
  /// In tr, this message translates to:
  /// **'Ekle'**
  String get goalAddSubmit;

  /// D1 günlük özet kartının başlığı (F1-4).
  ///
  /// In tr, this message translates to:
  /// **'Son 24 saat'**
  String get digestTitle;

  /// D1 özet kartı: son 24 saatte biten işlerin sayısının etiketi (F1-4).
  ///
  /// In tr, this message translates to:
  /// **'Biten'**
  String get digestDone;

  /// D1 özet kartı: kapıda bekleyen işlerin sayısının etiketi (F1-4).
  ///
  /// In tr, this message translates to:
  /// **'Bekleyen'**
  String get digestWaiting;

  /// D1 özet kartı: son 24 saatte düşen işlerin sayısının etiketi (F1-4).
  ///
  /// In tr, this message translates to:
  /// **'Düşen'**
  String get digestFailed;

  /// D1 özet kartı: etkin projelerin sayısının etiketi (F1-4).
  ///
  /// In tr, this message translates to:
  /// **'Etkin proje'**
  String get digestActiveProjects;

  /// D1 özet kartı: bir sayının ekran okuyucu metni (F1-4).
  ///
  /// In tr, this message translates to:
  /// **'{label}: {count}'**
  String digestStatSemantics(String label, int count);

  /// Fikir ayrıntısı: kanıt bölümünün başlığı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kanıt'**
  String get evidenceTitle;

  /// Kanıt bölümü: özet satırı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'{supports} destekler · {contradicts} çelişir · Puan {score}'**
  String evidenceSummary(int supports, int contradicts, int score);

  /// Kanıt bölümü: boş durum (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Henüz kanıt yok. Bir gözlem ekle ya da araştırma dosyasından aktar.'**
  String get evidenceEmpty;

  /// Kanıt bölümü: elle giriş sayfasını açan düğme (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kanıt ekle'**
  String get evidenceAdd;

  /// Kanıt bölümü: kabul edilmiş araştırma dosyasından aktarma düğmesi (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Dosyadan aktar'**
  String get evidenceImport;

  /// Aktarım sonucu bildirimi. Atlanan yalnız tekrar değildir (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'{added} kanıt eklendi, {skipped} atlandı'**
  String evidenceImported(int added, int skipped);

  /// Kanıt yönü: destekler (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Destekler'**
  String get evidenceSupports;

  /// Kanıt yönü: çelişir (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Çelişir'**
  String get evidenceContradicts;

  /// Kanıt gücü (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'{strength, select, weak{Zayıf} medium{Orta} strong{Güçlü} other{}}'**
  String evidenceStrength(String strength);

  /// Elle kanıt giriş sayfasının başlığı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kanıt ekle'**
  String get evidenceSheetTitle;

  /// Elle giriş: yön seçimi başlığı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Yön'**
  String get evidencePolarityLegend;

  /// Elle giriş: güç seçimi başlığı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Güç'**
  String get evidenceStrengthLegend;

  /// Elle giriş: iddia alanı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'İddia'**
  String get evidenceClaimLabel;

  /// Elle giriş: iddia alanı ipucu (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Ne gözlemledin?'**
  String get evidenceClaimHint;

  /// Elle giriş: kaynak alanı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kaynak'**
  String get evidenceSourceLabel;

  /// Elle giriş: kaynak alanı ipucu (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Adres ya da not: \"Görüşme 3\"'**
  String get evidenceSourceHint;

  /// Elle giriş: gözlem tarihi (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Tarih'**
  String get evidenceDateLabel;

  /// Elle giriş: tarih seçiciyi açan düğme (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get evidenceDateChange;

  /// Elle giriş: kaydet düğmesi (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kanıtı kaydet'**
  String get evidenceSubmit;

  /// Elle giriş: iddia alan hatası (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'İddia 1–280 karakter olmalı; denetim karakteri içeremez.'**
  String get evidenceClaimInvalid;

  /// Elle giriş: kaynak alan hatası (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kaynak 1–500 karakter olmalı; denetim karakteri içeremez.'**
  String get evidenceSourceInvalid;

  /// Elle giriş: aynı kanıt var; var olan kaydın türü ve gücü (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Bu kanıt zaten kayıtlı ({kind, select, manual{elle} brief{dosyadan} other{}}, {strength, select, weak{zayıf} medium{orta} strong{güçlü} other{}}).'**
  String evidenceDuplicate(String kind, String strength);

  /// Havuz kartı: kanıt puanına göre ilk üç fikrin etiketi (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Kısa liste'**
  String get evidenceShortlist;

  /// Havuz kartı: kanıt puanı (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'Puan {score}'**
  String evidenceScore(int score);

  /// Kanıt satırı: güç ve gözlem tarihi (ALPHA-A3).
  ///
  /// In tr, this message translates to:
  /// **'{strength} · {date}'**
  String evidenceMeta(String strength, String date);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

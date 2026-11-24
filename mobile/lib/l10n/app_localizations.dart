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

  /// Henüz yapılmamış bölümün yer tutucusu.
  ///
  /// In tr, this message translates to:
  /// **'Bu bölüm henüz hazır değil.'**
  String get notReady;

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

  /// Geri alma eylemi.
  ///
  /// In tr, this message translates to:
  /// **'Havuza geri al'**
  String get reopen;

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

// Arayüz metinlerinin tek kaynağı (tasarım 14. bölüm). İkinci dil = yeni dosya.
import type { Verdict, Violation } from '@/domain/ideas';

export function violationText(v: Violation): string {
  switch (v.rule) {
    case 'K1':
      return 'Araştırmada zaten bir fikir var. Önce onu karara bağla.';
    case 'K2':
      return 'İki aktif proje var. Yeni proje için birini duraklat.';
    case 'K3':
      return 'Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.';
    case 'K4':
      return `Bu fikir havuzda yeni. ${v.hoursLeft} saat sonra araştırmaya alınabilir.`;
    case 'K5':
      return v.daysSinceEvidence === null
        ? 'Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.'
        : `Aktif bir projede ${v.daysSinceEvidence} gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.`;
  }
}

export const verdictLabel: Record<Verdict, string> = { go: 'Go', no_go: 'No-go', parked: 'Park' };

export const importanceLabel: Record<1 | 2 | 3, string> = { 1: 'Önem: düşük', 2: 'Önem: orta', 3: 'Önem: yüksek' };

export function ageText(hours: number): string {
  if (hours < 1) return 'az önce';
  if (hours < 24) return `${Math.floor(hours)} saat`;
  return `${Math.floor(hours / 24)} gün`;
}

export const cooldownText = (hoursLeft: number) => `bekleme: ${hoursLeft} sa kaldı`;

export const revisitText = (date: string) => `${date} tarihinde yeniden bak`;

export const t = {
  appName: 'Founder OS',
  navIdeas: 'Fikirler',
  pageTitle: 'Fikirler',

  captureTitlePlaceholder: 'Yeni fikir: tek satırda yaz, Enter ile ekle…',
  captureTitleLabel: 'Fikir başlığı',
  capturePitchLabel: 'Tek cümlelik açıklama',
  capturePitchPlaceholder: 'Örn. serbest çalışanların geciken faturalarını hatırlatır…',
  captureAddPitch: 'Açıklama ekle',
  captureSubmit: 'Ekle',
  importanceLegend: 'Önem',

  sectionResearching: 'Araştırmada',
  sectionPool: 'Havuz',
  sectionDecided: 'Karara bağlanan',
  emptyResearching: 'Araştırmada fikir yok. Havuzdan birini araştırmaya al.',
  emptyPool: 'Havuz boş. Aklındaki fikri yukarıya yaz.',
  emptyDecided: 'Henüz karara bağlanan fikir yok.',

  startResearch: 'Araştırmaya al',
  decide: 'Karar ver',
  reopen: 'Havuza geri al',
  reopenReasonLabel: 'Neden geri alıyorsun?',
  reopenSubmit: 'Geri al',
  cancel: 'Vazgeç',

  blockedTitle: 'Kural engeli',
  overrideLabel: 'Gerekçeyle aş',
  overrideReasonLabel: 'İstisna gerekçesi',
  overrideReasonPlaceholder: 'Örn. rakip dün çıktı, beklemek pahalı…',
  overrideHint: 'İstisna olay kaydına yazılır.',

  decisionTitle: 'Bu fikir yapılmalı mı?',
  decisionVerdictLegend: 'Karar',
  decisionRationaleLabel: 'Gerekçe',
  decisionRationalePlaceholder: 'Örn. üç rakibin hiçbiri mobilde değil…',
  decisionRejectedLabel: 'Reddedilen alternatif',
  decisionRejectedPlaceholder: 'Örn. önce yalnızca web sürümü…',
  decisionRevisitLabel: 'Yeniden bakma tarihi',
  decisionSubmit: 'Kararı kaydet',
  decisionGoOnlyFromResearch: 'Go kararı yalnızca araştırmadaki fikre verilir.',

  fieldError: {
    title: 'Başlık 1-120 karakter olmalı.',
    rationale: 'Gerekçe boş olamaz.',
    rejectedAlternative: 'Go kararında reddedilen alternatifi yaz.',
    reason: 'Gerekçe boş olamaz.',
  },
  skipToContent: 'İçeriğe geç',
  staleIdea: 'Bu fikir başka yerde değişti. Sayfayı yenile.',
  queued: 'sırada',
  loading: 'Fikirler yükleniyor…',

  briefWaiting: 'Dosya bekleniyor',
  briefArrived: 'Dosya geldi, karar bekliyor',
  briefRejected: 'Dosya reddedildi, yenisi bekleniyor',
  briefAccepted: 'Dosya kabul edildi, karar bekliyor',
  handToAgent: 'Ajana ver',
  copied: 'Kopyalandı',
  copyFailed: 'Kopyalanamadı. Metni elle seç:',
  review: 'İncele',
  aiSuggestion: 'AI önerisi',
  weakSignal: 'zayıf sinyal',
  acceptBrief: 'Dosyayı kabul et',
  rejectBrief: 'Reddet',
  rejectReasonLabel: 'Neden reddediyorsun?',
  rejectReasonPlaceholder: 'Örn. rakip listesi eksik, şikâyet kaynağı yok…',
  rejectSubmit: 'Dosyayı reddet',
  backToIdeas: 'Fikirlere dön',
  briefTitle: 'Araştırma dosyası',
  briefSource: (source: string, date: string) => `Gönderen: ${source}, ${date}`,
  briefStatus: { pending: 'İnceleme bekliyor', accepted: 'Kabul edildi', rejected: 'Reddedildi', expired: 'Süresi doldu' },
  briefNone: 'Bu fikir için henüz araştırma dosyası yok.',
  briefNoneHint: 'Araştırmayı ajana vermek için aşağıdaki istemi kopyala.',
  briefSummary: 'Özet',
  briefProblem: 'Problem',
  briefWho: 'Kim',
  briefPain: 'Dert',
  briefAlternatives: 'Bugün ne kullanıyor',
  briefDemand: 'Talep işaretleri',
  briefCompetitors: 'Rakipler',
  briefComplaints: 'Şikâyetler',
  briefRegulatory: 'Regülasyon ve KVKK',
  briefRegulatoryNote: 'Hukuki görüş değildir.',
  briefTrends: 'Trendler',
  briefPlatforms: 'Platform seçenekleri',
  briefRisks: 'Riskler',
  briefOpenQuestions: 'Açık sorular',
  briefSearchLog: (n: number) => `Yapılan aramalar (${n})`,
  briefEmptyList: 'Kayıt yok.',
  briefSourceLink: 'kaynak',
  briefAccessed: (d: string) => `erişim ${d}`,
  colClaim: 'İddia',
  colStrength: 'Güç',
  colName: 'Ad',
  colPricing: 'Fiyat',
  colGaps: 'Boşluklar',
  colTheme: 'Tema',
  colParaphrase: 'Özet',
  colTopic: 'Konu',
  colRisk: 'Risk',
  colMitigation: 'Önlem',
  colTerm: 'Terim',
  colDirection: 'Yön',
  colPlatform: 'Platform',
  colWhy: 'Neden',
  colTradeoff: 'Bedel',
  colSource: 'Kaynak',
  strength: { weak: 'zayıf', medium: 'orta', strong: 'güçlü' },
  direction: { up: 'yükseliyor', flat: 'yatay', down: 'düşüyor', unknown: 'bilinmiyor' },
  confidence: { low: 'düşük güven', medium: 'orta güven', high: 'yüksek güven' },
  recommendationVerdict: { go: 'Go', no_go: 'No-go', park: 'Park' },
  briefStale: 'Bu dosya başka yerde değişti. Sayfayı yenile.',
  decideAfterAccept: 'Kararını kendi gerekçenle yaz. Öneriden kopyalanmaz.',
} as const;

/** Kaynak linkinin görünen metni: alan adı (baştaki "www." atılır); ayrıştırılamazsa "kaynak". */
export function sourceLabel(url: string): string {
  try {
    const host = new URL(url).hostname.replace(/^www\./i, '');
    return host || t.briefSourceLink;
  } catch {
    return t.briefSourceLink;
  }
}

export const researchHandoffPrompt = (ideaId: string) =>
  `idea-research skill'ini kullanarak ${ideaId} kimlikli fikri araştır ve dosyayı gönder.`;

/** Komut satırı aracının (fos) metinleri. */
export const cli = {
  unknownCommand: 'Bilinmeyen komut',
  usage: [
    'Kullanım:',
    '  npm run fos -- idea list',
    '  npm run fos -- idea show <id> --md',
    '  npm run fos -- research submit <dosya.json> [--source agent:<ad>]',
  ],
  ideaNotFound: 'Fikir bulunamadı',
  rootPath: '(kök)',
  fileUnreadable: (path: string) => `Dosya okunamadı: ${path}`,
  fileTooLarge: 'Dosya çok büyük (en fazla 1 MB)',
  invalidJson: 'Geçersiz JSON',
  submitted: (id: string) => `Kaydedildi: ${id}. İlyas'ın onayını bekliyor.`,
  status: (s: string) => `Durum: ${s}`,
  importance: (n: number) => `Önem: ${n}`,
  latestBrief: (s: string) => `Son araştırma dosyası: ${s}`,
  rejectReason: (r: string) => `Ret gerekçesi: ${r}`,
};

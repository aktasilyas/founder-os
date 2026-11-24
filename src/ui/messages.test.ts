import { expect, test } from 'vitest';
import { researchHandoffPrompt, violationText } from './messages.tr';

test('kural metinleri', () => {
  expect(violationText({ rule: 'K1', researchingIdeaId: 'x' })).toBe('Araştırmada zaten bir fikir var. Önce onu karara bağla.');
  expect(violationText({ rule: 'K2', activeCount: 2 })).toBe('İki aktif proje var. Yeni proje için birini duraklat.');
  expect(violationText({ rule: 'K3' })).toBe('Kabul edilmiş araştırma dosyası yok. Go kararı araştırmaya dayanmalı.');
  expect(violationText({ rule: 'K4', hoursLeft: 21 })).toBe('Bu fikir havuzda yeni. 21 saat sonra araştırmaya alınabilir.');
  expect(violationText({ rule: 'K5', projectId: 'p', daysSinceEvidence: 8 })).toBe('Aktif bir projede 8 gündür kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.');
  expect(violationText({ rule: 'K5', projectId: 'p', daysSinceEvidence: null })).toBe('Aktif bir projede hiç kanıtla kapanan adım yok. Önce onu ilerlet ya da duraklat.');
});

test('ajana verilecek istem', () => {
  expect(researchHandoffPrompt('abc-123')).toBe('idea-research skill\'ini kullanarak abc-123 kimlikli fikri araştır ve dosyayı gönder.');
});

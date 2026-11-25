BEGIN;
INSERT INTO projects VALUES ('eski-proje', 'Eski proje', 'Esnaf için veresiye defteri: ğüşıöç', 1796000000000);
INSERT INTO jobs VALUES ('33333333-3333-4333-8333-333333333333', 'eski-proje', 'research', 'Esnaf için veresiye defteri: ğüşıöç', 'done', 'oturum-3', 'Araştırma sonucu.', NULL, NULL, 1796000000000, 1796000060000);
INSERT INTO events VALUES ('33333333-3333-4333-8333-333333333333', 1, 1796000000000, 'kopru', 'status', 'Sıraya alındı');
INSERT INTO events VALUES ('33333333-3333-4333-8333-333333333333', 2, 1796000060000, 'kopru', 'status', 'Araştırma tamamlandı.');
INSERT INTO jobs VALUES ('44444444-4444-4444-8444-444444444444', 'eski-proje', 'develop', 'Esnaf için veresiye defteri: ğüşıöç', 'failed', NULL, NULL, 'Koşu sonuç vermeden bitti (çıkış kodu 1).', NULL, 1796000100000, 1796000200000);
INSERT INTO events VALUES ('44444444-4444-4444-8444-444444444444', 1, 1796000100000, 'kopru', 'status', 'Sıraya alındı');
INSERT INTO events VALUES ('44444444-4444-4444-8444-444444444444', 2, 1796000200000, 'kopru', 'error', 'Koşu sonuç vermeden bitti (çıkış kodu 1).');
COMMIT;

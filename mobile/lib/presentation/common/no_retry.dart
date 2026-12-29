/// Okuma kendiliğinden yeniden denenmez: Riverpod 3 hata veren sağlayıcıyı
/// varsayılan olarak artan aralıkla yeniden dener ve bu sürede hata yerine
/// yükleniyor gösterir. Hata hemen görünür; yeniden okuma kullanıcının
/// eylemiyle (`ref.invalidate`) olur. Sağlayıcının `retry` ayarına verilir.
Duration? noRetry(int retryCount, Object error) => null;

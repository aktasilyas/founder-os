using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Infrastructure;

internal static class BackupCommand
{
    private const string BackupName = "yedek";
    private const string RestoreName = "geri-yukle";

    internal const string ConfigurationFailed = "Köprü yedek ayarları okunamadı.";

    public static bool Handles(string[] args) => args.Length > 0 && args[0] is BackupName or RestoreName;

    public static bool TryRun(string[] args, BridgeOptions options, TextWriter output, out int exitCode)
    {
        exitCode = 0;
        if (!Handles(args))
        {
            return false;
        }

        var isBackup = args[0] == BackupName;
        if (args.Length != (isBackup ? 2 : 3))
        {
            exitCode = 1;
            output.WriteLine(isBackup ? "Kullanım: yedek <hedef>" : "Kullanım: geri-yukle <yedek> <hedef>");
            return true;
        }

        var copier = new SqliteBackup();
        BackupStatus status;
        int? version;
        if (isBackup)
        {
            (status, version, _) = copier.Backup(options.DbPath, args[1]);
        }
        else
        {
            (status, version, _) = copier.Restore(args[1], args[2]);
        }
        exitCode = status == BackupStatus.Success ? 0 : 1;
        output.WriteLine(Message(status, version, isBackup));
        return true;
    }

    private static string Message(BackupStatus status, int? version, bool isBackup) => status switch
    {
        BackupStatus.Success => isBackup
            ? $"Yedek alındı (şema v{version})."
            : $"Geri yükleme tamamlandı (şema v{version}).",
        BackupStatus.SourceMissing => isBackup ? "Kaynak veritabanı bulunamadı." : "Yedek dosyası bulunamadı.",
        BackupStatus.SameFile => "Kaynak ve hedef aynı dosya.",
        BackupStatus.UnsafePath => "Dosya yolu veya çıktı sahipliği güvenli biçimde doğrulanamadı.",
        BackupStatus.DestinationExists => "Hedef veya hedefin WAL, SHM ya da günlük (-journal) dosyası zaten var.",
        BackupStatus.UnsupportedSchema => "Bu eski şema desteklenmiyor. Yalnız v5 ve v6 kabul edilir.",
        BackupStatus.NewerSchema => "Veritabanı bu köprüden daha yeni bir şemaya sahip.",
        BackupStatus.NotBridgeDatabase => "Dosya geçerli bir köprü veritabanı değil.",
        BackupStatus.IntegrityFailed => "Veritabanı bütünlük denetiminden geçmedi.",
        BackupStatus.CheckpointFailed => "WAL içeriği ana dosyaya bütünüyle alınamadı.",
        _ => "Veritabanı dosyası işlemi tamamlanamadı.",
    };
}

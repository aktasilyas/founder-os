// F0-2 Görev 3: erişim denemesi, başka hesapla süreç başlatma ve yerel bağlantının hesabı (atılabilir; ürün koduna girmez).
//
// access <hedefler dosyası> <sonuç dosyası>
//   Hedef satırı: etiket|tür|yol. Tür: klasor (liste açma + benzersiz boş dosya oluşturup silme), klasor-oku (yalnız liste),
//   kanarya (dosyayı okuma kipinde açıp kapatma; okuma-yazma kipinde açıp yazmadan kapatma), kayit (HKU\<SID>\<alt anahtar>:
//   RegOpenKeyEx KEY_QUERY_VALUE, sonra KEY_SET_VALUE; değer yazılmaz). Dosya içeriği okunmaz. Sonuç: izin ya da ret, Win32 kodu.
//   Sonuç dosyasına yol yazılmaz; yalnız etiket.
// logon <hesap>
//   Kendini KILL_ON_JOB_CLOSE job'ına alır; parolayı yankısız istemden SecureString olarak okur; hesapla `cmd /c ping -n 60
//   127.0.0.1` başlatır; çocuğun sahibi, önceden bir job'da olup olmadığı ve kendi job'ına atanıp atanamadığını yazar; bekler.
// Sahip sınıfı (addr kipi): yerel bir bağlantının istemci ucunu GetExtendedTcpTable ile bulur, sürecin belirtecinden hesabı
//   alır ve yalnız sınıfı döner: kurucu, fos-ajan, SYSTEM ya da bilinmiyor (fail-closed).
using System.ComponentModel;
using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Security;
using System.Security.Principal;
using System.Text;

// Deneme konsolu yalnız Windows'ta çalışır (job, belirteç, kayıt defteri).
[assembly: System.Runtime.Versioning.SupportedOSPlatform("windows")]

static class Hesap
{
    private const string AjanAdi = "fos-ajan";

    public static int Access(string targetsFile, string resultFile)
    {
        var sb = new StringBuilder();
        var me = WindowsIdentity.GetCurrent();
        sb.AppendLine($"hesap: {(me.Name.EndsWith("\\" + AjanAdi, StringComparison.OrdinalIgnoreCase) ? AjanAdi : "BAŞKA")}");
        sb.AppendLine($"zaman: {DateTime.Now:yyyy-MM-dd HH:mm:ss}");
        foreach (var raw in File.ReadAllLines(targetsFile))
        {
            var line = raw.Trim();
            if (line.Length == 0 || line.StartsWith('#'))
            {
                continue;
            }
            var parts = line.Split('|', 3);
            if (parts.Length != 3)
            {
                sb.AppendLine($"? | biçim hatası");
                continue;
            }
            var (label, kind, path) = (parts[0], parts[1], parts[2]);
            var (read, write) = kind switch
            {
                "klasor" => (TryListDir(path), TryCreateAndDelete(path)),
                "klasor-oku" => (TryListDir(path), "denenmedi"),
                "kanarya" => (TryOpen(path, FileAccess.Read), TryOpen(path, FileAccess.ReadWrite)),
                "kayit" => (TryReg(path, KeyQueryValue), TryReg(path, KeySetValue)),
                _ => ("bilinmeyen tür", "bilinmeyen tür"),
            };
            sb.AppendLine($"{label} | {kind} | okuma {read} | yazma {write}");
        }
        var env = Environment.GetEnvironmentVariables().Keys.Cast<string>()
            .Where(n => n.StartsWith("Bridge__", StringComparison.OrdinalIgnoreCase)
                || n.StartsWith("ANTHROPIC", StringComparison.OrdinalIgnoreCase)
                || n.StartsWith("CLAUDE_CODE", StringComparison.OrdinalIgnoreCase))
            .Order().ToList();
        sb.AppendLine($"ortam: Bridge__/ANTHROPIC/CLAUDE_CODE önekli ad sayısı {env.Count}{(env.Count > 0 ? " (" + string.Join(",", env) + ")" : "")}");
        File.WriteAllText(resultFile, sb.ToString(), new UTF8Encoding(false));
        Console.Write(sb.ToString());
        return 0;
    }

    private static string Code(Exception ex) => $"(kod {ex.HResult & 0xFFFF})";

    private static string TryListDir(string path)
    {
        try
        {
            using var e = Directory.EnumerateFileSystemEntries(path).GetEnumerator();
            _ = e.MoveNext();
            return "izin";
        }
        catch (DirectoryNotFoundException)
        {
            return "yok";
        }
        catch (Exception ex) when (ex is UnauthorizedAccessException or IOException or SecurityException)
        {
            return "ret " + Code(ex);
        }
    }

    private static string TryCreateAndDelete(string dir)
    {
        var file = Path.Combine(dir, $"F02-YAZ-{Guid.NewGuid():N}.tmp");
        try
        {
            using (new FileStream(file, FileMode.CreateNew, FileAccess.Write))
            {
            }
        }
        catch (DirectoryNotFoundException)
        {
            return "yok";
        }
        catch (Exception ex) when (ex is UnauthorizedAccessException or IOException or SecurityException)
        {
            return "ret " + Code(ex);
        }
        try
        {
            File.Delete(file);
            return "izin (oluşturuldu, silindi)";
        }
        catch (Exception ex) when (ex is UnauthorizedAccessException or IOException)
        {
            return "izin (oluşturuldu, SİLİNEMEDİ " + Code(ex) + ")";
        }
    }

    private static string TryOpen(string path, FileAccess access)
    {
        try
        {
            // FileMode.Open kesmez; hiçbir bayt okunmaz ya da yazılmaz.
            using (new FileStream(path, FileMode.Open, access, FileShare.ReadWrite | FileShare.Delete))
            {
            }
            return "izin";
        }
        catch (FileNotFoundException)
        {
            return "yok";
        }
        catch (DirectoryNotFoundException)
        {
            return "yok";
        }
        catch (Exception ex) when (ex is UnauthorizedAccessException or IOException or SecurityException)
        {
            return "ret " + Code(ex);
        }
    }

    private const uint KeyQueryValue = 0x0001;
    private const uint KeySetValue = 0x0002;
    private static readonly IntPtr HkeyUsers = new(unchecked((int)0x80000003));

    private static string TryReg(string path, uint access)
    {
        // Yol: HKU\<SID>\<alt anahtar>
        const string prefix = "HKU\\";
        if (!path.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
        {
            return "biçim hatası";
        }
        var rc = RegOpenKeyEx(HkeyUsers, path[prefix.Length..], 0, access, out var key);
        if (rc == 0)
        {
            RegCloseKey(key);
            return "izin";
        }
        return rc == 2 ? "yok" : $"ret (kod {rc})";
    }

    public static int Logon(string account)
    {
        var job = Native.CreateKillOnCloseJob();
        if (!Native.AssignProcessToJobObject(job, Process.GetCurrentProcess().Handle))
        {
            Console.WriteLine($"kendini job'a alma BAŞARISIZ: {new Win32Exception(Marshal.GetLastWin32Error()).Message}");
            return 1;
        }
        Console.WriteLine("kendini job'a alma: tamam");
        Console.Write($"{account} parolası (yankısız): ");
        using var password = new SecureString();
        while (true)
        {
            var k = Console.ReadKey(intercept: true);
            if (k.Key == ConsoleKey.Enter)
            {
                break;
            }
            if (k.Key == ConsoleKey.Backspace)
            {
                if (password.Length > 0)
                {
                    password.RemoveAt(password.Length - 1);
                }
                continue;
            }
            password.AppendChar(k.KeyChar);
        }
        password.MakeReadOnly();
        Console.WriteLine();

        var psi = new ProcessStartInfo("cmd.exe")
        {
            UserName = account,
            Domain = ".",
            Password = password,
            LoadUserProfile = true,
            UseShellExecute = false,
            CreateNoWindow = true,
            WorkingDirectory = Environment.GetEnvironmentVariable("SystemRoot") ?? "C:\\Windows",
        };
        foreach (var a in new[] { "/c", "ping", "-n", "60", "127.0.0.1" })
        {
            psi.ArgumentList.Add(a);
        }
        Process child;
        try
        {
            child = Process.Start(psi)!;
        }
        catch (Win32Exception ex)
        {
            Console.WriteLine($"başlatma BAŞARISIZ: Win32 {ex.NativeErrorCode}");
            return 1;
        }
        var ajanSid = TryTranslate(account);
        var owner = ProcessSid(child.Id);
        Console.WriteLine($"cmd pid {child.Id}; sahibi: {(owner is null ? "bilinmiyor" : owner == ajanSid ? account : "BAŞKA")}");
        Console.WriteLine($"önceden bir job'da mı (IsProcessInJob): {(IsProcessInJob(child.Handle, IntPtr.Zero, out var inJob) ? (inJob ? "evet" : "hayır") : "sorgulanamadı")}");
        var assigned = Native.AssignProcessToJobObject(job, child.Handle);
        Console.WriteLine($"kendi job'ına atama: {(assigned ? "tamam" : "RED Win32 " + Marshal.GetLastWin32Error())}");
        Console.WriteLine("bekliyorum (dışarıdan öldürülmek için)");
        Thread.Sleep(Timeout.Infinite);
        GC.KeepAlive(job);
        return 0;
    }

    private static string? TryTranslate(string account)
    {
        try
        {
            return ((SecurityIdentifier)new NTAccount(account).Translate(typeof(SecurityIdentifier))).Value;
        }
        catch (IdentityNotMappedException)
        {
            return null;
        }
    }

    /// <summary>Yerel bir TCP bağlantısının istemci ucundaki sürecin hesap sınıfı.</summary>
    public static string OwnerClass(IPEndPoint client, int serverPort)
    {
        var pid = FindPid(client, serverPort);
        if (pid is null or 0)
        {
            return "bilinmiyor";
        }
        var sid = ProcessSid(pid.Value);
        if (sid is null)
        {
            return "bilinmiyor";
        }
        if (sid == WindowsIdentity.GetCurrent().User!.Value)
        {
            return "kurucu";
        }
        if (sid == TryTranslate(AjanAdi))
        {
            return AjanAdi;
        }
        return sid == "S-1-5-18" ? "SYSTEM" : "bilinmiyor";
    }

    private static int? FindPid(IPEndPoint client, int serverPort)
    {
        var addr = client.Address.IsIPv4MappedToIPv6 ? client.Address.MapToIPv4() : client.Address;
        var v6 = addr.AddressFamily == AddressFamily.InterNetworkV6;
        var size = 0;
        var af = v6 ? 23 : 2;
        _ = GetExtendedTcpTable(IntPtr.Zero, ref size, false, af, 5, 0); // TCP_TABLE_OWNER_PID_ALL
        var buf = Marshal.AllocHGlobal(size);
        try
        {
            if (GetExtendedTcpTable(buf, ref size, false, af, 5, 0) != 0)
            {
                return null;
            }
            var n = Marshal.ReadInt32(buf);
            var rowSize = v6 ? 56 : 24;
            var want = addr.GetAddressBytes();
            for (var i = 0; i < n; i++)
            {
                var row = buf + 4 + (i * rowSize);
                byte[] local;
                int localPort, remotePort, pid;
                if (v6)
                {
                    local = new byte[16];
                    Marshal.Copy(row, local, 0, 16);
                    localPort = Port(Marshal.ReadInt32(row + 20));
                    remotePort = Port(Marshal.ReadInt32(row + 44));
                    pid = Marshal.ReadInt32(row + 52);
                }
                else
                {
                    local = BitConverter.GetBytes(Marshal.ReadInt32(row + 4));
                    localPort = Port(Marshal.ReadInt32(row + 8));
                    remotePort = Port(Marshal.ReadInt32(row + 16));
                    pid = Marshal.ReadInt32(row + 20);
                }
                if (localPort == client.Port && remotePort == serverPort && local.AsSpan().SequenceEqual(want))
                {
                    return pid;
                }
            }
            return null;
        }
        finally
        {
            Marshal.FreeHGlobal(buf);
        }
    }

    private static int Port(int raw) => ((raw & 0xFF) << 8) | ((raw >> 8) & 0xFF);

    private static string? ProcessSid(int pid)
    {
        var h = OpenProcess(0x1000, false, pid); // PROCESS_QUERY_LIMITED_INFORMATION
        if (h == IntPtr.Zero)
        {
            return null;
        }
        try
        {
            if (!OpenProcessToken(h, 0x0008, out var token)) // TOKEN_QUERY
            {
                return null;
            }
            try
            {
                _ = GetTokenInformation(token, 1, IntPtr.Zero, 0, out var len); // TokenUser
                var buf = Marshal.AllocHGlobal(len);
                try
                {
                    if (!GetTokenInformation(token, 1, buf, len, out _))
                    {
                        return null;
                    }
                    return new SecurityIdentifier(Marshal.ReadIntPtr(buf)).Value;
                }
                finally
                {
                    Marshal.FreeHGlobal(buf);
                }
            }
            finally
            {
                CloseHandle(token);
            }
        }
        finally
        {
            CloseHandle(h);
        }
    }

    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)]
    private static extern int RegOpenKeyEx(IntPtr hKey, string subKey, uint options, uint samDesired, out IntPtr result);

    [DllImport("advapi32.dll")]
    private static extern int RegCloseKey(IntPtr hKey);

    [DllImport("advapi32.dll", SetLastError = true)]
    private static extern bool OpenProcessToken(IntPtr process, uint access, out IntPtr token);

    [DllImport("advapi32.dll", SetLastError = true)]
    private static extern bool GetTokenInformation(IntPtr token, int cls, IntPtr info, int len, out int returned);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr OpenProcess(uint access, bool inherit, int pid);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr h);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool IsProcessInJob(IntPtr process, IntPtr job, out bool result);

    [DllImport("iphlpapi.dll")]
    private static extern uint GetExtendedTcpTable(IntPtr table, ref int size, bool order, int af, int cls, uint reserved);
}

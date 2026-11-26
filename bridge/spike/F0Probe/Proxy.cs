// F0-2 Görev 1 Step 4: bağlantı tüneli (atılabilir; ürün koduna girmez).
//
// proxy <port> <günlük dosyası> [--izin <dosya>] [--sure <dk>]
//   - Yalnız 127.0.0.1:<port> üzerinde dinler. Yalnız `CONNECT ana-makine:port` kabul edilir; başka her istek 403.
//   - Hedef bir IP sabitiyse 403. Ad çözülür; A ve AAAA kayıtlarının hepsi denetlenir. Biri bile genel unicast değilse
//     (loopback, özel ağ, bağlantı-yerel, 100.64.0.0/10, çok noktaya yayın, ayrılmış, IPv4 gömen IPv6 önekleri) ya da
//     makinenin kendi adreslerinden biriyse 403. Çözülen adres yoksa 403 (fail-closed).
//   - Bağlantı denetlenen adreslerden birine kurulur; yeniden çözümleme yapılmaz.
//   - --izin verilmişse listede (satır başına bir ana makine, büyük-küçük harf duyarsız, tam eşleşme) olmayan ad 403.
//   - Günlük: "zaman<TAB>ana-makine:port<TAB>karar[<TAB>neden]". TLS çözülmez, içerik yazılmaz.
//   - --sure <dk> (varsayılan 30) dolunca dinleyici kapanır ve süreç çıkar.
using System.Net;
using System.Net.NetworkInformation;
using System.Net.Sockets;
using System.Text;

static class Proxy
{
    private const int MaxHeadBytes = 8192;
    private static readonly TimeSpan HeadTimeout = TimeSpan.FromSeconds(10);
    private static readonly TimeSpan ConnectTimeout = TimeSpan.FromSeconds(15);
    private static readonly object LogLock = new();

    public static async Task<int> RunAsync(string[] args)
    {
        if (args.Length < 2 || !int.TryParse(args[0], out var port) || port is < 1 or > 65535)
        {
            Console.Error.WriteLine("kullanım: proxy <port> <günlük> [--izin <dosya>] [--sure <dk>]");
            return 2;
        }
        var logFile = args[1];
        HashSet<string>? allow = null;
        var minutes = 30;
        for (var i = 2; i < args.Length; i++)
        {
            switch (args[i])
            {
                case "--izin":
                    allow = File.ReadAllLines(args[++i])
                        .Select(l => l.Trim())
                        .Where(l => l.Length > 0 && !l.StartsWith('#'))
                        .ToHashSet(StringComparer.OrdinalIgnoreCase);
                    break;
                case "--sure":
                    minutes = int.Parse(args[++i]);
                    break;
                default:
                    Console.Error.WriteLine($"bilinmeyen seçenek: {args[i]}");
                    return 2;
            }
        }
        if (minutes is < 1 or > 240)
        {
            Console.Error.WriteLine("--sure 1..240 dakika olmalı");
            return 2;
        }

        using var stop = new CancellationTokenSource(TimeSpan.FromMinutes(minutes));
        var listener = new TcpListener(IPAddress.Loopback, port);
        listener.Start();
        Console.WriteLine($"tünel: 127.0.0.1:{port}; izin listesi: {(allow is null ? "yok" : allow.Count + " ad")}; süre {minutes} dk");
        Log(logFile, "-", "başladı", $"süre {minutes} dk");
        try
        {
            while (!stop.IsCancellationRequested)
            {
                var client = await listener.AcceptTcpClientAsync(stop.Token);
                _ = Task.Run(() => HandleAsync(client, logFile, allow, stop.Token));
            }
        }
        catch (OperationCanceledException)
        {
        }
        finally
        {
            listener.Stop();
            Log(logFile, "-", "kapandı", "süre doldu");
            Console.WriteLine("süre doldu; kapandı");
        }
        return 0;
    }

    private static async Task HandleAsync(TcpClient client, string logFile, HashSet<string>? allow, CancellationToken stop)
    {
        using (client)
        {
            var stream = client.GetStream();
            string? target = null;
            try
            {
                var head = await ReadHeadAsync(stream, stop);
                if (head is null)
                {
                    Log(logFile, "?", "403", "başlık okunamadı");
                    await RespondAsync(stream, 403);
                    return;
                }
                var first = head.Split("\r\n", 2)[0].Split(' ');
                if (first.Length != 3 || first[0] != "CONNECT")
                {
                    Log(logFile, "?", "403", "CONNECT değil");
                    await RespondAsync(stream, 403);
                    return;
                }
                target = first[1];
                if (!TrySplitHostPort(target, out var host, out var port))
                {
                    Log(logFile, Safe(target), "403", "hedef biçimi");
                    await RespondAsync(stream, 403);
                    return;
                }
                target = $"{host}:{port}";
                if (IPAddress.TryParse(host.Trim('[', ']'), out _))
                {
                    Log(logFile, target, "403", "IP sabiti");
                    await RespondAsync(stream, 403);
                    return;
                }
                if (allow is not null && !allow.Contains(host))
                {
                    Log(logFile, target, "403", "izin listesinde yok");
                    await RespondAsync(stream, 403);
                    return;
                }
                IPAddress[] addresses;
                try
                {
                    addresses = await Dns.GetHostAddressesAsync(host, stop);
                }
                catch (SocketException)
                {
                    addresses = [];
                }
                var own = OwnAddresses();
                var normalized = addresses.Select(Normalize)
                    .Select(a => a.AddressFamily == AddressFamily.InterNetworkV6 ? new IPAddress(a.GetAddressBytes()) : a)
                    .ToArray();
                if (normalized.Length == 0)
                {
                    Log(logFile, target, "403", "çözülemedi");
                    await RespondAsync(stream, 403);
                    return;
                }
                var bad = normalized.FirstOrDefault(a => !IsGlobalUnicast(a) || own.Contains(a));
                if (bad is not null)
                {
                    Log(logFile, target, "403", own.Contains(bad) ? "makinenin kendi adresine çözüldü" : "yasak aralığa çözüldü");
                    await RespondAsync(stream, 403);
                    return;
                }

                TcpClient? upstreamClient = null;
                foreach (var address in normalized.OrderBy(a => a.AddressFamily == AddressFamily.InterNetwork ? 0 : 1))
                {
                    var attempt = new TcpClient(address.AddressFamily);
                    using var cts = CancellationTokenSource.CreateLinkedTokenSource(stop);
                    cts.CancelAfter(ConnectTimeout);
                    try
                    {
                        // Denetlenen adrese bağlanılır; ad yeniden çözülmez.
                        await attempt.ConnectAsync(new IPEndPoint(address, port), cts.Token);
                        upstreamClient = attempt;
                        break;
                    }
                    catch (Exception ex) when (ex is SocketException or OperationCanceledException)
                    {
                        attempt.Dispose();
                    }
                }
                if (upstreamClient is null)
                {
                    Log(logFile, target, "502", "bağlanılamadı");
                    await RespondAsync(stream, 502);
                    return;
                }
                using var upstream = upstreamClient;
                Log(logFile, target, "izin");
                await RespondAsync(stream, 200);
                var up = upstream.GetStream();
                var a = stream.CopyToAsync(up, stop);
                var b = up.CopyToAsync(stream, stop);
                await Task.WhenAny(a, b);
            }
            catch (Exception ex) when (ex is IOException or SocketException or OperationCanceledException or ObjectDisposedException)
            {
                // Bağlantı kapandı ya da süre doldu.
            }
            catch (Exception ex)
            {
                // Beklenmeyen hata: günlüğe yazılır, istemci 403 alır (fail-closed).
                Log(logFile, target is null ? "?" : Safe(target), "403", "iç hata " + ex.GetType().Name);
                try
                {
                    await RespondAsync(stream, 403);
                }
                catch (Exception)
                {
                }
            }
        }
    }

    private static async Task<string?> ReadHeadAsync(NetworkStream stream, CancellationToken stop)
    {
        using var cts = CancellationTokenSource.CreateLinkedTokenSource(stop);
        cts.CancelAfter(HeadTimeout);
        var buf = new byte[MaxHeadBytes];
        var len = 0;
        try
        {
            while (len < buf.Length)
            {
                // Bayt bayt okunur: başlıktan sonra gelen TLS baytları tamponda kalmasın.
                var n = await stream.ReadAsync(buf.AsMemory(len, 1), cts.Token);
                if (n == 0)
                {
                    return null;
                }
                len += n;
                if (len >= 4 && buf[len - 4] == '\r' && buf[len - 3] == '\n' && buf[len - 2] == '\r' && buf[len - 1] == '\n')
                {
                    return Encoding.ASCII.GetString(buf, 0, len);
                }
            }
        }
        catch (OperationCanceledException)
        {
        }
        return null;
    }

    private static Task RespondAsync(NetworkStream stream, int code)
    {
        var text = code switch
        {
            200 => "HTTP/1.1 200 Connection Established\r\n\r\n",
            502 => "HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
            _ => "HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\nConnection: close\r\n\r\n",
        };
        return stream.WriteAsync(Encoding.ASCII.GetBytes(text)).AsTask();
    }

    private static bool TrySplitHostPort(string target, out string host, out int port)
    {
        host = "";
        port = 0;
        var colon = target.LastIndexOf(':');
        if (colon <= 0 || !int.TryParse(target[(colon + 1)..], out port) || port is < 1 or > 65535)
        {
            return false;
        }
        host = target[..colon];
        if (host.StartsWith('['))
        {
            return host.EndsWith(']');
        }
        return host.Length <= 253 && host.All(c => char.IsAsciiLetterOrDigit(c) || c is '.' or '-');
    }

    private static IPAddress Normalize(IPAddress a) => a.IsIPv4MappedToIPv6 ? a.MapToIPv4() : a;

    private static HashSet<IPAddress> OwnAddresses()
    {
        var set = new HashSet<IPAddress>();
        foreach (var nic in NetworkInterface.GetAllNetworkInterfaces())
        {
            foreach (var u in nic.GetIPProperties().UnicastAddresses)
            {
                var a = Normalize(u.Address);
                set.Add(a.AddressFamily == AddressFamily.InterNetworkV6 ? new IPAddress(a.GetAddressBytes()) : a);
            }
        }
        return set;
    }

    /// <summary>Yalnız genel unicast adresler geçer; şüphede ret.</summary>
    internal static bool IsGlobalUnicast(IPAddress a)
    {
        if (a.AddressFamily == AddressFamily.InterNetwork)
        {
            var b = a.GetAddressBytes();
            return !(b[0] == 0
                || b[0] == 10
                || b[0] == 127
                || (b[0] == 100 && (b[1] & 0xC0) == 64) // 100.64.0.0/10 (CGNAT, Tailscale)
                || (b[0] == 169 && b[1] == 254)
                || (b[0] == 172 && (b[1] & 0xF0) == 16)
                || (b[0] == 192 && b[1] == 0 && b[2] == 0)
                || (b[0] == 192 && b[1] == 0 && b[2] == 2)
                || (b[0] == 192 && b[1] == 168)
                || (b[0] == 198 && (b[1] & 0xFE) == 18)
                || (b[0] == 198 && b[1] == 51 && b[2] == 100)
                || (b[0] == 203 && b[1] == 0 && b[2] == 113)
                || b[0] >= 224);
        }
        if (a.AddressFamily == AddressFamily.InterNetworkV6)
        {
            var b = a.GetAddressBytes();
            if ((b[0] & 0xE0) != 0x20) // yalnız 2000::/3
            {
                return false;
            }
            if (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0x0d && b[3] == 0xb8) // 2001:db8::/32 belge
            {
                return false;
            }
            if (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0x00 && b[3] == 0x00) // 2001::/32 Teredo
            {
                return false;
            }
            if (b[0] == 0x20 && b[1] == 0x02) // 2002::/16 6to4 (IPv4 gömer)
            {
                return false;
            }
            return true;
        }
        return false;
    }

    private static string Safe(string s) => new(s.Take(80).Select(c => char.IsControl(c) ? '?' : c).ToArray());

    private static void Log(string file, string target, string verdict, string? reason = null)
    {
        var line = $"{DateTime.Now:yyyy-MM-dd HH:mm:ss}\t{target}\t{verdict}{(reason is null ? "" : "\t" + reason)}\n";
        lock (LogLock)
        {
            File.AppendAllText(file, line, new UTF8Encoding(false));
        }
        Console.Write(line);
    }
}

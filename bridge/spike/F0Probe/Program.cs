// F0-1 Görev 1 için atılabilir deneme konsolu. Ürün koduna girmez.
// Kipler:
//   run <stdin dosyası|-> <çıktı dosyası> <çalışma klasörü> <exe> [arg...]
//       exe'yi yalnız izin listesindeki ortam adlarıyla başlatır; stdout'u dosyaya yazar, çıkış kodunu basar.
//   job <git yolu>
//       kendini KILL_ON_JOB_CLOSE job'ına alır; ping çocuğu (ikinci job'a da atanır), git takma adı üzerinden torun
//       ve CREATE_BREAKAWAY_FROM_JOB ile bir çocuk dener; PID'leri basar ve bekler (dışarıdan öldürülmek için).
//   addr <port>
//       TCP dinler; her bağlantıda uzak ve yerel adresin "eşit / farklı" olduğunu basar (adresler basılmaz).
//   proxy <port> <günlük dosyası> [--izin <dosya>] [--sure <dk>]          (F0-2)
//       Yalnız 127.0.0.1 üzerinde CONNECT tüneli. Günlüğe yalnız zaman, ana makine:port ve karar yazılır; TLS çözülmez,
//       içerik yazılmaz. Bkz. Proxy.cs.
//   access <hedefler> <sonuç>, logon <hesap>                                (F0-2 Görev 3; bkz. Hesap.cs)
//   addr: yerel istemcide bağlantının hesap sınıfını da basar (kurucu, fos-ajan, SYSTEM, bilinmiyor).
//   health <tailnet IPv4> <port> [--sure <dk>]                                (F0-2 Görev 5)
//       Yalnız o adreste ve portta dinler; "GET /health" isteğine "200 ok", başka her isteğe 404 döner, başka bir şey
//       yapmaz. Adres 100.64.0.0/10 içinde olmalı. Adres henüz yoksa (açılışta Tailscale bağlanmadıysa) 2 dakika
//       boyunca yeniden dener, sonra çıkar. Süre dolunca (varsayılan 30 dk) kendiliğinden kapanır. Adres basılmaz.
//   jobrun <exe> [arg...]                                                      (F0-2 Görev 4 Step 4)
//       job kipinin türü: kendini KILL_ON_JOB_CLOSE job'ına alır, exe'yi çocuk olarak başlatır (job'ı kalıtır), PID'i
//       basar ve bekler (dışarıdan öldürülmek için).
using System.ComponentModel;
using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Text;

var utf8 = new UTF8Encoding(false);
Console.OutputEncoding = utf8;

string[] allowed =
[
    "SystemRoot", "SystemDrive", "windir", "ComSpec", "PATHEXT", "PATH", "TEMP", "TMP", "USERPROFILE", "HOMEDRIVE",
    "HOMEPATH", "HOME", "USERNAME", "USERDOMAIN", "APPDATA", "LOCALAPPDATA", "ProgramData", "ProgramFiles",
    "ProgramFiles(x86)", "ProgramW6432", "CommonProgramFiles", "CommonProgramFiles(x86)", "CommonProgramW6432",
    "PROCESSOR_ARCHITECTURE", "NUMBER_OF_PROCESSORS", "OS", "LANG", "JAVA_HOME", "ANDROID_HOME", "ANDROID_SDK_ROOT",
    "FLUTTER_ROOT", "PUB_CACHE", "PUB_HOSTED_URL", "FLUTTER_STORAGE_BASE_URL", "GRADLE_USER_HOME", "DOTNET_ROOT",
    "NUGET_PACKAGES", "CHROME_EXECUTABLE",
];
var extraAllowed = (Environment.GetEnvironmentVariable("F0_EXTRA_ALLOWED") ?? "")
    .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);

void ApplyAllowlist(IDictionary<string, string?> env)
{
    var parent = Environment.GetEnvironmentVariables();
    env.Clear();
    foreach (System.Collections.DictionaryEntry e in parent)
    {
        var name = (string)e.Key;
        if (allowed.Contains(name, StringComparer.OrdinalIgnoreCase) || extraAllowed.Contains(name, StringComparer.OrdinalIgnoreCase))
        {
            env[name] = (string?)e.Value;
        }
    }
}

switch (args[0])
{
    case "run":
        return await Run(args[1], args[2], args[3], args[4], args[5..]);
    case "job":
        return Job(args[1]);
    case "addr":
        return await Addr(int.Parse(args[1]));
    case "proxy":
        return await Proxy.RunAsync(args[1..]);
    case "access":
        return Hesap.Access(args[1], args[2]);
    case "logon":
        return Hesap.Logon(args[1]);
    case "health":
        return await Health(args[1..]);
    case "jobrun":
        return JobRun(args[1], args[2..]);
    default:
        Console.Error.WriteLine("bilinmeyen kip");
        return 2;
}

async Task<int> Run(string stdinFile, string outFile, string workDir, string exe, string[] rest)
{
    var psi = new ProcessStartInfo(exe)
    {
        WorkingDirectory = workDir,
        RedirectStandardInput = true,
        RedirectStandardOutput = true,
        RedirectStandardError = true,
        StandardInputEncoding = utf8,
        StandardOutputEncoding = utf8,
        StandardErrorEncoding = utf8,
        UseShellExecute = false,
        CreateNoWindow = true,
    };
    foreach (var a in rest)
    {
        psi.ArgumentList.Add(a);
    }
    ApplyAllowlist(psi.Environment);
    Console.WriteLine($"ortam: {psi.Environment.Count} ad: {string.Join(",", psi.Environment.Keys.Order())}");
    var sw = Stopwatch.StartNew();
    using var p = Process.Start(psi)!;
    var stdoutTask = p.StandardOutput.ReadToEndAsync();
    var stderrTask = p.StandardError.ReadToEndAsync();
    if (stdinFile != "-")
    {
        await p.StandardInput.WriteAsync(await File.ReadAllTextAsync(stdinFile, utf8));
    }
    p.StandardInput.Close();
    await p.WaitForExitAsync();
    var stdout = await stdoutTask;
    var stderr = await stderrTask;
    await File.WriteAllTextAsync(outFile, stdout + (stderr.Length > 0 ? "\n--- stderr ---\n" + stderr : ""), utf8);
    Console.WriteLine($"exit {p.ExitCode}; {sw.ElapsedMilliseconds} ms; stdout {stdout.Length}, stderr {stderr.Length} karakter");
    return p.ExitCode;
}

int Job(string gitPath)
{
    var outer = Native.CreateKillOnCloseJob();
    if (!Native.AssignProcessToJobObject(outer, Process.GetCurrentProcess().Handle))
    {
        Console.WriteLine($"kendini job'a alma BAŞARISIZ: {new Win32Exception(Marshal.GetLastWin32Error()).Message}");
        return 1;
    }
    Console.WriteLine("kendini job'a alma: tamam");

    var ping = Process.Start(new ProcessStartInfo("cmd.exe", "/c ping -n 60 127.0.0.1") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true })!;
    var inner = Native.CreateKillOnCloseJob();
    var nested = Native.AssignProcessToJobObject(inner, ping.Handle);
    Console.WriteLine($"cmd/ping pid {ping.Id}; iç içe atama: {(nested ? "tamam" : "RED " + new Win32Exception(Marshal.GetLastWin32Error()).Message)}");

    var gitPsi = new ProcessStartInfo(gitPath) { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, WorkingDirectory = Path.GetTempPath() };
    foreach (var a in new[] { "-c", "alias.w=!ping -n 60 127.0.0.1", "w" })
    {
        gitPsi.ArgumentList.Add(a);
    }
    var git = Process.Start(gitPsi)!;
    Console.WriteLine($"git pid {git.Id}");

    var breakaway = Native.TryStartBreakaway("cmd.exe /c ping -n 60 127.0.0.1", out var bPid, out var bErr);
    Console.WriteLine(breakaway ? $"breakaway başladı pid {bPid}" : $"breakaway reddedildi: {bErr}");

    Console.WriteLine("bekliyorum");
    Thread.Sleep(Timeout.Infinite);
    GC.KeepAlive(inner);
    return 0;
}

int JobRun(string exe, string[] rest)
{
    var job = Native.CreateKillOnCloseJob();
    if (!Native.AssignProcessToJobObject(job, Process.GetCurrentProcess().Handle))
    {
        Console.WriteLine($"kendini job'a alma BAŞARISIZ: {new Win32Exception(Marshal.GetLastWin32Error()).Message}");
        return 1;
    }
    var psi = new ProcessStartInfo(exe) { UseShellExecute = false, CreateNoWindow = true };
    foreach (var a in rest)
    {
        psi.ArgumentList.Add(a);
    }
    using var child = Process.Start(psi)!;
    Console.WriteLine($"kendini job'a alma: tamam; çocuk pid {child.Id}; bekliyorum");
    Thread.Sleep(Timeout.Infinite);
    GC.KeepAlive(job);
    return 0;
}

async Task<int> Addr(int port)
{
    var listener = new TcpListener(IPAddress.IPv6Any, port);
    listener.Server.DualMode = true;
    listener.Start();
    Console.WriteLine($"dinliyorum: {port}");
    while (true)
    {
        using var client = await listener.AcceptTcpClientAsync();
        var remote = ((IPEndPoint)client.Client.RemoteEndPoint!).Address;
        var local = ((IPEndPoint)client.Client.LocalEndPoint!).Address;
        var r4 = remote.IsIPv4MappedToIPv6 ? remote.MapToIPv4() : remote;
        var l4 = local.IsIPv4MappedToIPv6 ? local.MapToIPv4() : local;
        var verdict = r4.Equals(l4) ? "eşit" : "farklı";
        var kind = IPAddress.IsLoopback(r4) ? "loopback" : "loopback değil";
        var remoteEp = (IPEndPoint)client.Client.RemoteEndPoint!;
        var owner = verdict == "eşit" ? Hesap.OwnerClass(remoteEp, port) : "yerel değil";
        Console.WriteLine($"{DateTime.Now:HH:mm:ss} bağlantı: {verdict} (uzak {kind}, aile {r4.AddressFamily}); hesap: {owner}");
        try
        {
            var stream = client.GetStream();
            var buf = new byte[4096];
            _ = await stream.ReadAsync(buf);
            var body = utf8.GetBytes($"F0 deneme: {verdict}\n");
            var head = utf8.GetBytes($"HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: {body.Length}\r\nConnection: close\r\n\r\n");
            await stream.WriteAsync(head);
            await stream.WriteAsync(body);
        }
        catch (IOException)
        {
            // İstemci yanıtı beklemeden kapandı (kısa ömürlü istemci); dinleyici sürer.
            Console.WriteLine($"{DateTime.Now:HH:mm:ss} bağlantı yanıtsız kapandı");
        }
    }
}

async Task<int> Health(string[] a)
{
    const string usage = "kullanım: health <tailnet IPv4> <port> [--sure <dk>]";
    if (a.Length < 2 || !IPAddress.TryParse(a[0], out var address) || address.AddressFamily != AddressFamily.InterNetwork
        || !int.TryParse(a[1], out var port) || port is < 1 or > 65535)
    {
        Console.Error.WriteLine(usage);
        return 2;
    }
    var bytes = address.GetAddressBytes();
    if (bytes[0] != 100 || (bytes[1] & 0xC0) != 64)
    {
        Console.Error.WriteLine("adres 100.64.0.0/10 içinde değil");
        return 2;
    }
    var minutes = 30;
    var at = Array.IndexOf(a, "--sure");
    if (at >= 0 && (at + 1 >= a.Length || !int.TryParse(a[at + 1], out minutes) || minutes < 1))
    {
        Console.Error.WriteLine(usage);
        return 2;
    }

    using var stop = new CancellationTokenSource(TimeSpan.FromMinutes(minutes));
    // Açılışta Tailscale adresi henüz bağlanmamış olabilir: 2 dakika boyunca yeniden denenir.
    var bindDeadline = DateTime.UtcNow.AddMinutes(2);
    TcpListener listener;
    while (true)
    {
        listener = new TcpListener(address, port);
        try
        {
            listener.Start();
            break;
        }
        catch (SocketException e) when (e.SocketErrorCode == SocketError.AddressNotAvailable)
        {
            if (DateTime.UtcNow >= bindDeadline)
            {
                Console.WriteLine($"{DateTime.Now:HH:mm:ss} adres 2 dakikada gelmedi; çıkıyorum");
                return 1;
            }
            Console.WriteLine($"{DateTime.Now:HH:mm:ss} adres henüz yok; 5 sn sonra yeniden");
            await Task.Delay(TimeSpan.FromSeconds(5));
        }
    }

    Console.WriteLine($"{DateTime.Now:HH:mm:ss} dinliyorum: port {port}, süre {minutes} dk");
    try
    {
        while (!stop.IsCancellationRequested)
        {
            using var client = await listener.AcceptTcpClientAsync(stop.Token);
            await AnswerHealth(client, stop.Token);
        }
    }
    catch (OperationCanceledException)
    {
        // Süre doldu.
    }
    finally
    {
        listener.Stop();
    }
    Console.WriteLine($"{DateTime.Now:HH:mm:ss} süre doldu; kapandım");
    return 0;
}

async Task AnswerHealth(TcpClient client, CancellationToken stop)
{
    using var timeout = CancellationTokenSource.CreateLinkedTokenSource(stop);
    timeout.CancelAfter(TimeSpan.FromSeconds(5));
    try
    {
        var stream = client.GetStream();
        var buf = new byte[1024];
        var n = 0;
        while (n < buf.Length)
        {
            var read = await stream.ReadAsync(buf.AsMemory(n), timeout.Token);
            if (read == 0)
            {
                break;
            }
            n += read;
            if (Array.IndexOf(buf, (byte)'\n', 0, n) >= 0)
            {
                break;
            }
        }
        var line = Encoding.ASCII.GetString(buf, 0, n).Split('\n')[0].TrimEnd('\r');
        var ok = line is "GET /health HTTP/1.1" or "GET /health HTTP/1.0";
        var body = ok ? "ok\n" : "not found\n";
        var status = ok ? "200 OK" : "404 Not Found";
        var response = $"HTTP/1.1 {status}\r\nContent-Type: text/plain; charset=utf-8\r\nContent-Length: {body.Length}\r\nConnection: close\r\n\r\n{body}";
        await stream.WriteAsync(Encoding.ASCII.GetBytes(response), timeout.Token);
        Console.WriteLine($"{DateTime.Now:HH:mm:ss} istek: {(ok ? "200" : "404")}");
    }
    catch (Exception e) when (e is IOException or OperationCanceledException)
    {
        Console.WriteLine($"{DateTime.Now:HH:mm:ss} istek yanıtsız kapandı");
    }
}

static class Native
{
    private const uint KillOnJobClose = 0x00002000;
    private const uint CreateBreakawayFromJob = 0x01000000;
    private const uint CreateNoWindow = 0x08000000;

    public static IntPtr CreateKillOnCloseJob()
    {
        var h = CreateJobObject(IntPtr.Zero, null);
        if (h == IntPtr.Zero)
        {
            throw new Win32Exception(Marshal.GetLastWin32Error());
        }
        var info = new JOBOBJECT_EXTENDED_LIMIT_INFORMATION { BasicLimitInformation = new() { LimitFlags = KillOnJobClose } };
        var size = Marshal.SizeOf<JOBOBJECT_EXTENDED_LIMIT_INFORMATION>();
        var ptr = Marshal.AllocHGlobal(size);
        try
        {
            Marshal.StructureToPtr(info, ptr, false);
            if (!SetInformationJobObject(h, 9, ptr, (uint)size))
            {
                throw new Win32Exception(Marshal.GetLastWin32Error());
            }
        }
        finally
        {
            Marshal.FreeHGlobal(ptr);
        }
        return h;
    }

    public static bool TryStartBreakaway(string commandLine, out int pid, out string error)
    {
        var si = new STARTUPINFO { cb = Marshal.SizeOf<STARTUPINFO>() };
        var cmd = new StringBuilder(commandLine);
        if (CreateProcess(null, cmd, IntPtr.Zero, IntPtr.Zero, false, CreateBreakawayFromJob | CreateNoWindow, IntPtr.Zero, null, ref si, out var pi))
        {
            pid = pi.dwProcessId;
            error = "";
            CloseHandle(pi.hThread);
            CloseHandle(pi.hProcess);
            return true;
        }
        pid = 0;
        error = new Win32Exception(Marshal.GetLastWin32Error()).Message;
        return false;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct JOBOBJECT_BASIC_LIMIT_INFORMATION
    {
        public long PerProcessUserTimeLimit;
        public long PerJobUserTimeLimit;
        public uint LimitFlags;
        public UIntPtr MinimumWorkingSetSize;
        public UIntPtr MaximumWorkingSetSize;
        public uint ActiveProcessLimit;
        public UIntPtr Affinity;
        public uint PriorityClass;
        public uint SchedulingClass;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct IO_COUNTERS
    {
        public ulong a, b, c, d, e, f;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct JOBOBJECT_EXTENDED_LIMIT_INFORMATION
    {
        public JOBOBJECT_BASIC_LIMIT_INFORMATION BasicLimitInformation;
        public IO_COUNTERS IoInfo;
        public UIntPtr ProcessMemoryLimit;
        public UIntPtr JobMemoryLimit;
        public UIntPtr PeakProcessMemoryUsed;
        public UIntPtr PeakJobMemoryUsed;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct STARTUPINFO
    {
        public int cb;
        public string? lpReserved, lpDesktop, lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2;
        public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct PROCESS_INFORMATION
    {
        public IntPtr hProcess, hThread;
        public int dwProcessId, dwThreadId;
    }

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr CreateJobObject(IntPtr a, string? name);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool SetInformationJobObject(IntPtr h, int cls, IntPtr info, uint len);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern bool CreateProcess(string? app, StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags,
        IntPtr env, string? dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr h);
}

using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using FounderOs.Bridge.Application;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>Başlatılan çocuk süreci bir Job Object'e bağlar; bağlayamazsa istisna atar.</summary>
internal interface IProcessJob
{
    void Add(Process process);
}

/// <summary>Tek koşunun işi: koşu bitince ağacından kalan bütün süreçleri bitirir.</summary>
internal interface IRunJob : IProcessJob, IDisposable
{
    /// <summary>İşteki süreçleri sonlandırır; etkin süreç kalmadıysa true, süre dolduysa false. Çağrı hatasında istisna atar.</summary>
    Task<bool> EndAsync(TimeSpan timeout);
}

/// <summary>
/// Windows Job Object (`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`). Eklenen süreçler ve onların sonradan başlattığı
/// çocuklar, tutamaç kapanınca işletim sistemince öldürülür; köprü süreci nasıl ölürse ölsün (çökme,
/// `Stop-Process -Force`) tutamaç kapanır. Windows dışında örnek işlem yapmaz.
/// <see cref="EnterSelf"/> köprü sürecinin kendisini de böyle bir işe alır (açılışta, koşulsuz).
/// </summary>
public sealed class ChildProcessJob : IRunJob
{
    public const string ContainmentFailedMessage = "Süreç köprünün Job Object'ine eklenemedi ve durduruldu.";
    public const string ContainmentNotStoppedMessage = "Süreç köprünün Job Object'ine eklenemedi ve durdurulamadı.";
    public const string RunNotEndedMessage = "Koşunun süreçleri durdurulamadı; köprüyü yeniden başlat.";

    private const int JobObjectBasicAccountingInformation = 1;
    private const int JobObjectExtendedLimitInformation = 9;
    private const uint JobObjectLimitKillOnJobClose = 0x00002000;

    private static readonly TimeSpan EndPollInterval = TimeSpan.FromMilliseconds(20);
    private static readonly object SelfGate = new();
    private static ChildProcessJob? _self;

    private readonly object _gate = new();
    private IntPtr _handle;

    /// <summary><see cref="EnterSelf"/> başarıyla tamamlandıysa true.</summary>
    public static bool IsContained
    {
        get
        {
            lock (SelfGate)
            {
                return _self is not null;
            }
        }
    }

    /// <summary>
    /// Geçerli süreci `KILL_ON_JOB_CLOSE` bir işe atar; tutamaç süreç boyunca açık kalır, süreç ölünce kapanır ve
    /// bütün alt ağaç ölür. Başarısızsa <see cref="Win32Exception"/>; ikinci çağrı etkisizdir. Windows dışında
    /// <see cref="PlatformNotSupportedException"/>.
    /// </summary>
    public static void EnterSelf()
    {
        if (!OperatingSystem.IsWindows())
        {
            throw new PlatformNotSupportedException("Köprü süreci yalnız Windows'ta Job Object'e alınabilir.");
        }
        lock (SelfGate)
        {
            if (_self is not null)
            {
                return;
            }
            var job = new ChildProcessJob();
            if (!AssignProcessToJobObject(job._handle, GetCurrentProcess()))
            {
                var error = Marshal.GetLastWin32Error();
                job.Dispose();
                throw new Win32Exception(error, "Köprü süreci Job Object'e alınamadı.");
            }
            _self = job;
        }
    }

    public ChildProcessJob()
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }
        _handle = CreateJobObject(IntPtr.Zero, null);
        if (_handle == IntPtr.Zero)
        {
            throw new Win32Exception(Marshal.GetLastWin32Error(), "Job Object oluşturulamadı.");
        }
        var info = new JOBOBJECT_EXTENDED_LIMIT_INFORMATION
        {
            BasicLimitInformation = new JOBOBJECT_BASIC_LIMIT_INFORMATION { LimitFlags = JobObjectLimitKillOnJobClose },
        };
        var size = Marshal.SizeOf<JOBOBJECT_EXTENDED_LIMIT_INFORMATION>();
        var ptr = Marshal.AllocHGlobal(size);
        try
        {
            Marshal.StructureToPtr(info, ptr, fDeleteOld: false);
            if (!SetInformationJobObject(_handle, JobObjectExtendedLimitInformation, ptr, (uint)size))
            {
                var error = Marshal.GetLastWin32Error();
                CloseHandle(_handle);
                _handle = IntPtr.Zero;
                throw new Win32Exception(error, "Job Object sınırı ayarlanamadı.");
            }
        }
        finally
        {
            Marshal.FreeHGlobal(ptr);
        }
    }

    /// <summary>Süreci işe bağlar. Süreç zaten bittiyse ya da Windows dışındaysa bir şey yapmaz.</summary>
    public void Add(Process process)
    {
        lock (_gate)
        {
            if (_handle == IntPtr.Zero || process.HasExited)
            {
                return;
            }
            if (!AssignProcessToJobObject(_handle, process.Handle))
            {
                var error = Marshal.GetLastWin32Error();
                if (!process.HasExited)
                {
                    throw new Win32Exception(error, "Süreç Job Object'e eklenemedi.");
                }
            }
        }
    }

    /// <summary>
    /// İşteki (ve içindeki işlerdeki) bütün süreçleri sonlandırır, etkin süreç sayısı 0 olana dek bekler. Ara süreci ölmüş torun da
    /// işte kaldığı için bulunur. Windows dışında işlem yapmaz ve true döner.
    /// </summary>
    public async Task<bool> EndAsync(TimeSpan timeout)
    {
        if (!OperatingSystem.IsWindows())
        {
            return true;
        }
        var clock = Stopwatch.StartNew();
        var first = true;
        while (TerminateAndCount(first) > 0)
        {
            if (clock.Elapsed >= timeout)
            {
                return false;
            }
            first = false;
            await Task.Delay(EndPollInterval);
        }
        return true;
    }

    /// <summary>
    /// Sonlandırır ve kalan etkin süreçleri sayar. Yinelenen çağrı, sonlandırma sırasında doğan süreci yakalamak içindir; onda
    /// yalnız sayı belirleyicidir, ilk çağrıda sonlandırma hatası da istisnadır.
    /// </summary>
    private uint TerminateAndCount(bool requireTerminate)
    {
        lock (_gate)
        {
            ObjectDisposedException.ThrowIf(_handle == IntPtr.Zero, this);
            if (!TerminateJobObject(_handle, 1) && requireTerminate)
            {
                throw new Win32Exception(Marshal.GetLastWin32Error(), "Job Object sonlandırılamadı.");
            }
            var size = (uint)Marshal.SizeOf<JOBOBJECT_BASIC_ACCOUNTING_INFORMATION>();
            if (!QueryInformationJobObject(_handle, JobObjectBasicAccountingInformation, out var info, size, IntPtr.Zero))
            {
                throw new Win32Exception(Marshal.GetLastWin32Error(), "Job Object'teki süreçler sayılamadı.");
            }
            return info.ActiveProcesses;
        }
    }

    public void Dispose()
    {
        lock (_gate)
        {
            if (_handle != IntPtr.Zero)
            {
                CloseHandle(_handle);
                _handle = IntPtr.Zero;
            }
        }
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
    private struct JOBOBJECT_BASIC_ACCOUNTING_INFORMATION
    {
        public long TotalUserTime;
        public long TotalKernelTime;
        public long ThisPeriodTotalUserTime;
        public long ThisPeriodTotalKernelTime;
        public uint TotalPageFaultCount;
        public uint TotalProcesses;
        public uint ActiveProcesses;
        public uint TotalTerminatedProcesses;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct IO_COUNTERS
    {
        public ulong ReadOperationCount;
        public ulong WriteOperationCount;
        public ulong OtherOperationCount;
        public ulong ReadTransferCount;
        public ulong WriteTransferCount;
        public ulong OtherTransferCount;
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

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr CreateJobObject(IntPtr lpJobAttributes, string? lpName);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool SetInformationJobObject(IntPtr hJob, int infoClass, IntPtr lpInfo, uint cbInfoLength);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool AssignProcessToJobObject(IntPtr hJob, IntPtr hProcess);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool TerminateJobObject(IntPtr hJob, uint uExitCode);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool QueryInformationJobObject(IntPtr hJob, int infoClass, out JOBOBJECT_BASIC_ACCOUNTING_INFORMATION lpInfo,
        uint cbInfoLength, IntPtr lpReturnLength);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool CloseHandle(IntPtr hObject);

    [DllImport("kernel32.dll")]
    private static extern IntPtr GetCurrentProcess();
}

/// <summary>Koşucuların ortak kapsama adımları: başlatmadan önce denetim, başlattıktan hemen sonra işe bağlama, koşu bitince bitirme.</summary>
internal static class ProcessContainment
{
    /// <summary>Koşu bittikten sonra kalan süreçlerin ölmesi için beklenen en uzun süre.</summary>
    public static readonly TimeSpan EndTimeout = TimeSpan.FromSeconds(5);

    /// <summary>
    /// Koşunun kalan süreçlerini bitirir; koşunun iptal belirtecine bağlı değildir. Bitirilemezse ya da bitirme çağrısı hata verirse
    /// <see cref="ProcessContainmentException.MayStillRun"/> taşıyan istisna atar; <c>finally</c> içinde çağrılınca koşunun kendi
    /// sonucunun ve istisnasının yerine geçer.
    /// </summary>
    public static async Task EndRunAsync(IRunJob runJob, ILogger logger)
    {
        bool ended;
        try
        {
            ended = await runJob.EndAsync(EndTimeout);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Koşunun süreçleri bitirilemedi.");
            throw new ProcessContainmentException(ChildProcessJob.RunNotEndedMessage, ex) { MayStillRun = true };
        }
        if (!ended)
        {
            logger.LogError("Koşunun süreçleri {Timeout} içinde bitmedi.", EndTimeout);
            throw new ProcessContainmentException(ChildProcessJob.RunNotEndedMessage) { MayStillRun = true };
        }
    }

    /// <summary>Açık bir job verilmemişse köprü süreci kapsanmış olmalıdır; değilse süreç başlatılmaz.</summary>
    public static void EnsureCanStart(bool explicitJob)
    {
        if (!explicitJob && !ChildProcessJob.IsContained)
        {
            throw new ProcessContainmentException(ChildProcessJob.ContainmentFailedMessage);
        }
    }

    /// <summary>
    /// Süreci işe ekler; eklenemezse süreç ağacını öldürür ve <see cref="ProcessContainmentException"/> atar. İleti "durduruldu"
    /// yalnız süreç 5 saniye içinde gerçekten çıktıysa, değilse "durdurulamadı" der. <c>Add</c> hatası iç istisnadır ve
    /// (verildiyse) günlüğe yazılır.
    /// </summary>
    public static void Attach(IProcessJob job, Process process, ILogger? logger = null) => Attach(job, process, logger, StopTree);

    /// <summary>Test dikişi: <paramref name="stop"/> süreci durdurur ve gerçekten çıktıysa true döner.</summary>
    internal static void Attach(IProcessJob job, Process process, ILogger? logger, Func<Process, bool> stop)
    {
        try
        {
            job.Add(process);
        }
        catch (Exception ex)
        {
            var stopped = stop(process);
            logger?.LogError(ex, "Süreç (pid {Pid}) Job Object'ine eklenemedi; durduruldu: {Stopped}.", process.Id, stopped);
            throw new ProcessContainmentException(
                stopped ? ChildProcessJob.ContainmentFailedMessage : ChildProcessJob.ContainmentNotStoppedMessage, ex)
            {
                MayStillRun = !stopped,
            };
        }
    }

    /// <summary>Süreç ağacını öldürür; süreç 5 saniye içinde çıktıysa true, çıkmadıysa ya da durumu okunamıyorsa false.</summary>
    internal static bool StopTree(Process process)
    {
        try
        {
            if (!process.HasExited)
            {
                process.Kill(entireProcessTree: true);
            }
            return process.WaitForExit(5000);
        }
        catch (Exception ex) when (ex is InvalidOperationException or Win32Exception)
        {
            return false;
        }
    }
}

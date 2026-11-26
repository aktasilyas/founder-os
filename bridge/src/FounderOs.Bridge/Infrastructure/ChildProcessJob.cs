using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>Başlatılan çocuk süreci bir Job Object'e bağlar; bağlayamazsa istisna atar.</summary>
internal interface IProcessJob
{
    void Add(Process process);
}

/// <summary>
/// Çocuk süreç köprünün Job Object'ine eklenemedi (ileti sürecin durdurulup durdurulamadığını söyler; asıl hata
/// <c>InnerException</c>'dadır) ya da köprü kapsanmadığı için süreç hiç başlatılmadı.
/// </summary>
public sealed class ProcessContainmentException : Exception
{
    public ProcessContainmentException(string message) : base(message)
    {
    }

    public ProcessContainmentException(string message, Exception inner) : base(message, inner)
    {
    }
}

/// <summary>
/// Windows Job Object (`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE`). Eklenen süreçler ve onların sonradan başlattığı
/// çocuklar, tutamaç kapanınca işletim sistemince öldürülür; köprü süreci nasıl ölürse ölsün (çökme,
/// `Stop-Process -Force`) tutamaç kapanır. Windows dışında örnek işlem yapmaz.
/// <see cref="EnterSelf"/> köprü sürecinin kendisini de böyle bir işe alır (açılışta, koşulsuz).
/// </summary>
public sealed class ChildProcessJob : IProcessJob, IDisposable
{
    public const string ContainmentFailedMessage = "Süreç köprünün Job Object'ine eklenemedi ve durduruldu.";
    public const string ContainmentNotStoppedMessage = "Süreç köprünün Job Object'ine eklenemedi ve durdurulamadı.";

    private const int JobObjectExtendedLimitInformation = 9;
    private const uint JobObjectLimitKillOnJobClose = 0x00002000;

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
    private static extern bool CloseHandle(IntPtr hObject);

    [DllImport("kernel32.dll")]
    private static extern IntPtr GetCurrentProcess();
}

/// <summary>Koşucuların ortak kapsama adımları: başlatmadan önce denetim, başlattıktan hemen sonra işe bağlama.</summary>
internal static class ProcessContainment
{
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
                stopped ? ChildProcessJob.ContainmentFailedMessage : ChildProcessJob.ContainmentNotStoppedMessage, ex);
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

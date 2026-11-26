using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using FounderOs.Bridge.Infrastructure;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>
/// Test süreci <see cref="ChildProcessJob.EnterSelf"/> çağırmaz; gerçek koşuculara bu açık job verilir. Test süreci
/// bitince tutamaç kapanır ve kalan çocuklar ölür.
/// </summary>
internal static class TestJobs
{
    public static ChildProcessJob Shared { get; } = new();
}

/// <summary>`Add` çağrısında <see cref="Win32Exception"/> atan sahte job; atmadan önce isteğe bağlı bir kanca çalışır.</summary>
internal sealed class ThrowingJob(Action<Process>? beforeThrow = null) : IProcessJob
{
    public int Calls { get; private set; }

    public void Add(Process process)
    {
        Calls++;
        beforeThrow?.Invoke(process);
        throw new Win32Exception(5, "CANARY-sahte job reddi");
    }
}

/// <summary>Bir sürecin doğrudan çocukları (`kernel32` ToolHelp anlık görüntüsü).</summary>
internal static class ProcessTree
{
    private const uint SnapProcess = 0x00000002;

    public static List<Process> ChildrenOf(int parentId, string exeName)
    {
        var result = new List<Process>();
        var snapshot = CreateToolhelp32Snapshot(SnapProcess, 0);
        if (snapshot == IntPtr.Zero || snapshot == new IntPtr(-1))
        {
            throw new Win32Exception(Marshal.GetLastWin32Error());
        }
        try
        {
            var entry = new PROCESSENTRY32W { dwSize = (uint)Marshal.SizeOf<PROCESSENTRY32W>() };
            for (var ok = Process32FirstW(snapshot, ref entry); ok; ok = Process32NextW(snapshot, ref entry))
            {
                if (entry.th32ParentProcessID != parentId || !string.Equals(entry.szExeFile, exeName, StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }
                try
                {
                    result.Add(Process.GetProcessById((int)entry.th32ProcessID));
                }
                catch (ArgumentException)
                {
                }
            }
        }
        finally
        {
            CloseHandle(snapshot);
        }
        return result;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct PROCESSENTRY32W
    {
        public uint dwSize;
        public uint cntUsage;
        public uint th32ProcessID;
        public UIntPtr th32DefaultHeapID;
        public uint th32ModuleID;
        public uint cntThreads;
        public uint th32ParentProcessID;
        public int pcPriClassBase;
        public uint dwFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)]
        public string szExeFile;
    }

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr CreateToolhelp32Snapshot(uint dwFlags, uint th32ProcessID);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool Process32FirstW(IntPtr hSnapshot, ref PROCESSENTRY32W lppe);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool Process32NextW(IntPtr hSnapshot, ref PROCESSENTRY32W lppe);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool CloseHandle(IntPtr hObject);
}

using Microsoft.Win32.SafeHandles;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;

// Cada sesión de F5 controla solo los procesos que crea. Al cerrarse el
// depurador, Windows cierra también los descendientes (cmd, Node y la API).
sealed class ProcesosLocales : IDisposable
{
    readonly SafeFileHandle grupo = CreateJobObjectW(IntPtr.Zero, null);
    readonly List<Process> procesos = new();
    public ProcesosLocales()
    {
        var limites = new ExtendedLimits { Basic = new() { Flags=0x2000 } }; // KILL_ON_JOB_CLOSE
        if (grupo.IsInvalid || !SetInformationJobObject(grupo,9,ref limites,(uint)Marshal.SizeOf<ExtendedLimits>()))
            throw new Win32Exception();
    }
    public Process Iniciar(ProcessStartInfo inicio)
    {
        var proceso = Process.Start(inicio) ?? throw new InvalidOperationException("No se pudo iniciar "+inicio.FileName);
        procesos.Add(proceso);
        if (!AssignProcessToJobObject(grupo, proceso.Handle)) {
            var error = new Win32Exception();
            if (!proceso.HasExited) proceso.Kill(true);
            throw error;
        }
        return proceso;
    }
    public void Dispose()
    {
        grupo.Dispose();
        foreach (var p in procesos) p.Dispose();
    }
    [StructLayout(LayoutKind.Sequential)]
    struct BasicLimits {
        public long ProcessTime,JobTime;
        public uint Flags;
        public nuint MinWorkingSet,MaxWorkingSet;
        public uint ActiveCount;
        public nuint Affinity;
        public uint PriorityClass, SchedulingClass;
    }
    [StructLayout(LayoutKind.Sequential)]
    struct ExtendedLimits {
        public BasicLimits Basic;
        public ulong Reads,Writes,Others,ReadBytes,WriteBytes,OtherBytes;
        public nuint ProcessLimit,JobLimit,PeakProcess,PeakJob;
    }
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode, ExactSpelling=true)]
    static extern SafeFileHandle CreateJobObjectW(IntPtr security,string? name);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool SetInformationJobObject(SafeFileHandle h,int kind,ref ExtendedLimits info,uint size);
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool AssignProcessToJobObject(SafeFileHandle h,IntPtr process);
}

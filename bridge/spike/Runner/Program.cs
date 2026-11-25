// Atılabilir deneme: claude'u Process ile başlatır, stdout'u satır satır varış saatiyle yazar.
// Kullanım: dotnet run -- <claude yolu> <çalışma klasörü> <sistem istemi dosyası>
using System.Diagnostics;
using System.Text;

var claudePath = args[0];
var workDir = args[1];
var systemFile = args[2];
var utf8 = new UTF8Encoding(encoderShouldEmitUTF8Identifier: false);

var psi = new ProcessStartInfo(claudePath)
{
    WorkingDirectory = workDir,
    RedirectStandardInput = true,
    RedirectStandardOutput = true,
    RedirectStandardError = true,
    StandardOutputEncoding = utf8,
    StandardErrorEncoding = utf8,
    StandardInputEncoding = utf8,
    UseShellExecute = false,
    CreateNoWindow = true,
};
foreach (var a in new[] { "-p", "--output-format", "stream-json", "--verbose", "--permission-mode", "dontAsk",
             "--allowedTools", "Read", "--append-system-prompt-file", systemFile })
    psi.ArgumentList.Add(a);
foreach (var key in psi.Environment.Keys.ToList())
    if (key.StartsWith("ANTHROPIC_", StringComparison.OrdinalIgnoreCase) || key.StartsWith("CLAUDE", StringComparison.OrdinalIgnoreCase))
        psi.Environment.Remove(key);

var sw = Stopwatch.StartNew();
using var p = Process.Start(psi)!;
var stderrTask = p.StandardError.ReadToEndAsync();
await p.StandardInput.WriteAsync("İki cümleyle Ankara'yı anlat.");
p.StandardInput.Close();

var outFile = Path.Combine(workDir, "runner-out.jsonl");
await using var sink = new StreamWriter(outFile, false, utf8);
string? line;
while ((line = await p.StandardOutput.ReadLineAsync()) is not null)
{
    await sink.WriteLineAsync(line);
    var head = line.Length > 80 ? line[..80] : line;
    Console.WriteLine($"{sw.ElapsedMilliseconds,7} ms  {head}");
}
await p.WaitForExitAsync();
Console.WriteLine($"exit {p.ExitCode}; stderr {(await stderrTask).Length} karakter; çıktı {outFile}");

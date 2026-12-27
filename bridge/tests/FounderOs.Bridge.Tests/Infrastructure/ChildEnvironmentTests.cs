using FounderOs.Bridge.Infrastructure;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class ChildEnvironmentTests
{
    [Fact]
    public void Only_allowed_names_reach_the_child_and_no_canary_survives()
    {
        var parent = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase)
        {
            ["PATH"] = @"C:\x",
            ["SystemRoot"] = @"C:\Windows",
            ["Bridge__Token"] = "CANARY-BRIDGE-7f3a",
            ["STITCH_API_KEY"] = "CANARY-STITCH-91c2",
            ["ANTHROPIC_API_KEY"] = "CANARY-API-0000",
            ["CLAUDE_CODE_OAUTH_TOKEN"] = "CANARY-OAUTH-1111",
            ["GITHUB_TOKEN"] = "CANARY-GH-2222",
            ["FIGMA_TOKEN"] = "CANARY-FIGMA-3333",
        };
        var target = new Dictionary<string, string?> { ["LEFTOVER"] = "CANARY-OLD-4444" };

        ChildEnvironment.Apply(target, parent);

        Assert.Equal(new[] { "PATH", "SystemRoot" }, target.Keys.OrderBy(k => k, StringComparer.Ordinal));
        Assert.DoesNotContain(target.Values, v => v!.Contains("CANARY-"));
    }

    [Theory]
    [InlineData("bridge__token")]
    [InlineData("BRIDGE__TOKEN")]
    public void Token_name_in_any_case_does_not_pass(string name)
    {
        var parent = new Dictionary<string, string?> { [name] = "CANARY-BRIDGE-1", ["PATH"] = "p" };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, parent);

        Assert.Equal(["PATH"], target.Keys);
    }

    [Fact]
    public void Allowed_names_match_case_insensitively()
    {
        var parent = new Dictionary<string, string?> { ["path"] = "p", ["systemroot"] = "r" };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, parent);

        Assert.Equal(2, target.Count);
    }

    [Fact]
    public void Extra_allowed_name_passes_and_is_written_last()
    {
        var parent = new Dictionary<string, string?> { ["HOME"] = "parent" };
        var target = new Dictionary<string, string?>();

        ChildEnvironment.Apply(target, parent, new Dictionary<string, string> { ["GIT_TERMINAL_PROMPT"] = "0", ["HOME"] = "extra" });

        Assert.Equal("0", target["GIT_TERMINAL_PROMPT"]);
        Assert.Equal("extra", target["HOME"]);
    }

    [Theory]
    [InlineData("Bridge__Token")]
    [InlineData("ANTHROPIC_API_KEY")]
    [InlineData("claudecode")]
    [InlineData("STITCH_API_KEY")]
    [InlineData("MY_SECRET")]
    public void Extra_name_outside_the_list_is_rejected(string name)
    {
        var target = new Dictionary<string, string?>();

        Assert.Throws<ArgumentException>(() =>
            ChildEnvironment.Apply(target, new Dictionary<string, string?>(), new Dictionary<string, string> { [name] = "CANARY-X" }));
    }

    /// <summary>Liste sessizce büyüyemez: ad eklemek ya da çıkarmak bu testin de bilerek değişmesini ister.</summary>
    [Fact]
    public void Allow_lists_are_pinned_name_by_name()
    {
        Assert.Equal(
            [
                "SystemRoot", "SystemDrive", "windir", "ComSpec", "PATHEXT", "PATH", "TEMP", "TMP",
                "USERPROFILE", "HOMEDRIVE", "HOMEPATH", "HOME", "USERNAME", "USERDOMAIN", "APPDATA", "LOCALAPPDATA",
                "ProgramData", "ProgramFiles", "ProgramFiles(x86)", "ProgramW6432",
                "CommonProgramFiles", "CommonProgramFiles(x86)", "CommonProgramW6432",
                "PROCESSOR_ARCHITECTURE", "NUMBER_OF_PROCESSORS", "OS", "LANG",
                "JAVA_HOME", "ANDROID_HOME", "ANDROID_SDK_ROOT", "FLUTTER_ROOT", "PUB_CACHE", "PUB_HOSTED_URL",
                "FLUTTER_STORAGE_BASE_URL", "GRADLE_USER_HOME", "DOTNET_ROOT", "NUGET_PACKAGES", "CHROME_EXECUTABLE",
            ],
            ChildEnvironment.Allowed);
        Assert.Equal(
            [
                "GIT_TERMINAL_PROMPT", "GIT_EDITOR", "GIT_SEQUENCE_EDITOR", "GIT_PAGER", "GIT_ASKPASS", "GCM_INTERACTIVE",
                "GIT_CONFIG_GLOBAL", "GIT_CONFIG_NOSYSTEM", "HOME",
            ],
            ChildEnvironment.ExtraAllowed);
    }
}

/// <summary>
/// Ebeveyn ortamına kanarya yazan sınıflar tek koleksiyondadır ve başka hiçbir testle koşut koşmaz: ortam süreç genelinde
/// ortaktır; köprüyü ya da ebeveyn ortamını miras alan bir süreci başlatan testler kanaryayı ayar sanabilir.
/// </summary>
[CollectionDefinition(ChildProcessProbe.CollectionName, DisableParallelization = true)]
public sealed class ChildProcessEnvironmentCollection;

/// <summary>
/// Gerçek çocuk sürecin ortam dökümünü (`AD=değer` satırları) sınar. Hata iletileri yalnız ad taşır; değer yazılmaz.
/// </summary>
internal static class ChildProcessProbe
{
    public const string CollectionName = "ChildProcessEnvironment";

    /// <summary>Ortam adları Windows'ta harf duyarsız, Linux'ta harf duyarlıdır.</summary>
    private static readonly StringComparer NameComparer =
        OperatingSystem.IsWindows() ? StringComparer.OrdinalIgnoreCase : StringComparer.Ordinal;

    /// <summary>
    /// Üç sırrın kanaryası ebeveyndeyken `run` ile çocuğu koşturur; dökümde kanaryanın adı da değeri de olmamalıdır.
    /// Başlatıcılar süreci ilk beklemeden önce başlatır; bu yüzden `run()` döndüğünde çocuk başlamıştır. Kanaryanın
    /// ebeveynde durduğu hem o anda hem çocuk bitince denetlenir; yoksa sonuç boş geçerdi.
    /// </summary>
    public static async Task<string> RunWithCanariesAsync(string tokenName, Func<Task<string>> run)
    {
        string[] names = [tokenName, "ANTHROPIC_API_KEY", "STITCH_API_KEY"];
        var canaries = names.ToDictionary(n => n, _ => "CANARY-" + Guid.NewGuid().ToString("N"));
        var previous = names.ToDictionary(n => n, n => Environment.GetEnvironmentVariable(n));
        try
        {
            foreach (var (name, value) in canaries)
            {
                Environment.SetEnvironmentVariable(name, value);
            }

            var running = run();
            AssertInParent(canaries);
            var output = await running;
            AssertInParent(canaries);

            var seen = ParseNames(output);
            foreach (var (name, value) in canaries)
            {
                Assert.False(seen.Contains(name, StringComparer.OrdinalIgnoreCase), $"Çocuk kanarya adını gördü: {name}");
                Assert.False(output.Contains(value, StringComparison.OrdinalIgnoreCase), $"Çocuk kanarya değerini gördü: {name}");
            }
            return output;
        }
        finally
        {
            foreach (var (name, value) in previous)
            {
                Environment.SetEnvironmentVariable(name, value);
            }
        }
    }

    /// <summary>
    /// Görülen adlar = (izin listesi ∩ ebeveyn ortamı) + `extra`. `addedByChild`, kabuğun ya da git'in çocukta kendisinin
    /// eklediği adlardır; bulunmaları zorunlu değildir. Bunların dışındaki her ad ve her eksik ad testi düşürür.
    /// </summary>
    public static void AssertNames(string output, IEnumerable<string> extra, IEnumerable<string> addedByChild)
    {
        var seen = ParseNames(output);
        var expected = Environment.GetEnvironmentVariables().Keys.Cast<string>()
            .Intersect(ChildEnvironment.Allowed, NameComparer)
            .Union(extra, NameComparer)
            .ToList();
        var unexpected = seen.Except(expected, NameComparer).Except(addedByChild, NameComparer).Order(StringComparer.Ordinal).ToList();
        var missing = expected.Except(seen, NameComparer).Order(StringComparer.Ordinal).ToList();

        Assert.True(unexpected.Count == 0 && missing.Count == 0,
            $"Beklenmeyen adlar: [{string.Join(", ", unexpected)}]; eksik adlar: [{string.Join(", ", missing)}]");
    }

    private static void AssertInParent(Dictionary<string, string> canaries)
    {
        foreach (var (name, value) in canaries)
        {
            Assert.True(Environment.GetEnvironmentVariable(name) == value, $"Kanarya ebeveynde değil: {name}");
        }
    }

    private static List<string> ParseNames(string output)
    {
        var names = new List<string>();
        foreach (var line in output.Split('\n').Select(l => l.TrimEnd('\r')).Where(l => l.Length > 0))
        {
            var separator = line.IndexOf('=');
            Assert.True(separator > 0, "Ortam dökümünde AD=değer biçiminde olmayan satır var.");
            names.Add(line[..separator]);
        }
        Assert.NotEmpty(names);
        return names;
    }
}

using System.Text;
using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Proje klasörünü şablondan (`bridge/templates/proje/`) kurar: dosyaları kopyalar, `{{PROJE_ADI}}` ve `{{FIKIR}}`
/// yer tutucularını doldurur, `git init -b main` ve ilk commit ("chore: project skeleton").
/// </summary>
public sealed partial class ProjectScaffolder(BridgeOptions options, IGitClient git)
{
    public const string SkeletonCommitMessage = "chore: project skeleton";
    public const string FolderExistsMessage = "Proje klasörü zaten var.";
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);
    private static readonly UTF8Encoding StrictUtf8 = new(encoderShouldEmitUTF8Identifier: false, throwOnInvalidBytes: true);

    [GeneratedRegex(@"\{\{(PROJE_ADI|FIKIR)\}\}")]
    private static partial Regex Placeholder();

    /// <summary>
    /// Klasör yoksa açılır; var ve boşsa kullanılır; var ve doluysa <see cref="InvalidOperationException"/>.
    /// Kurulum klasöre dokunduktan sonra yarıda kalırsa klasör silinmez, olduğu gibi bırakılır ve
    /// <see cref="ScaffoldIncompleteException"/> atılır (asıl hata <c>InnerException</c>'dadır).
    /// </summary>
    public async Task CreateAsync(string workDir, string name, string idea, CancellationToken ct)
    {
        if (Directory.Exists(workDir) && Directory.EnumerateFileSystemEntries(workDir).Any())
        {
            throw new InvalidOperationException(FolderExistsMessage);
        }
        if (!Directory.Exists(options.TemplatesDir))
        {
            throw new InvalidOperationException($"Proje şablonu bulunamadı: {options.TemplatesDir}");
        }

        Directory.CreateDirectory(workDir);
        try
        {
            CopyTemplate(options.TemplatesDir, workDir, name, idea);
            await git.InitAsync(workDir, ct);
            await git.CommitAllAsync(workDir, SkeletonCommitMessage, ct);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            throw new ScaffoldIncompleteException(Path.GetFileName(workDir), ex);
        }
    }

    private static void CopyTemplate(string templateDir, string workDir, string name, string idea)
    {
        foreach (var source in Directory.EnumerateFiles(templateDir, "*", SearchOption.AllDirectories))
        {
            var target = Path.Combine(workDir, Path.GetRelativePath(templateDir, source));
            Directory.CreateDirectory(Path.GetDirectoryName(target)!);
            var bytes = File.ReadAllBytes(source);
            if (TryDecodeText(bytes, out var text))
            {
                var filled = Placeholder().Replace(text, m => m.Groups[1].Value == "PROJE_ADI" ? name : idea);
                File.WriteAllText(target, filled.ReplaceLineEndings("\n"), Utf8NoBom);
            }
            else
            {
                File.WriteAllBytes(target, bytes);
            }
        }
    }

    /// <summary>NUL baytı yoksa ve geçerli UTF-8 ise metin sayılır (baştaki BOM atılır).</summary>
    private static bool TryDecodeText(byte[] bytes, out string text)
    {
        text = "";
        if (Array.IndexOf(bytes, (byte)0) >= 0)
        {
            return false;
        }
        try
        {
            text = StrictUtf8.GetString(bytes).TrimStart('﻿');
            return true;
        }
        catch (DecoderFallbackException)
        {
            return false;
        }
    }
}

/// <summary>Proje kurulumu klasöre dokunduktan sonra yarıda kaldı; klasör silinmedi, yerinde duruyor.</summary>
public sealed class ScaffoldIncompleteException(string folderName, Exception inner) : Exception(inner.Message, inner)
{
    /// <summary>Yalnız klasör adı (tam yol değil).</summary>
    public string FolderName { get; } = folderName;
}

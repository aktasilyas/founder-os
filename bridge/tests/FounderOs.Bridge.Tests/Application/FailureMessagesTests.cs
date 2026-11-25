using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Application;

public class FailureMessagesTests
{
    [Theory]
    [InlineData("Ajan hata bildirdi: Failed to authenticate. API Error: 401")]
    [InlineData("Ajan hata bildirdi: OAuth token has expired")]
    [InlineData("oauth token revoked")]
    public void Login_errors_start_with_login_expired_and_keep_raw_message(string raw)
    {
        var text = FailureMessages.Describe(raw);

        Assert.Equal(FailureMessages.LoginExpired + "\n" + raw, text);
        Assert.StartsWith("Bilgisayarda Claude girişi düşmüş. `claude auth login` ile yeniden giriş gerekli.", text);
    }

    [Theory]
    [InlineData("Koşu sonuç vermeden bitti (çıkış kodu 1).")]
    [InlineData("Git işlemi başarısız: fatal: not a git repository")]
    [InlineData("")]
    public void Other_errors_are_unchanged(string raw) => Assert.Equal(raw, FailureMessages.Describe(raw));

    [Fact]
    public void Describe_does_not_prefix_twice()
    {
        var once = FailureMessages.Describe("Failed to authenticate");

        Assert.Equal(once, FailureMessages.Describe(once));
    }

    [Fact]
    public void No_changes_message_is_turkish() =>
        Assert.Equal("Geliştirici hiçbir değişiklik yapmadı.", FailureMessages.NoChanges);
}

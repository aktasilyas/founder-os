using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class PairingServiceTests
{
    private const string Token = "gizli-belirtec-0123456789-abcdefghijklmnop";
    private readonly FixedClock _clock = FixedClock.Default();

    private PairingService Create(string code = "123456") => new(_clock, Token, () => code);

    [Fact]
    public void Correct_code_returns_token()
    {
        var service = Create();
        Assert.Equal("123456", service.CurrentCode);
        Assert.Equal(Token, service.Redeem("123456"));
    }

    [Fact]
    public void Code_is_single_use()
    {
        var service = Create();
        Assert.Equal(Token, service.Redeem("123456"));
        Assert.Null(service.Redeem("123456"));
    }

    [Fact]
    public void Code_expires_after_ten_minutes()
    {
        var service = Create();
        _clock.UtcNow = _clock.UtcNow.AddMinutes(10).AddSeconds(1);
        Assert.Null(service.Redeem("123456"));
    }

    [Fact]
    public void Code_is_valid_at_exactly_ten_minutes()
    {
        var service = Create();
        _clock.UtcNow = _clock.UtcNow.AddMinutes(10);
        Assert.Equal(Token, service.Redeem("123456"));
    }

    [Fact]
    public void Five_wrong_attempts_invalidate_the_code_even_for_the_right_one()
    {
        var service = Create();
        for (var i = 0; i < 5; i++)
        {
            Assert.Null(service.Redeem("000000"));
        }
        Assert.Null(service.Redeem("123456"));
    }

    [Fact]
    public void Four_wrong_attempts_leave_the_code_valid()
    {
        var service = Create();
        for (var i = 0; i < 4; i++)
        {
            Assert.Null(service.Redeem("000000"));
        }
        Assert.Equal(Token, service.Redeem("123456"));
    }

    [Fact]
    public void Null_and_empty_codes_are_wrong_attempts()
    {
        var service = Create();
        Assert.Null(service.Redeem(null));
        Assert.Null(service.Redeem(""));
    }

    [Fact]
    public void Default_code_is_six_digits()
    {
        var service = new PairingService(_clock, Token);
        Assert.Matches("^[0-9]{6}$", service.CurrentCode);
    }

    [Fact]
    public async Task Concurrent_redeems_of_the_right_code_succeed_once()
    {
        var service = Create();
        var results = await Task.WhenAll(Enumerable.Range(0, 32).Select(_ => Task.Run(() => service.Redeem("123456"))));
        Assert.Single(results, r => r is not null);
    }
}

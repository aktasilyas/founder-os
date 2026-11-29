using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class SqliteGoalStoreTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;

    private readonly TempDb _db = new();
    private readonly SqliteGoalStore _store;

    public SqliteGoalStoreTests()
    {
        _db.CreateStore();
        _store = new SqliteGoalStore(_db.Path, _db.Clock);
    }

    public void Dispose() => _db.Dispose();

    [Fact]
    public async Task Add_stores_the_goal_with_the_clock_time_in_milliseconds()
    {
        _db.Clock.UtcNow = new DateTimeOffset(2026, 11, 30, 9, 15, 0, 123, TimeSpan.Zero).AddTicks(4567);

        var goal = await _store.AddAsync("İlk müşteriyle görüş", GoalHorizon.Week, Ct);

        Assert.NotNull(goal);
        Assert.Equal("İlk müşteriyle görüş", goal!.Title);
        Assert.Equal(GoalHorizon.Week, goal.Horizon);
        Assert.Equal(new DateTimeOffset(2026, 11, 30, 9, 15, 0, 123, TimeSpan.Zero), goal.CreatedAt);
        Assert.Null(goal.ArchivedAt);
        Assert.Equal(goal, Assert.Single(await _store.ListActiveAsync(Ct)));
    }

    [Fact]
    public async Task List_orders_by_horizon_then_created_at_and_hides_archived()
    {
        var t0 = _db.Clock.UtcNow;
        async Task<Goal> Add(string title, GoalHorizon h, int minutes)
        {
            _db.Clock.UtcNow = t0.AddMinutes(minutes);
            return (await _store.AddAsync(title, h, Ct))!;
        }
        await Add("ç-geç", GoalHorizon.Quarter, 1);
        await Add("ay", GoalHorizon.Month, 2);
        await Add("gün-geç", GoalHorizon.Day, 5);
        var hidden = await Add("arşivlenecek", GoalHorizon.Day, 0);
        await Add("hafta", GoalHorizon.Week, 3);
        await Add("gün-erken", GoalHorizon.Day, 1);
        await Add("ç-erken", GoalHorizon.Quarter, 0);
        await _store.ArchiveAsync(hidden.Id, Ct);

        var titles = (await _store.ListActiveAsync(Ct)).Select(g => g.Title);

        Assert.Equal(["gün-erken", "gün-geç", "hafta", "ay", "ç-erken", "ç-geç"], titles);
    }

    [Fact]
    public async Task Fourth_active_goal_in_a_horizon_is_refused_but_other_horizons_and_archiving_free_room()
    {
        var first = await _store.AddAsync("1", GoalHorizon.Day, Ct);
        await _store.AddAsync("2", GoalHorizon.Day, Ct);
        await _store.AddAsync("3", GoalHorizon.Day, Ct);

        Assert.Null(await _store.AddAsync("4", GoalHorizon.Day, Ct));
        Assert.NotNull(await _store.AddAsync("hafta", GoalHorizon.Week, Ct));

        await _store.ArchiveAsync(first!.Id, Ct);
        Assert.NotNull(await _store.AddAsync("4", GoalHorizon.Day, Ct));
        Assert.Null(await _store.AddAsync("5", GoalHorizon.Day, Ct));
        Assert.Equal(3, (await _store.ListActiveAsync(Ct)).Count(g => g.Horizon == GoalHorizon.Day));
    }

    [Fact]
    public async Task Concurrent_adds_to_one_horizon_never_pass_the_limit()
    {
        var stores = Enumerable.Range(0, 12).Select(_ => new SqliteGoalStore(_db.Path, _db.Clock)).ToList();

        var results = await Task.WhenAll(stores.Select((s, i) => Task.Run(() => s.AddAsync($"hedef {i}", GoalHorizon.Month, Ct))));

        Assert.Equal(Goals.MaxActivePerHorizon, results.Count(r => r is not null));
        Assert.Equal(Goals.MaxActivePerHorizon, (await _store.ListActiveAsync(Ct)).Count);
    }

    [Fact]
    public async Task Archive_sets_archived_at_once_and_second_archive_returns_the_same_goal()
    {
        var goal = await _store.AddAsync("Fiyat sayfası", GoalHorizon.Month, Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddHours(1);

        var archived = await _store.ArchiveAsync(goal!.Id, Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddHours(1);
        var again = await _store.ArchiveAsync(goal.Id, Ct);

        Assert.Equal(goal with { ArchivedAt = goal.CreatedAt.AddHours(1) }, archived);
        Assert.Equal(archived, again);
        Assert.Empty(await _store.ListActiveAsync(Ct));
    }

    [Fact]
    public async Task Archive_of_unknown_goal_returns_null()
    {
        Assert.Null(await _store.ArchiveAsync(Guid.NewGuid(), Ct));
    }
}

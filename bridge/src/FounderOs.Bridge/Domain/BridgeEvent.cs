namespace FounderOs.Bridge.Domain;

public enum EventType { Status, Message, Tool, Gate, Result, Error }

public sealed record BridgeEvent(Guid JobId, long Seq, DateTimeOffset Ts, string Agent, EventType Type, string Text, long GlobalId);

/// <summary>Projenin <see cref="EventType.Message"/> dışındaki son olayı ve işin aşaması (proje listesinde "şu an ne oluyor" satırı).</summary>
public sealed record LastActivity(string Agent, EventType Type, string Text, DateTimeOffset Ts, Stage Stage);

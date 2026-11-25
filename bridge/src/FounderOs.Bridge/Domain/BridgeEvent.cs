namespace FounderOs.Bridge.Domain;

public enum EventType { Status, Message, Tool, Gate, Result, Error }

public sealed record BridgeEvent(Guid JobId, long Seq, DateTimeOffset Ts, string Agent, EventType Type, string Text, long GlobalId);

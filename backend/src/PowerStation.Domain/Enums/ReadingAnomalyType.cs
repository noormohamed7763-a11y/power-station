namespace PowerStation.Domain.Enums;

public enum ReadingAnomalyType : byte
{
    None = 0,
    SharpSpike = 1,
    SuspiciousDrop = 2,
    DuplicateCycleReading = 3
}

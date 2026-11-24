namespace PowerStation.Domain.Enums;

/// <summary>
/// Lower numeric value = higher dispatch priority in SQL ORDER BY Priority ASC.
/// </summary>
public enum SmsPriority : byte
{
    Critical = 1,
    High = 2,
    Normal = 3
}

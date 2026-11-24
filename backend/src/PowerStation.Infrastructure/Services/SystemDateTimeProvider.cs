using PowerStation.Application.Common.Interfaces;

namespace PowerStation.Infrastructure.Services;

public sealed class SystemDateTimeProvider : IDateTimeProvider
{
    public DateTime UtcNow => DateTime.UtcNow;
}

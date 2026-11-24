namespace PowerStation.Application.Common.Interfaces;

public interface IDatabaseHealthChecker
{
    Task<bool> CanConnectAsync(CancellationToken ct = default);
}

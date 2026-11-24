using PowerStation.Domain.Enums;

namespace PowerStation.Application.Common.Interfaces;

public interface ICurrentTenantProvider
{
    long StationId { get; }
    long UserId { get; }
    UserRole Role { get; }
    bool IsAuthenticated { get; }
}

namespace PowerStation.Domain.Common;

public interface ITenantScoped
{
    long StationId { get; }
}

public abstract class TenantEntity : Entity, ITenantScoped
{
    public long StationId { get; protected set; }
}

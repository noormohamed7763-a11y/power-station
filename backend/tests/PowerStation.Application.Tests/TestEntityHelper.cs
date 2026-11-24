using System.Reflection;
using PowerStation.Domain.Common;

namespace PowerStation.Application.Tests;

internal static class TestEntityHelper
{
    public static T WithId<T>(this T entity, long id) where T : Entity
    {
        var prop = typeof(Entity).GetProperty(nameof(Entity.Id), BindingFlags.Public | BindingFlags.Instance)!;
        prop.SetValue(entity, id);
        return entity;
    }
}

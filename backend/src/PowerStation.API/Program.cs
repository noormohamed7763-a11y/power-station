using PowerStation.API;
using PowerStation.Application;
using PowerStation.Infrastructure;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddApplicationServices();
builder.Services.AddTariffStrategies();
builder.Services.AddInfrastructureServices(builder.Configuration);
builder.Services.AddApiServices(builder.Configuration, builder.Environment);

var app = builder.Build();

await app.InitializeDevelopmentDatabaseAsync();
app.UseApiPipeline();

app.Run();

public partial class Program;

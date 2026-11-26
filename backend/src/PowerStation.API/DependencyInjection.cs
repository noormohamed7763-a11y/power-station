using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using System.Text.Json;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using PowerStation.API.Common;
using PowerStation.API.Middleware;
using PowerStation.API.Security;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Infrastructure.Persistence;
using PowerStation.Infrastructure.Security;

namespace PowerStation.API;

public static class DependencyInjection
{
    public const string AuthLoginRateLimitPolicy = "auth-login";
    public const string SyncRateLimitPolicy = "sync-api";
    public const string DefaultCorsPolicy = "PowerStationCors";

    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    public static IServiceCollection AddApiServices(
        this IServiceCollection services,
        IConfiguration configuration,
        IHostEnvironment? environment = null)
    {
        if (environment is not null)
        {
            ProductionSecurityValidator.Validate(configuration, environment.EnvironmentName);
        }

        services.Configure<ForwardedHeadersOptions>(options =>
        {
            options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
            options.KnownIPNetworks.Clear();
            options.KnownProxies.Clear();
        });

        services.AddControllers()
            .ConfigureApiBehaviorOptions(options =>
            {
                options.InvalidModelStateResponseFactory = _ =>
                {
                    var envelope = ApiResponse<object?>.Fail(new ApiError(
                        "VALIDATION_ERROR",
                        "البيانات المدخلة غير صالحة أو ناقصة. يرجى التحقق من الحقول المطلوبة."));

                    return new BadRequestObjectResult(envelope);
                };
            });

        services.AddEndpointsApiExplorer();
        services.AddSwaggerGen(options =>
        {
            options.SwaggerDoc("v1", new OpenApiInfo
            {
                Title = "PowerStation API",
                Version = "v1",
                Description = "واجهة برمجة التطبيقات لنظام إدارة محطات الكهرباء التجارية في اليمن."
            });

            var bearerScheme = new OpenApiSecurityScheme
            {
                Name = "Authorization",
                Type = SecuritySchemeType.Http,
                Scheme = "bearer",
                BearerFormat = "JWT",
                In = ParameterLocation.Header,
                Description = "أدخل رمز الدخول (JWT) فقط بدون كلمة Bearer.",
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = JwtBearerDefaults.AuthenticationScheme
                }
            };

            options.AddSecurityDefinition(JwtBearerDefaults.AuthenticationScheme, bearerScheme);
            options.AddSecurityRequirement(new OpenApiSecurityRequirement
            {
                [bearerScheme] = []
            });
        });

        string[] allowedOrigins = configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? [];
        services.AddCors(options =>
        {
            options.AddPolicy(DefaultCorsPolicy, policy =>
            {
                if (allowedOrigins.Length > 0)
                {
                    policy.WithOrigins(allowedOrigins).AllowAnyHeader().AllowAnyMethod();
                }
                else
                {
                    policy.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod();
                }
            });
        });

        services.AddHttpContextAccessor();
        services.AddScoped<ICurrentTenantProvider, HttpContextTenantProvider>();
        services.AddScoped<GatewayApiKeyAuthFilter>();

        var jwtOptions = configuration.GetSection(JwtOptions.SectionName).Get<JwtOptions>()
            ?? new JwtOptions();

        services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
            .AddJwtBearer(options =>
            {
                options.MapInboundClaims = false;
                options.TokenValidationParameters = new TokenValidationParameters
                {
                    ValidateIssuer = true,
                    ValidIssuer = jwtOptions.Issuer,
                    ValidateAudience = true,
                    ValidAudience = jwtOptions.Audience,
                    ValidateIssuerSigningKey = true,
                    IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtOptions.SigningKey)),
                    ValidateLifetime = true,
                    ClockSkew = TimeSpan.FromSeconds(30),
                    RoleClaimType = ClaimTypes.Role,
                    NameClaimType = JwtTokenService.NameClaimType
                };

                options.Events = new JwtBearerEvents
                {
                    OnTokenValidated = async context =>
                    {
                        string? sub = context.Principal?.FindFirstValue(JwtRegisteredClaimNames.Sub)
                            ?? context.Principal?.FindFirstValue(ClaimTypes.NameIdentifier);

                        if (!long.TryParse(sub, out long userId) || userId <= 0)
                        {
                            context.Fail("Invalid token subject.");
                            return;
                        }

                        string? role = context.Principal?.FindFirstValue(ClaimTypes.Role)
                            ?? context.Principal?.FindFirstValue("role");

                        if (string.Equals(role, JwtTokenService.SuperAdminRoleName, StringComparison.Ordinal))
                        {
                            var platformRepository = context.HttpContext.RequestServices.GetRequiredService<IPlatformRepository>();
                            var admin = await platformRepository.GetAdministratorByIdAsync(userId, context.HttpContext.RequestAborted);
                            if (admin is null || !admin.IsActive)
                            {
                                context.Fail("Platform administrator account is inactive.");
                            }
                            return;
                        }

                        var userRepository = context.HttpContext.RequestServices.GetRequiredService<IUserRepository>();
                        var user = await userRepository.GetByIdAsync(userId, context.HttpContext.RequestAborted);
                        if (user is null || !user.IsActive)
                        {
                            context.Fail("User account is inactive.");
                        }
                    },
                    OnChallenge = async context =>
                    {
                        context.HandleResponse();
                        await WriteEnvelopeAsync(
                            context.Response,
                            StatusCodes.Status401Unauthorized,
                            ApplicationErrorCodes.InvalidCredentials,
                            "يجب تسجيل الدخول أولاً أو انتهت صلاحية الجلسة.");
                    },
                    OnForbidden = async context =>
                    {
                        await WriteEnvelopeAsync(
                            context.Response,
                            StatusCodes.Status403Forbidden,
                            ApplicationErrorCodes.Forbidden,
                            "ليس لديك صلاحية تنفيذ هذا الإجراء.");
                    }
                };
            });

        services.AddAuthorization();

        services.AddRateLimiter(options =>
        {
            options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
            options.OnRejected = async (context, _) =>
            {
                await WriteEnvelopeAsync(
                    context.HttpContext.Response,
                    StatusCodes.Status429TooManyRequests,
                    "RATE_LIMIT_EXCEEDED",
                    "تجاوزت الحد المسموح من الطلبات، يرجى المحاولة بعد قليل.");
            };

            options.AddFixedWindowLimiter(AuthLoginRateLimitPolicy, limiter =>
            {
                limiter.PermitLimit = 20;
                limiter.Window = TimeSpan.FromMinutes(1);
                limiter.QueueLimit = 0;
            });

            options.AddFixedWindowLimiter(SyncRateLimitPolicy, limiter =>
            {
                limiter.PermitLimit = 120;
                limiter.Window = TimeSpan.FromMinutes(1);
                limiter.QueueLimit = 0;
            });
        });

        return services;
    }

    public static WebApplication UseApiPipeline(this WebApplication app)
    {
        app.UseForwardedHeaders();
        app.UseMiddleware<SecurityHeadersMiddleware>();
        app.UseMiddleware<GlobalExceptionMiddleware>();

        if (app.Environment.IsProduction())
        {
            app.UseHsts();
            app.UseHttpsRedirection();
        }

        app.UseStatusCodePages(async statusCodeContext =>
        {
            var response = statusCodeContext.HttpContext.Response;
            if (response.HasStarted || response.ContentLength.GetValueOrDefault() > 0)
            {
                return;
            }

            if (response.StatusCode == StatusCodes.Status404NotFound)
            {
                await WriteEnvelopeAsync(
                    response,
                    StatusCodes.Status404NotFound,
                    ApplicationErrorCodes.NotFound,
                    "المسار المطلوب غير موجود.");
            }
            else if (response.StatusCode == StatusCodes.Status405MethodNotAllowed)
            {
                await WriteEnvelopeAsync(
                    response,
                    StatusCodes.Status405MethodNotAllowed,
                    "METHOD_NOT_ALLOWED",
                    "طريقة الطلب غير مدعومة.");
            }
        });

        if (app.Environment.IsDevelopment())
        {
            app.UseSwagger();
            app.UseSwaggerUI(options =>
            {
                options.SwaggerEndpoint("/swagger/v1/swagger.json", "PowerStation API v1");
                options.RoutePrefix = "swagger";
            });
        }

        app.UseCors(DefaultCorsPolicy);
        app.UseRateLimiter();
        app.UseAuthentication();
        app.UseAuthorization();
        app.MapControllers();

        return app;
    }

    public static async Task InitializeDevelopmentDatabaseAsync(this WebApplication app)
    {
        if (app.Environment.IsDevelopment())
        {
            using var scope = app.Services.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            await db.Database.MigrateAsync();

            var seeder = scope.ServiceProvider.GetRequiredService<DatabaseSeeder>();
            await seeder.SeedDevelopmentAsync();

            app.Logger.LogInformation(
                "PowerStation Development DB ready. Seeded credentials -> SuperAdmin: superadmin / SuperAdmin@1234 | Admin: 777000001 / Admin@1234 | Employee: 777000002 / Emp@1234 | Swagger UI: /swagger");
            return;
        }

        bool autoMigrate = app.Configuration.GetValue<bool>("Database:AutoMigrateOnStartup");
        string? bootstrapUser = app.Configuration["SuperAdmin:Username"];
        string? bootstrapPass = app.Configuration["SuperAdmin:Password"];
        string? bootstrapName = app.Configuration["SuperAdmin:FullName"];

        if (!autoMigrate && (string.IsNullOrWhiteSpace(bootstrapUser) || string.IsNullOrWhiteSpace(bootstrapPass)))
        {
            return;
        }

        using var prodScope = app.Services.CreateScope();
        if (autoMigrate)
        {
            var db = prodScope.ServiceProvider.GetRequiredService<AppDbContext>();
            await db.Database.MigrateAsync();
            app.Logger.LogInformation("PowerStation Production DB migrations applied (Database:AutoMigrateOnStartup=true).");
        }

        if (!string.IsNullOrWhiteSpace(bootstrapUser) && !string.IsNullOrWhiteSpace(bootstrapPass))
        {
            var seeder = prodScope.ServiceProvider.GetRequiredService<DatabaseSeeder>();
            bool created = await seeder.EnsureProductionSuperAdminBootstrapAsync(bootstrapUser, bootstrapPass, bootstrapName);
            if (created)
            {
                app.Logger.LogInformation("Initial SuperAdmin account bootstrapped from environment configuration.");
            }
        }
    }

    private static async Task WriteEnvelopeAsync(
        HttpResponse response,
        int statusCode,
        string code,
        string message)
    {
        if (response.HasStarted)
        {
            return;
        }

        response.StatusCode = statusCode;
        response.ContentType = "application/json; charset=utf-8";
        var envelope = ApiResponse<object?>.Fail(new ApiError(code, message));
        await response.WriteAsync(JsonSerializer.Serialize(envelope, JsonOptions));
    }
}

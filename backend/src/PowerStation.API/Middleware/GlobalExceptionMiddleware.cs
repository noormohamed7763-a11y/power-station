using System.Text.Json;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using PowerStation.API.Common;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Exceptions;

namespace PowerStation.API.Middleware;

public sealed class GlobalExceptionMiddleware
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    private readonly RequestDelegate _next;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly ILogger<GlobalExceptionMiddleware> _logger;

    public GlobalExceptionMiddleware(
        RequestDelegate next,
        IDateTimeProvider dateTimeProvider,
        ILogger<GlobalExceptionMiddleware> logger)
    {
        _next = next;
        _dateTimeProvider = dateTimeProvider;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (DomainException ex)
        {
            await WriteErrorAsync(context, StatusCodes.Status400BadRequest, ex.ErrorCode, ex.Message);
        }
        catch (DbUpdateException ex)
        {
            var (statusCode, code, message) = MapDatabaseException(ex);
            _logger.LogWarning(ex, "Database constraint violation mapped to HTTP {StatusCode} ({Code})", statusCode, code);
            await WriteErrorAsync(context, statusCode, code, message);
        }
        catch (UnauthorizedAccessException)
        {
            await WriteErrorAsync(
                context,
                StatusCodes.Status401Unauthorized,
                ApplicationErrorCodes.InvalidCredentials,
                "يجب تسجيل الدخول أولاً أو انتهت صلاحية الجلسة.");
        }
        catch (KeyNotFoundException)
        {
            await WriteErrorAsync(
                context,
                StatusCodes.Status404NotFound,
                ApplicationErrorCodes.NotFound,
                "العنصر المطلوب غير موجود.");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unhandled exception while processing {Method} {Path}",
                context.Request.Method,
                context.Request.Path);

            await WriteErrorAsync(
                context,
                StatusCodes.Status500InternalServerError,
                "INTERNAL_SERVER_ERROR",
                "حدث خطأ غير متوقع في الخادم. يرجى المحاولة لاحقاً.");
        }
    }

    private static (int StatusCode, string Code, string Message) MapDatabaseException(DbUpdateException ex)
    {
        if (ex.InnerException is SqlException sqlEx)
        {
            return sqlEx.Number switch
            {
                2601 or 2627 => (
                    StatusCodes.Status409Conflict,
                    ApplicationErrorCodes.DuplicateEntry,
                    "توجد بيانات مكررة مسجلة مسبقاً (مثل رقم الهاتف أو رقم العداد أو رقم السند)."),
                547 => (
                    StatusCodes.Status400BadRequest,
                    "INVALID_REFERENCE",
                    "البيانات المرتبطة غير صالحة أو غير موجودة."),
                _ => (
                    StatusCodes.Status400BadRequest,
                    "DATABASE_UPDATE_ERROR",
                    "تعذر حفظ التغييرات في قاعدة البيانات.")
            };
        }

        return (
            StatusCodes.Status400BadRequest,
            "DATABASE_UPDATE_ERROR",
            "تعذر حفظ التغييرات في قاعدة البيانات.");
    }

    private async Task WriteErrorAsync(
        HttpContext context,
        int statusCode,
        string code,
        string message)
    {
        if (context.Response.HasStarted)
        {
            return;
        }

        context.Response.StatusCode = statusCode;
        context.Response.ContentType = "application/json; charset=utf-8";

        var envelope = ApiResponse<object?>.Fail(new ApiError(code, message), _dateTimeProvider.UtcNow);
        await context.Response.WriteAsync(JsonSerializer.Serialize(envelope, JsonOptions));
    }
}

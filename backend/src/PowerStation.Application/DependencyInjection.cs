using Microsoft.Extensions.DependencyInjection;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Auth;
using PowerStation.Application.Features.Billing;
using PowerStation.Application.Features.Custody;
using PowerStation.Application.Features.Sms;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Application.Features.Subscribers.Import;
using PowerStation.Application.Features.SuperAdmin;
using PowerStation.Application.Features.Sync;
using PowerStation.Application.Tariffs;

namespace PowerStation.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddTariffStrategies(this IServiceCollection services)
    {
        services.AddSingleton<ITariffCalculator, StandardUnifiedKwhCalculator>();
        services.AddSingleton<ITariffCalculator, FixedFlatRateCalculator>();
        services.AddSingleton<ITariffCalculator, CustomKwhRateCalculator>();
        services.AddSingleton<ITariffCalculator, ExemptOrSubsidizedCalculator>();
        services.AddSingleton<ITariffCalculatorResolver, TariffCalculatorResolver>();

        return services;
    }

    public static IServiceCollection AddApplicationServices(this IServiceCollection services)
    {
        // Billing, Anomaly Detection & SMS Templates
        services.AddSingleton<ConsumptionAnomalyDetector>();
        services.AddSingleton<SmsTemplateBuilder>();

        // Auth
        services.AddScoped<LoginHandler>();
        services.AddScoped<RefreshTokenHandler>();

        // Sync
        services.AddScoped<SyncPushHandler>();
        services.AddScoped<SyncPullHandler>();

        // Custody
        services.AddScoped<RequestPaymentCancellationHandler>();
        services.AddScoped<ApprovePaymentCancellationHandler>();
        services.AddScoped<SettleEmployeeCustodyHandler>();

        // Subscribers & Bulk Import
        services.AddScoped<CreateSubscriberHandler>();
        services.AddScoped<AddExtraFeeHandler>();
        services.AddScoped<GetSubscriberLedgerHandler>();
        services.AddScoped<UpdateSubscriberPhoneHandler>();
        services.AddScoped<ReplaceSubscriberMeterHandler>();
        services.AddScoped<PreviewSubscriberImportHandler>();
        services.AddScoped<CommitSubscriberImportHandler>();

        // SMS Outbox & Gateway
        services.AddScoped<ClaimSmsBatchHandler>();
        services.AddScoped<AcknowledgeSmsResultHandler>();
        services.AddScoped<RotateSmsGatewayKeyHandler>();
        services.AddScoped<EnqueueDisconnectionWarningsHandler>();
        services.AddScoped<ManageSmsOutboxHandler>();

        // Admin
        services.AddScoped<CreateEmployeeHandler>();
        services.AddScoped<ToggleEmployeeStatusHandler>();
        services.AddScoped<UpdateStationSettingsHandler>();
        services.AddScoped<ManageSubscriptionPlanHandler>();
        services.AddScoped<ManageBillingCycleHandler>();
        services.AddScoped<GetAdminDashboardHandler>();

        // SuperAdmin (Platform Provisioning & Licensing)
        services.AddScoped<SuperAdminLoginHandler>();
        services.AddScoped<ProvisionStationHandler>();
        services.AddScoped<ListStationsOverviewHandler>();
        services.AddScoped<UpdateStationLicenseHandler>();
        services.AddScoped<ToggleStationStatusHandler>();

        return services;
    }
}

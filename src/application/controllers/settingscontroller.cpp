#include "settingscontroller.h"
#include "core/utils/appsettings.h"

#include <cmath>

namespace {
double clampPercentage(double value)
{
    if (value < 0.0) return 0.0;
    if (value > 100.0) return 100.0;
    return value;
}

double round2(double value)
{
    return std::round(value * 100.0) / 100.0;
}
}

SettingsController::SettingsController(QObject *parent)
    : QObject{parent},
    m_settingsRepository(new SettingsRepositoryImpl(this))
{
    connect(m_settingsRepository, &SettingsRepositoryImpl::platformSettingsLoaded,
            this, [this](double bookingFee, double platformPercentage) {
        // Single source of truth: everything downstream (checkout, admin
        // display) reads the settings from AppSettings, never from the network.
        applyPlatformSettings(bookingFee, platformPercentage);
        emit platformSettingsLoaded(bookingFee, platformPercentage);
    });

    connect(m_settingsRepository, &SettingsRepositoryImpl::platformSettingsUpdated,
            this, [this](double bookingFee, double platformPercentage) {
        applyPlatformSettings(bookingFee, platformPercentage);
        emit platformSettingsUpdated(bookingFee, platformPercentage);
    });

    connect(m_settingsRepository, &SettingsRepositoryImpl::settingsError,
            this, &SettingsController::settingsError);
}

void SettingsController::applyPlatformSettings(double bookingFee, double platformPercentage)
{
    const double platform = round2(clampPercentage(platformPercentage));
    const double partnerShare = round2((100.0 - platform) / 2.0);

    AppSettings::instance().setBookingFee(bookingFee);
    AppSettings::instance().setPlatformPercentage(platform);
    AppSettings::instance().setLandlordPercentage(partnerShare);
    AppSettings::instance().setAgentPercentage(partnerShare);
}

void SettingsController::fetchPlatformSettings()
{
    m_settingsRepository->fetchPlatformSettings();
}

void SettingsController::updatePlatformSettings(double bookingFee, double platformPercentage)
{
    m_settingsRepository->updatePlatformSettings(bookingFee, clampPercentage(platformPercentage));
}

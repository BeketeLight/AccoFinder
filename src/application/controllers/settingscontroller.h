#ifndef SETTINGSCONTROLLER_H
#define SETTINGSCONTROLLER_H

#include <QObject>
#include "repositories/impl/settingsrepositoryimpl.h"

class SettingsController : public QObject
{
    Q_OBJECT
public:
    explicit SettingsController(QObject *parent = nullptr);

    // Fetches the admin-controlled platform settings from the API and caches
    // the booking fee and revenue split in AppSettings so the booking screen
    // reads them locally. Called once at startup and available on demand.
    Q_INVOKABLE void fetchPlatformSettings();

    // Only the platform share is editable; the landlord and agent shares are
    // derived from it as the equal remainder.
    Q_INVOKABLE void updatePlatformSettings(double bookingFee, double platformPercentage);

signals:
    void platformSettingsLoaded(double bookingFee, double platformPercentage);
    void platformSettingsUpdated(double bookingFee, double platformPercentage);
    void settingsError(const QString& error);

private:
    void applyPlatformSettings(double bookingFee, double platformPercentage);

    SettingsRepositoryImpl* m_settingsRepository;
};

#endif // SETTINGSCONTROLLER_H

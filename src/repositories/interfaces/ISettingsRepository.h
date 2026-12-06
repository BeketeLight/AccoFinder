#ifndef ISETTINGSREPOSITORY_H
#define ISETTINGSREPOSITORY_H

#include <QObject>

class ISettingsRepository : public QObject
{
    Q_OBJECT
public:
    explicit ISettingsRepository(QObject *parent = nullptr)
        : QObject(parent) {}

    virtual void fetchPlatformSettings() = 0;

    // `platformPercentage` is the only split value the admin edits; the API
    // derives the landlord/agent shares from it.
    virtual void updatePlatformSettings(double bookingFee, double platformPercentage) = 0;

    virtual ~ISettingsRepository() {}
};

#endif // ISETTINGSREPOSITORY_H

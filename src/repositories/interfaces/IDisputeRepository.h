#ifndef IDISPUTEREPOSITORY_H
#define IDISPUTEREPOSITORY_H

#include <QObject>
#include <QVariantList>
#include "application/dto/disputedto.h"

class IDisputeRepository : public QObject
{
    Q_OBJECT
public:
    explicit IDisputeRepository(QObject *parent = nullptr)
        : QObject(parent) {}

    virtual void raiseDispute(const QString &bookingId, const QString &issue,
                              const QVariantList &evidence = QVariantList()) = 0;
    virtual void respondToDispute(const QString &disputeId, const QString &type,
                                  const QString &note, double amount,
                                  const QVariantList &evidence) = 0;
    virtual void resolveDispute(const QString &disputeId, const QString &status,
                                const QString &resolutionType = QString(),
                                double resolutionAmount = 0.0,
                                const QString &resolutionNotes = QString(),
                                bool releaseFunds = true) = 0;
    virtual void getDisputes() = 0;

    virtual ~IDisputeRepository() {}

signals:
    // Values, not raw pointers: receivers must never share object ownership.
    void disputeRaised(const DisputeDto &dispute);
    void disputeResponded(const DisputeDto &dispute);
    void disputeResolved(const DisputeDto &dispute);
    void disputesLoaded(const QList<DisputeDto> &disputes);

    // `operation` is "list", "raise", "respond" or "resolve" so the view model
    // can clear only the loading state that actually failed.
    void disputeError(const QString &error, const QString &operation);
};

#endif // IDISPUTEREPOSITORY_H

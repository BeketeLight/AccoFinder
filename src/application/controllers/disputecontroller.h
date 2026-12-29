#ifndef DISPUTECONTROLLER_H
#define DISPUTECONTROLLER_H

#include <QList>
#include <QObject>
#include <QVariantList>

#include "application/dto/disputedto.h"
#include "repositories/impl/disputerepositoryimpl.h"

class DisputeController : public QObject
{
    Q_OBJECT
public:
    explicit DisputeController(QObject *parent = nullptr);

    Q_INVOKABLE void raiseDispute(const QString &bookingId, const QString &issue,
                                  const QVariantList &evidence = QVariantList());
    Q_INVOKABLE void respondToDispute(const QString &disputeId, const QString &type,
                                      const QString &note, double amount,
                                      const QVariantList &evidence);
    Q_INVOKABLE void resolveDispute(const QString &disputeId, const QString &status,
                                    const QString &resolutionType = QString(),
                                    double resolutionAmount = 0.0,
                                    const QString &resolutionNotes = QString(),
                                    bool releaseFunds = true);
    Q_INVOKABLE void getDisputes();

private:
    DisputeRepositoryImpl *m_disputeRepository = nullptr;

signals:
    void disputeRaised(const DisputeDto &dispute);
    void disputeResponded(const DisputeDto &dispute);
    void disputeResolved(const DisputeDto &dispute);
    void disputesLoaded(const QList<DisputeDto> &disputes);
    void disputeError(const QString &error, const QString &operation);
};

#endif // DISPUTECONTROLLER_H

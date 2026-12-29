#include "disputecontroller.h"

DisputeController::DisputeController(QObject *parent)
    : QObject(parent),
      m_disputeRepository(new DisputeRepositoryImpl(this))
{
    connect(m_disputeRepository, &DisputeRepositoryImpl::disputesLoaded,
            this, &DisputeController::disputesLoaded);
    connect(m_disputeRepository, &DisputeRepositoryImpl::disputeRaised,
            this, &DisputeController::disputeRaised);
    connect(m_disputeRepository, &DisputeRepositoryImpl::disputeResponded,
            this, &DisputeController::disputeResponded);
    connect(m_disputeRepository, &DisputeRepositoryImpl::disputeResolved,
            this, &DisputeController::disputeResolved);
    connect(m_disputeRepository, &DisputeRepositoryImpl::disputeError,
            this, &DisputeController::disputeError);
}

void DisputeController::raiseDispute(const QString &bookingId, const QString &issue,
                                     const QVariantList &evidence)
{
    m_disputeRepository->raiseDispute(bookingId, issue, evidence);
}

void DisputeController::respondToDispute(const QString &disputeId, const QString &type,
                                         const QString &note, double amount,
                                         const QVariantList &evidence)
{
    m_disputeRepository->respondToDispute(disputeId, type, note, amount, evidence);
}

void DisputeController::resolveDispute(const QString &disputeId, const QString &status,
                                       const QString &resolutionType,
                                       double resolutionAmount,
                                       const QString &resolutionNotes,
                                       bool releaseFunds)
{
    m_disputeRepository->resolveDispute(disputeId, status, resolutionType,
                                        resolutionAmount, resolutionNotes,
                                        releaseFunds);
}

void DisputeController::getDisputes()
{
    m_disputeRepository->getDisputes();
}

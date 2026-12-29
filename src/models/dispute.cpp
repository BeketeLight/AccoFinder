#include "dispute.h"

Dispute::Dispute()
    : QObject(nullptr)
    , m_status(DisputeStatus::Open)
{
}

Dispute::Dispute(const QString &id,
                 const QString &bookingId,
                 const QString &issue,
                 const DisputeStatus &status,
                 QObject *parent)
    : QObject(parent)
    , m_id(id)
    , m_bookingId(bookingId)
    , m_issue(issue)
    , m_status(status)
{
}

QString Dispute::getId() const
{
    return m_id;
}

void Dispute::setId(const QString &id)
{
    m_id = id;

}

QString Dispute::getBookingId() const
{
    return m_bookingId;
}

void Dispute::setBookingId(const QString &bookingId)
{
    m_bookingId = bookingId;

}


QString Dispute::getIssue() const
{
    return m_issue;
}

void Dispute::setIssue(const QString &issue)
{
    m_issue = issue;
}

DisputeStatus Dispute::getStatus() const
{
    return m_status;
}

void Dispute::setStatus(DisputeStatus status)
{
    m_status = status;
    if (getStatus() == DisputeStatus::Resolved)
    {
        emit disputeResolved();
    }
}

QVariantMap Dispute::getDetails() const
{
    return m_details;
}

void Dispute::setDetails(const QVariantMap &details)
{
    m_details = details;
}

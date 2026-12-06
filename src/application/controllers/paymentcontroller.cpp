#include "paymentcontroller.h"
#include <QJsonObject>
#include <QUuid>
#include <memory>

PaymentController::PaymentController(QObject *parent)
    : QObject(parent),
      m_paymentRepo(new PaymentGatewayImpl()),
      m_listModel(new PaymentsListModel(this))
{
    // Connect repository signals to controller signals
    connect(m_paymentRepo, &PaymentGatewayImpl::paymentCreated, this, [this](Payment* payment) {
        setLoading(false);
        if (payment) appendPaymentToList(payment);
        emit paymentCreated(payment);
    });

    connect(m_paymentRepo, &PaymentGatewayImpl::paymentLoaded, this, [this](Payment* payment) {
        setLoading(false);
        if (payment) appendPaymentToList(payment);
        emit paymentLoaded(payment);
    });

    connect(m_paymentRepo, &PaymentGatewayImpl::paymentCancelled, this, [this](Payment* payment) {
        setLoading(false);
        emit paymentCancelled(payment);
    });

    connect(m_paymentRepo, &PaymentGatewayImpl::paymentError, this, [this](const QString& error) {
        setLoading(false);
        emit paymentError(error);
        emit paymentActionFailed(error);
    });

    connect(m_paymentRepo, &PaymentGatewayImpl::operatorsLoaded,
            this, [this](const QVariantList& operators) {
                setLoading(false);
                m_operatorsCache = operators;
                emit operatorsLoaded(operators);
            });
    connect(m_paymentRepo, &PaymentGatewayImpl::operatorsError,
            this, [this](const QString& err) {
                setLoading(false);
                emit operatorsError(err);
            });
    connect(m_paymentRepo, &PaymentGatewayImpl::paymentVerified,
            this, [this](Payment* payment) {
                if (payment) appendPaymentToList(payment);
                emit paymentVerified(payment);
            });
    connect(m_paymentRepo, &PaymentGatewayImpl::paymentVerificationPending,
            this, [this](Payment* payment) {
                if (payment) appendPaymentToList(payment);
                emit paymentVerificationPending(payment);
            });

    connect(m_paymentRepo, &PaymentGatewayImpl::commissionSettled,
            this, [this](const QJsonObject& data) {
                setLoading(false);
                emit commissionSettled(data.toVariantMap());
            });
    connect(m_paymentRepo, &PaymentGatewayImpl::payoutReleased,
            this, [this](const QJsonObject& data) {
                setLoading(false);
                emit payoutReleased(data.toVariantMap());
            });
    connect(m_paymentRepo, &PaymentGatewayImpl::paymentRefunded,
            this, [this](const QJsonObject& data) {
                setLoading(false);
                emit paymentRefunded(data.toVariantMap());
            });
    connect(m_paymentRepo, &PaymentGatewayImpl::paymentsFetched,
            this, [this](const QVariantList& payments) {
                setLoading(false);

                QVector<QVariantMap> rows;
                rows.reserve(payments.size());
                for (const QVariant& entry : payments) {
                    const PaymentDto dto = PaymentDto::fromJson(
                        QJsonObject::fromVariantMap(entry.toMap()));
                    const std::unique_ptr<Payment> payment(dto.toDomainModel());
                    if (payment)
                        rows.append(paymentRow(payment.get()));
                }

                m_listModel->setRows(rows);
                emit paymentCountChanged(m_listModel->size());
            });
}

void PaymentController::createPayment(const QString& bookingId,
                                      double amount,
                                      const QString& method,
                                      const QString& operatorRefId ,
                                      const QString& phoneNumber )
{
    if (bookingId.isEmpty() || amount <= 0) {
        emit paymentError("Invalid booking ID or amount.");
        return;
    }

    setLoading(true);
    
    // Initiating payment through the gateway
    m_paymentRepo->createPayment(
        bookingId,
        amount,
        method,
        operatorRefId,
        phoneNumber
    );
}

void PaymentController::getPaymentById(const QString &id)
{
    if (id.isEmpty()) {
        emit paymentError("Payment ID is required.");
        return;
    }
    setLoading(true);
    m_paymentRepo->getPaymentById(id);
}

void PaymentController::refundPayment(Payment *payment)
{
    if (!payment) {
        emit paymentError("Payment object is required for refund.");
        return;
    }
    setLoading(true);

    // A refund is its own operation: cancelling here used to flip a settled
    // payment to Failed and return the booking to the market.
    m_paymentRepo->refundPayment(
        payment->getId(),
        payment->getBookingId(),
        payment->getTransactionalRef(),
        QStringLiteral("Refund requested"));
}

void PaymentController::cancelPayment(const QString& id,
                                       const QString& bookingId,
                                       double amount,
                                       const QString& method,
                                       const QString& status,
                                       const QString& transactionRef)
{
    if (id.isEmpty() && bookingId.isEmpty() && transactionRef.isEmpty()) {
        emit paymentError("Payment identifier is required.");
        return;
    }
    setLoading(true);

    PaymentStatus pStatus = PaymentStatus::Failed;
    if (status.compare("Success", Qt::CaseInsensitive) == 0) {
        pStatus = PaymentStatus::Success;
    } else if (status.compare("Initiated", Qt::CaseInsensitive) == 0 ||
               status.compare("Pending", Qt::CaseInsensitive) == 0) {
        pStatus = PaymentStatus::Initiated;
    } else if (status.compare("Failed", Qt::CaseInsensitive) == 0) {
        pStatus = PaymentStatus::Failed;
    }

    m_paymentRepo->cancelPayment(
        id,
        bookingId,
        amount,
        method,
        pStatus,
        transactionRef,
        QString(),
        QDateTime()
    );
}

void PaymentController::getAllPayments()
{
    setLoading(true);
    m_paymentRepo->getAllPayments();
}

void PaymentController::getPaymentStatus(const QString &id)
{
    if (id.isEmpty()) return;
    setLoading(true);
    
    // Refreshing payment data to get current status
    m_paymentRepo->getPaymentById(id);
}

void PaymentController::refreshForUser(const QString& userId)
{
    Q_UNUSED(userId);
    // The history list comes from the paginated collection endpoint. The
    // per-user endpoint only ever returns the single latest payment, which
    // left the history screen with one row.
    getAllPayments();
}

void PaymentController::refreshForBooking(const QString& bookingId)
{
    if (bookingId.isEmpty()) {
        emit paymentError("Booking ID is required.");
        return;
    }
    setLoading(true);
    m_paymentRepo->getPaymentByBooking(bookingId);
}

QVariantMap PaymentController::paymentRow(Payment* payment) const
{
    QVariantMap row;
    if (!payment)
        return row;

    row["paymentId"]     = payment->getId();
    row["id"]            = payment->getId();
    row["bookingId"]     = payment->getBookingId();
    row["amount"]        = payment->getAmount();
    row["method"]        = payment->getMethod();
    row["status"]        = payment->statusInt();
    row["statusText"]    = QString::number(payment->statusInt());
    row["transactionRef"] = payment->getTransactionalRef();
    row["payoutStatus"]  = payment->getPayoutStatus();
    row["payoutDate"]    = payment->getPayoutDate();
    row["paidAt"]        = payment->getPaidAt();
    row["bookingConfirmed"]     = payment->isBookingConfirmed();
    row["bookingOutcomeReason"] = payment->getBookingOutcomeReason();
    return row;
}

void PaymentController::appendPaymentToList(Payment* payment)
{
    if (!payment) return;

    const QVariantMap row = paymentRow(payment);

    // Deduplicate by paymentId: replace if present, append otherwise
    QVector<QVariantMap> rows;
    bool replaced = false;
    for (int i = 0; i < m_listModel->size(); i++) {
        QVariantMap existing = m_listModel->at(i);
        if (existing.value("paymentId").toString() == payment->getId()) {
            rows.append(row);
            replaced = true;
        } else {
            rows.append(existing);
        }
    }
    if (!replaced)
        rows.append(row);

    m_listModel->setRows(rows);
    emit paymentCountChanged(m_listModel->size());
}

void PaymentController::clearList()
{
    m_listModel->clear();
    emit paymentCountChanged(0);
}

void PaymentController::setLoading(bool loading)
{
    if (m_isLoading == loading) return;
    m_isLoading = loading;
    emit isLoadingChanged(m_isLoading);
}
void PaymentController::fetchOperators()
{
    if (!m_operatorsCache.isEmpty()) {
        emit operatorsLoaded(m_operatorsCache);
        return;
    }
    setLoading(true);
    m_paymentRepo->fetchOperators();
}

void PaymentController::verifyPayment(const QString& chargeId)
{
    if (chargeId.isEmpty()) {
        emit paymentError("Charge ID is required for verification.");
        return;
    }
    // No setLoading here — this runs every 4s and would flash the spinner.
    m_paymentRepo->verifyPayment(chargeId);
}

void PaymentController::settleCommission(const QString& paymentId,
                                         const QString& bookingId,
                                         const QString& agentId,
                                         const QString& agentName)
{
    if (paymentId.isEmpty() && bookingId.isEmpty()
        && agentId.isEmpty() && agentName.isEmpty()) {
        emit paymentActionFailed("A payment, booking, agent id, or agent name is required.");
        return;
    }
    setLoading(true);
    m_paymentRepo->settleCommission(paymentId, bookingId, agentId, agentName);
}

void PaymentController::releasePayout(const QString& paymentId,
                                      const QString& bookingId,
                                      const QString& landlordId,
                                      const QString& landlord)
{
    if (paymentId.isEmpty() && bookingId.isEmpty()
        && landlordId.isEmpty() && landlord.isEmpty()) {
        emit paymentActionFailed("A payment, booking, landlord id, or landlord name is required.");
        return;
    }
    setLoading(true);
    m_paymentRepo->releasePayout(paymentId, bookingId, landlordId, landlord);
}

void PaymentController::refundPayment(const QString& paymentId,
                                      const QString& bookingId,
                                      const QString& transactionRef,
                                      const QString& reason)
{
    if (paymentId.isEmpty() && bookingId.isEmpty() && transactionRef.isEmpty()) {
        emit paymentActionFailed("A payment, booking, or transaction reference is required.");
        return;
    }
    setLoading(true);
    m_paymentRepo->refundPayment(paymentId, bookingId, transactionRef, reason);
}

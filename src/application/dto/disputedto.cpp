#include "disputedto.h"

#include <QJsonArray>
#include <QJsonValue>
#include <QVariantList>

#include <initializer_list>
#include <utility>

namespace {
QString stringOrId(const QJsonValue &value)
{
    if (value.isObject()) {
        const QJsonObject object = value.toObject();
        const QString id = object.value(QStringLiteral("_id")).toString();
        if (!id.isEmpty())
            return id;
        return object.value(QStringLiteral("id")).toString();
    }
    return value.toString();
}

QString firstString(const QJsonObject &json, std::initializer_list<const char *> keys)
{
    for (const char *key : keys) {
        const QString value = json.value(QString::fromLatin1(key)).toString().trimmed();
        if (!value.isEmpty())
            return value;
    }
    return QString();
}

QString personName(const QJsonObject &json)
{
    const QString direct = firstString(json, { "name", "fullName", "username" });
    if (!direct.isEmpty())
        return direct;
    const QString first = firstString(json, { "firstName", "first_name" });
    const QString last = firstString(json, { "secondName", "lastName", "last_name" });
    return (first + QLatin1Char(' ') + last).trimmed();
}

void mergeNonEmpty(QVariantMap &target, const QString &key, const QString &value)
{
    if (!value.isEmpty() && target.value(key).toString().isEmpty())
        target.insert(key, value);
}

DisputeStatus statusFromString(const QString &rawStatus)
{
    const QString status = rawStatus.trimmed().toLower();
    if (status == QStringLiteral("resolved"))
        return DisputeStatus::Resolved;
    if (status == QStringLiteral("rejected"))
        return DisputeStatus::Rejected;
    return DisputeStatus::Open;
}
} // namespace

DisputeDto::DisputeDto() = default;

DisputeDto::DisputeDto(const QString &id,
                       const QString &bookingId,
                       const QString &issue,
                       DisputeStatus status)
    : m_id(id),
      m_bookingId(bookingId),
      m_issue(issue),
      m_status(status)
{
}

DisputeDto DisputeDto::fromJson(const QJsonObject &json)
{
    DisputeDto dto;

    dto.m_id = stringOrId(json.value(QStringLiteral("_id")));
    if (dto.m_id.isEmpty())
        dto.m_id = stringOrId(json.value(QStringLiteral("id")));

    // The API populates bookingId as an object on list/detail responses and as
    // a bare id on create/update responses. Accept both, and keep any populated
    // booking fields for the reconciliation view.
    const QJsonValue bookingValue = json.value(QStringLiteral("bookingId"));
    dto.m_bookingId = stringOrId(bookingValue);
    if (bookingValue.isObject()) {
        const QJsonObject booking = bookingValue.toObject();
        mergeNonEmpty(dto.m_details, QStringLiteral("bookingStatus"),
                      firstString(booking, { "status", "bookingStatus" }));
        mergeNonEmpty(dto.m_details, QStringLiteral("bookingDate"),
                      firstString(booking, { "bookingDate", "createdAt", "date" }));
        if (booking.value(QStringLiteral("amount")).isDouble()
            || booking.value(QStringLiteral("amount")).isString()) {
            dto.m_details.insert(QStringLiteral("bookingAmount"),
                                 booking.value(QStringLiteral("amount")).toVariant());
        }
        mergeNonEmpty(dto.m_details, QStringLiteral("roomId"),
                      stringOrId(booking.value(QStringLiteral("roomId"))));
        mergeNonEmpty(dto.m_details, QStringLiteral("propertyId"),
                      stringOrId(booking.value(QStringLiteral("propertyId"))));
        mergeNonEmpty(dto.m_details, QStringLiteral("clientId"),
                      stringOrId(booking.value(QStringLiteral("clientId"))));
        const QJsonObject room = booking.value(QStringLiteral("roomId")).toObject();
        if (!room.isEmpty())
            mergeNonEmpty(dto.m_details, QStringLiteral("roomType"),
                          firstString(room, { "type", "roomType" }));
        const QJsonObject property = booking.value(QStringLiteral("propertyId")).toObject();
        if (!property.isEmpty()) {
            mergeNonEmpty(dto.m_details, QStringLiteral("propertyTitle"),
                          firstString(property, { "title", "name", "houseName" }));
            mergeNonEmpty(dto.m_details, QStringLiteral("propertyLocation"),
                          firstString(property, { "location", "district", "village" }));
        }
    }

    dto.m_issue = json.value(QStringLiteral("issue")).toString();
    if (dto.m_issue.isEmpty())
        dto.m_issue = json.value(QStringLiteral("description")).toString();

    dto.m_status = statusFromString(json.value(QStringLiteral("status")).toString());

    // Timestamps and resolution notes are optional on older API responses.
    mergeNonEmpty(dto.m_details, QStringLiteral("createdAt"),
                  firstString(json, { "createdAt", "opened", "openedAt" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("updatedAt"),
                  firstString(json, { "updatedAt", "resolvedAt", "closedAt" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("resolutionNote"),
                  firstString(json, { "resolutionNotes", "resolutionNote",
                                      "resolution", "resolutionReason", "note" }));

    // Client / raised-by details used by both the card and the reconciliation
    // summary. Accept a populated object or flat top-level fields.
    for (const char *key : { "clientId", "raisedBy", "client", "user" }) {
        const QJsonObject person = json.value(QString::fromLatin1(key)).toObject();
        if (person.isEmpty())
            continue;
        mergeNonEmpty(dto.m_details, QStringLiteral("clientId"), stringOrId(json.value(QString::fromLatin1(key))));
        mergeNonEmpty(dto.m_details, QStringLiteral("clientName"), personName(person));
        mergeNonEmpty(dto.m_details, QStringLiteral("clientEmail"),
                      firstString(person, { "email" }));
        mergeNonEmpty(dto.m_details, QStringLiteral("clientPhone"),
                      firstString(person, { "phone", "phoneNumber" }));
    }
    mergeNonEmpty(dto.m_details, QStringLiteral("clientName"),
                  firstString(json, { "clientName", "raisedByName" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("clientEmail"),
                  firstString(json, { "clientEmail", "raisedByEmail" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("clientPhone"),
                  firstString(json, { "clientPhone", "raisedByPhone" }));

    const QJsonValue propertyValue = json.value(QStringLiteral("property"));
    if (propertyValue.isObject()) {
        const QJsonObject property = propertyValue.toObject();
        mergeNonEmpty(dto.m_details, QStringLiteral("propertyId"), stringOrId(propertyValue));
        mergeNonEmpty(dto.m_details, QStringLiteral("propertyTitle"),
                      firstString(property, { "title", "name", "houseName" }));
        mergeNonEmpty(dto.m_details, QStringLiteral("propertyLocation"),
                      firstString(property, { "location", "district", "village" }));
    }
    mergeNonEmpty(dto.m_details, QStringLiteral("propertyTitle"),
                  firstString(json, { "propertyTitle", "propertyName", "houseName" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("propertyLocation"),
                  firstString(json, { "propertyLocation", "location" }));

    // Dispute workflow fields: response SLA, evidence, responses, fund hold and
    // platform decision. Stored in m_details so QML gets them through the
    // existing `details` role with no model role changes.
    mergeNonEmpty(dto.m_details, QStringLiteral("raisedByRole"),
                  firstString(json, { "raisedByRole" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("responseDeadline"),
                  firstString(json, { "responseDeadline" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("resolvedAt"),
                  firstString(json, { "resolvedAt" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("resolutionType"),
                  firstString(json, { "resolutionType" }));
    mergeNonEmpty(dto.m_details, QStringLiteral("fundsAction"),
                  firstString(json, { "fundsAction" }));
    dto.m_details.insert(QStringLiteral("responseTimedOut"),
                         json.value(QStringLiteral("responseTimedOut")).toBool());
    dto.m_details.insert(QStringLiteral("fundsHeld"),
                         json.value(QStringLiteral("fundsHeld")).toBool());
    dto.m_details.insert(QStringLiteral("manualRefundRequired"),
                         json.value(QStringLiteral("manualRefundRequired")).toBool());
    if (json.value(QStringLiteral("resolutionAmount")).isDouble()
        || json.value(QStringLiteral("resolutionAmount")).isString()) {
        dto.m_details.insert(QStringLiteral("resolutionAmount"),
                             json.value(QStringLiteral("resolutionAmount")).toVariant());
    }

    QVariantList evidence;
    for (const QJsonValue &value : json.value(QStringLiteral("evidence")).toArray()) {
        if (value.isString()) {
            const QString url = value.toString().trimmed();
            if (!url.isEmpty())
                evidence.append(QVariantMap{ { QStringLiteral("url"), url } });
        } else if (value.isObject()) {
            const QJsonObject entry = value.toObject();
            const QString url = firstString(entry, { "url", "link" });
            if (url.isEmpty())
                continue;
            QVariantMap item;
            item.insert(QStringLiteral("url"), url);
            mergeNonEmpty(item, QStringLiteral("caption"),
                          firstString(entry, { "caption", "description" }));
            mergeNonEmpty(item, QStringLiteral("createdAt"),
                          firstString(entry, { "createdAt" }));
            evidence.append(item);
        }
    }
    dto.m_details.insert(QStringLiteral("evidence"), evidence);

    QVariantList responses;
    for (const QJsonValue &value : json.value(QStringLiteral("responses")).toArray()) {
        if (!value.isObject())
            continue;
        const QJsonObject entry = value.toObject();
        QVariantMap item;
        item.insert(QStringLiteral("type"), firstString(entry, { "type" }));
        item.insert(QStringLiteral("note"), firstString(entry, { "note" }));
        item.insert(QStringLiteral("responderRole"),
                    firstString(entry, { "responderRole", "role" }));
        item.insert(QStringLiteral("createdAt"), firstString(entry, { "createdAt" }));
        if (entry.value(QStringLiteral("amount")).isDouble()
            || entry.value(QStringLiteral("amount")).isString()) {
            item.insert(QStringLiteral("amount"),
                        entry.value(QStringLiteral("amount")).toVariant());
        }

        QVariantList urls;
        for (const QJsonValue &ev : entry.value(QStringLiteral("evidence")).toArray()) {
            const QString url = ev.isString()
                                    ? ev.toString().trimmed()
                                    : firstString(ev.toObject(), { "url" });
            if (!url.isEmpty())
                urls.append(url);
        }
        item.insert(QStringLiteral("evidence"), urls);
        responses.append(item);
    }
    dto.m_details.insert(QStringLiteral("responses"), responses);

    return dto;
}

DisputeDto DisputeDto::fromApiResponse(const QJsonObject &response)
{
    const QJsonValue data = response.value(QStringLiteral("data"));
    if (data.isObject())
        return fromJson(data.toObject());
    return fromJson(response);
}

QList<DisputeDto> DisputeDto::listFromApiResponse(const QJsonObject &response)
{
    QList<DisputeDto> disputes;

    const QJsonValue data = response.value(QStringLiteral("data"));
    QJsonArray array;
    if (data.isArray()) {
        array = data.toArray();
    } else if (data.isObject()) {
        const QJsonObject object = data.toObject();
        const QJsonValue nested = object.value(QStringLiteral("disputes"));
        if (nested.isArray())
            array = nested.toArray();
    }

    for (const QJsonValue &value : std::as_const(array)) {
        if (value.isObject())
            disputes.append(fromJson(value.toObject()));
    }
    return disputes;
}

QJsonObject DisputeDto::toJson() const
{
    QJsonObject json;
    json[QStringLiteral("id")] = m_id;
    json[QStringLiteral("bookingId")] = m_bookingId;
    json[QStringLiteral("issue")] = m_issue;

    switch (m_status) {
    case DisputeStatus::Resolved:
        json[QStringLiteral("status")] = QStringLiteral("resolved");
        break;
    case DisputeStatus::Rejected:
        json[QStringLiteral("status")] = QStringLiteral("rejected");
        break;
    case DisputeStatus::Open:
    default:
        json[QStringLiteral("status")] = QStringLiteral("open");
        break;
    }
    return json;
}

Dispute *DisputeDto::toDomainModel(QObject *parent) const
{
    Dispute *dispute = new Dispute(m_id, m_bookingId, m_issue, m_status, parent);
    dispute->setDetails(m_details);
    return dispute;
}

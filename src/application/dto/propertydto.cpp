#include "propertydto.h"
#include <QJsonArray>

PropertyDto::PropertyDto()
{

}

PropertyDto::PropertyDto(
    const QString& id,
    const QString firstname,
    const QString secondName,
    const QString& title,
    const QString& location,
    double price,
    const QString& description,
    const QString& status,
    const QString& agentId,
    const QString& landlordId,
    const QString& costCategory,
    const QDateTime& createdAt)
    : id(id),
    firstname(firstname),
    secondName(secondName),
    title(title),
    location(location),
    price(price),
    description(description),
    status(status),
    agentId(agentId),
    landlordId(landlordId),
    costCategory(costCategory),
    createdAt(createdAt)
{
}


PropertyDto::PropertyDto(
    const QString& title,
    const QString& description,
    double price,
    const QString& costCategory
    )
    :title(title),
    description(description),
    price(price),
    costCategory(costCategory)
{}

PropertyDto::PropertyDto(
    const QString& title,
    const QString& description,
    double price,
    const QString& propertyType,
    const QString& district,
    const QString& village,
    const QStringList& amenities,
    const QString& landlord,
    const QString& landlordPhone,
    const QString& verificationStatus,
    bool isActive,
    const QJsonArray& rooms)
    : title(title),
      description(description),
      propertyType(propertyType),
      district(district),
      village(village),
      amenities(amenities),
      price(price),
      verificationStatus(verificationStatus),
      isActive(isActive),
      rooms(rooms),
      costCategory(QString()),
      createdAt(QDateTime())
{
    this->landlord = landlord;
    this->landlordPhone = landlordPhone;
}

PropertyDto PropertyDto::fromJson(
    const QJsonObject& json)
{
    PropertyDto dto;

    dto.id =
        json["id"].toString();
    if (dto.id.isEmpty())
        dto.id = json["_id"].toString();
    dto.firstname =
        json["firstName"].toString();
    dto.secondName =
        json["secondName"].toString();
    dto.title =
        json["title"].toString();

    dto.location =
        json["location"].toString();

    // The backend stores the monthly rent as `rentalFee` and the platform fee
    // as `bookingFee`. Fall back to the legacy `price` key so older payloads
    // (and locally persisted drafts) still load.
    dto.price =
        json.contains("rentalFee")
            ? json["rentalFee"].toDouble()
            : json["price"].toDouble();
    dto.bookingFee = json["bookingFee"].toDouble();
    dto.hasBookingFee = json.contains("bookingFee");

    dto.description =
        json["description"].toString();

    dto.status =
        json["status"].toString();

    dto.agentId =
        json["agentId"].toString();

    // The backend records the listing owner as `owner` (set from the
    // authenticated user's id on create, and populated as an object with
    // firstName/lastName/email/phone when fetched). Fall back to it so we can
    // tell which agent listed a property and show their name/phone.
    // --------------------------------------------------
    // Property owner
    // --------------------------------------------------

    const QJsonValue owner = json["owner"];

    if (owner.isObject()) {

        const QJsonObject ownerObj = owner.toObject();

        dto.ownerId =
            ownerObj["_id"].toString();

        dto.ownerFirstName =
            ownerObj["firstName"].toString();

        dto.ownerSurname =
            ownerObj["lastName"].toString();

        if (dto.ownerSurname.isEmpty())
            dto.ownerSurname =
                ownerObj["surname"].toString();

        dto.ownerEmail =
            ownerObj["email"].toString();

        dto.ownerPhone =
            ownerObj["phone"].toString();

    } else if (owner.isString()) {

        dto.ownerId =
            owner.toString();
    }
    // const QJsonValue owner = json["owner"];
    // if (owner.isObject()) {
    //     const QJsonObject ownerObj = owner.toObject();
    //     dto.agentId = ownerObj["_id"].toString();
    //     dto.firstname = ownerObj["firstName"].toString();
    //     dto.secondName = ownerObj["lastName"].toString();
    //     if (dto.secondName.isEmpty())
    //         dto.secondName = ownerObj["surname"].toString();
    //     dto.agentPhone = ownerObj["phone"].toString();
    // } else if (owner.isString()) {
    //     dto.agentId = owner.toString();
    // }
    // A property created in this session may carry the owner name/phone at the
    // top level (the Add flow sends `ownerName`/`ownerPhone`).
    if (dto.firstname.isEmpty())
        dto.firstname = json["ownerName"].toString();
    if (dto.agentPhone.isEmpty())
        dto.agentPhone = json["ownerPhone"].toString();

    dto.landlordId =
        json["landlordId"].toString();

    dto.createdAt =
        QDateTime::fromString(
            json["createdAt"].toString(),
            Qt::ISODate);

    // Extended schema
    const QJsonObject addr = json["physicalAddress"].toObject();
    dto.district = addr["district"].toString();
    dto.village = addr["village"].toString();

    QStringList amens;
    const QJsonArray amensArray = json["amenities"].toArray();
    for (const QJsonValue& v : amensArray)
        amens.append(v.toString());
    dto.amenities = amens;

    dto.landlord = json["landlord"].toString();
    dto.landlordPhone = json["landlordPhone"].toString();
    dto.propertyType = json["propertyType"].toString();
    dto.verificationStatus = json["verificationStatus"].toString();
    dto.verificationReason = json["verificationReason"].toString();

    // The backend may store the approver as a bare userId string or as an
    // embedded {_id, firstName, lastName, surname} object. Prefer the flat
    // approvedByName (the full name stamped at approval time) when present,
    // then fall back to composing it from the embedded user fields.
    const QString flatApprovedByName = json["approvedByName"].toString();
    if (!flatApprovedByName.isEmpty())
        dto.approvedByName = flatApprovedByName;
    const QJsonValue approver = json["approvedBy"];
    if (approver.isObject()) {
        const QJsonObject approverObj = approver.toObject();
        dto.approvedById = approverObj["_id"].toString();
        if (dto.approvedByName.isEmpty()) {
            QString approverName = approverObj["firstName"].toString();
            QString approverLast = approverObj["lastName"].toString();
            if (approverLast.isEmpty())
                approverLast = approverObj["surname"].toString();
            if (!approverLast.isEmpty()) {
                if (!approverName.isEmpty())
                    approverName += " ";
                approverName += approverLast;
            }
            dto.approvedByName = approverName;
        }
    } else if (approver.isString()) {
        dto.approvedById = approver.toString();
    }
    if (dto.approvedById.isEmpty())
        dto.approvedById = json["approvedById"].toString();

    dto.isActive = json["isActive"].toBool(true);
    dto.rooms = json["rooms"].toArray();

    // Also populate rejection tracking fields if present.
    dto.rejectedById = json["rejectedById"].toString();
    dto.rejectedByName = json["rejectedByName"].toString();

    return dto;
}

QJsonObject PropertyDto::toJson() const
{
    QJsonObject json;

    json["id"] = id;
    json["firstName"] = firstname;
    json["secondName"] = secondName;
    json["title"] = title;
    json["location"] = location;
    json["rentalFee"] = price;
    json["bookingFee"] = bookingFee;
    json["description"] = description;
    json["status"] = status;
    json["agentId"] = agentId;
    json["landlordId"] = landlordId;
    json["createdAt"] =
        createdAt.toString(Qt::ISODate);

    QJsonObject address;
    address["district"] = district;
    address["village"] = village;
    json["physicalAddress"] = address;

    QJsonArray amens;
    for (const QString& a : amenities)
        amens.append(a);
    json["amenities"] = amens;

    json["landlord"] = landlordId;
    json["landlordPhone"] = landlordPhone;
    json["propertyType"] = propertyType;
    json["verificationStatus"] = verificationStatus;
    json["verificationReason"] = verificationReason;
    json["isActive"] = isActive;

    if (!approvedById.isEmpty())
        json["approvedBy"] = approvedById;
    if (!approvedByName.isEmpty())
        json["approvedByName"] = approvedByName;

    if (!rejectedById.isEmpty())
        json["rejectedBy"] = rejectedById;
    if (!rejectedByName.isEmpty())
        json["rejectedByName"] = rejectedByName;

    if (!rooms.isEmpty())
        json["rooms"] = rooms;

    return json;
}

Property* PropertyDto::toDomainModel() const
{
    Property* property = new Property();

    property->setId(id);
    property->setFirstName(firstname);
    property->setSecondName(secondName);
    property->setTitle(title);
    property->setLocation(location);
    property->setPrice(price);
    property->setDescription(description);

    // Assuming status is an enum
    // property->setStatus(...);

    property->setAgentId(agentId);
    property->setAgentPhone(agentPhone);
    property->setLandlordId(landlordId);
    property->setCreatedAt(createdAt);

    //Property Owner
    property->setOwnerId(ownerId);
    property->setOwnerFirstName(ownerFirstName);
    property->setOwnerSurname(ownerSurname);
    property->setOwnerEmail(ownerEmail);
    property->setOwnerPhone(ownerPhone);
    property->setLandlord(landlord);
    // Extended schema
    property->setDistrict(district);
    property->setVillage(village);
    property->setAmenities(amenities);
    property->setLandlordPhone(landlordPhone);
    property->setPropertyType(propertyType);
    property->setVerificationStatus(verificationStatus);
    property->setVerificationReason(verificationReason);
    property->setApprovedById(approvedById);
    property->setApprovedByName(approvedByName);
    property->setActive(isActive);
    property->setRoomCount(rooms.size());
    property->setCreatedRooms(rooms);

    return property;
}

PropertyDto::~PropertyDto()
{

}

QJsonObject PropertyDto::toUpdateJson() const
{
    QJsonObject json;

    if(!title.isEmpty())
        json["title"] = title;

    if(!description.isEmpty())
        json["description"] = description;

    if(!costCategory.isNull() && !costCategory.isEmpty())
        json["costCategory"] = costCategory;

    if(price)
        json["rentalFee"] = price;

    // Only send bookingFee when it was loaded from the server; otherwise a
    // plain price edit would reset the server-side booking fee to zero.
    if(hasBookingFee)
        json["bookingFee"] = bookingFee;

    if(!district.isEmpty() || !village.isEmpty()) {
        QJsonObject address;
        if(!district.isEmpty())
            address["district"] = district;
        if(!village.isEmpty())
            address["village"] = village;
        json["physicalAddress"] = address;
    }

    if(!amenities.isEmpty()) {
        QJsonArray amens;
        for (const QString& a : amenities)
            amens.append(a);
        json["amenities"] = amens;
    }

    if(!landlordId.isEmpty())
        json["landlord"] = landlordId;
    if(!landlord.isEmpty())
        json["landlord"] = landlord;
    if(!landlordPhone.isEmpty())
        json["landlordPhone"] = landlordPhone;
    if(!verificationStatus.isEmpty())
        json["verificationStatus"] = verificationStatus;
    if(!verificationReason.isEmpty())
        json["verificationReason"] = verificationReason;
    json["isActive"] = isActive;

    return json;
}

QJsonObject PropertyDto::toCreateJson() const
{
    QJsonObject json;
    json["title"] = title;
    json["description"] = description;
    json["rentalFee"] = price;
    json["bookingFee"] = bookingFee;

    if (!propertyType.isEmpty())
        json["propertyType"] = propertyType;

    QJsonObject address;
    address["district"] = district;
    address["village"] = village;
    json["physicalAddress"] = address;

    QJsonArray amens;
    for (const QString& a : amenities)
        amens.append(a);
    json["amenities"] = amens;

    json["landlord"] = landlordId;
    json["landlord"] = landlord;
    json["landlordPhone"] = landlordPhone;
    json["verificationStatus"] = verificationStatus;
    json["isActive"] = isActive;

    // Note: costCategory is intentionally not sent — the backend's
    // createPropertySchema (/house-listing) rejects unknown keys, so a
    // costCategory field would fail validation with 400.

    // Inline rooms create the rooms atomically with the property
    if (!rooms.isEmpty())
        json["rooms"] = rooms;

    return json;
}
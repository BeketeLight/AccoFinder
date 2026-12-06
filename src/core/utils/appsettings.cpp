#include "appsettings.h"

#include "credentialstore.h"

#include <QDateTime>
#include <QStringList>
#include <QtGlobal>

AppSettings::AppSettings(QObject *parent)
    : QObject{parent},
      m_settings(QCoreApplication::organizationName(),
                 QCoreApplication::applicationName())
{
}

// SINGLETON

AppSettings &AppSettings::instance()
{
    static AppSettings appSettings;
    return appSettings;
}

// ANDROID STATUS BAR (UNCHANGED)

void AppSettings::setStatusBarAppearance(const QColor &backgroundColor, bool darkIcons)
{
#if defined(Q_OS_ANDROID)
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([=]() -> QVariant
                                                                  {
        QJniObject activity = QNativeInterface::QAndroidApplication::context();
        if (!activity.isValid()) {
            qWarning() << "setStatusBarAppearance: No valid Android activity";
            return QVariant(false);
        }

        QJniObject window = activity.callObjectMethod("getWindow", "()Landroid/view/Window;");
        if (!window.isValid()) {
            qWarning() << "setStatusBarAppearance: No valid window";
            return QVariant(false);
        }

        jint sdkVersion = QJniObject::getStaticField<jint>("android/os/Build$VERSION", "SDK_INT");

        window.callMethod<void>("addFlags", "(I)V", 0x80000000);
        window.callMethod<void>("clearFlags", "(I)V", 0x04000000);

        jint statusColor = backgroundColor.alpha() << 24 |
                           backgroundColor.red()   << 16 |
                           backgroundColor.green() << 8  |
                           backgroundColor.blue();

        window.callMethod<void>("setStatusBarColor", "(I)V", statusColor);

        if (sdkVersion >= 30) {
            QJniObject controller = window.callObjectMethod(
                "getInsetsController",
                "()Landroid/view/WindowInsetsController;");

            if (controller.isValid()) {
                jint appearance = darkIcons ? 0x00000008 : 0x00000000;
                controller.callMethod<void>(
                    "setSystemBarsAppearance",
                    "(II)V",
                    appearance,
                    0x00000008);
            }
        }

        if (sdkVersion >= 23 && sdkVersion < 30) {
            QJniObject decorView = window.callObjectMethod("getDecorView", "()Landroid/view/View;");
            if (decorView.isValid()) {
                jint uiFlags = decorView.callMethod<jint>("getSystemUiVisibility", "()I");
                if (darkIcons)
                    uiFlags |= 0x00002000;
                else
                    uiFlags &= ~0x00002000;

                decorView.callMethod<void>("setSystemUiVisibility", "(I)V", uiFlags);
            }
        }

        return QVariant(true); })
        .waitForFinished();
#else
    Q_UNUSED(backgroundColor);
    Q_UNUSED(darkIcons);
#endif
}

// AUTH

void AppSettings::setToken(const QString &value)
{
    m_settings.setValue("auth/token", value);
    emit userSessionChanged();
}
QString AppSettings::token() const
{
    return m_settings.value("auth/token").toString();
}

void AppSettings::setRefreshToken(const QString &value)
{
    m_settings.setValue("auth/refreshToken", value);
}
QString AppSettings::refreshToken() const
{
    return m_settings.value("auth/refreshToken").toString();
}

void AppSettings::setUserId(const QString &value)
{
    m_settings.setValue("auth/userId", value);
}
QString AppSettings::userId() const
{
    return m_settings.value("auth/userId").toString();
}

void AppSettings::setUserType(const QString &value)
{
    if (userType() == value)
        return;
    m_settings.setValue("auth/userType", value);
    emit userSessionChanged();
}
QString AppSettings::userType() const
{
    return m_settings.value("auth/userType").toString();
}

void AppSettings::setIsLoggedIn(bool value)
{
    if (isLoggedIn() == value)
        return;
    m_settings.setValue("auth/isLoggedIn", value);
    emit userSessionChanged();
}
bool AppSettings::isLoggedIn() const
{
    return m_settings.value("auth/isLoggedIn", false).toBool();
}

// USER

void AppSettings::setUserName(const QString &value)
{
    if (userName() == value)
        return;
    m_settings.setValue("user/name", value);
    emit userSessionChanged();
}
QString AppSettings::userName() const
{
    return m_settings.value("user/name").toString();
}

void AppSettings::setEmail(const QString &value)
{
    m_settings.setValue("user/email", value);
}
QString AppSettings::email() const
{
    return m_settings.value("user/email").toString();
}

void AppSettings::setPhone(const QString &value)
{
    m_settings.setValue("user/phone", value);
}
QString AppSettings::phone() const
{
    return m_settings.value("user/phone").toString();
}

void AppSettings::setBankName(const QString &value)
{
    m_settings.setValue("user/bankName", value);
}
QString AppSettings::bankName() const
{
    return m_settings.value("user/bankName").toString();
}

void AppSettings::setBankAccountNumber(const QString &value)
{
    m_settings.setValue("user/bankAccountNumber", value);
}
QString AppSettings::bankAccountNumber() const
{
    return m_settings.value("user/bankAccountNumber").toString();
}

void AppSettings::setPaymentMethod(const QString &value)
{
    m_settings.setValue("user/paymentMethod", value);
}
QString AppSettings::paymentMethod() const
{
    return m_settings.value("user/paymentMethod", "Mobile money").toString();
}

// CLIENT

void AppSettings::setIsStudent(bool value)
{
    m_settings.setValue("client/isStudent", value);
}
bool AppSettings::isStudent() const
{
    return m_settings.value("client/isStudent", false).toBool();
}

void AppSettings::setPreferredLocation(const QString &value)
{
    m_settings.setValue("client/preferredLocation", value);
}
QString AppSettings::preferredLocation() const
{
    return m_settings.value("client/preferredLocation").toString();
}

void AppSettings::setBudgetMin(double value)
{
    m_settings.setValue("client/budgetMin", value);
}
double AppSettings::budgetMin() const
{
    return m_settings.value("client/budgetMin", 0.0).toDouble();
}

void AppSettings::setBudgetMax(double value)
{
    m_settings.setValue("client/budgetMax", value);
}
double AppSettings::budgetMax() const
{
    return m_settings.value("client/budgetMax", 0.0).toDouble();
}

// AGENT

void AppSettings::setEmployeeId(const QString &value)
{
    m_settings.setValue("agent/employeeId", value);
}
QString AppSettings::employeeId() const
{
    return m_settings.value("agent/employeeId").toString();
}

void AppSettings::setAssignedArea(const QString &value)
{
    m_settings.setValue("agent/assignedArea", value);
}
QString AppSettings::assignedArea() const
{
    return m_settings.value("agent/assignedArea").toString();
}

// PLATFORM

void AppSettings::setBookingFee(double value)
{
    if (qFuzzyCompare(bookingFee() + 1.0, value + 1.0))
        return;
    m_settings.setValue("platform/bookingFee", value);
    emit bookingFeeChanged();
}
double AppSettings::bookingFee() const
{
    return m_settings.value("platform/bookingFee", 0.0).toDouble();
}

// PLATFORM REVENUE SPLIT (of total collected P)
// The platform percentage is admin-controlled; the landlord and agent always
// receive the equal remainder.
void AppSettings::setPlatformPercentage(double value)
{
    if (qFuzzyCompare(platformPercentage() + 1.0, value + 1.0))
        return;
    m_settings.setValue("platform/platformPercentage", value);
    emit platformPercentageChanged();
}
double AppSettings::platformPercentage() const
{
    return m_settings.value("platform/platformPercentage", 3.0).toDouble();
}

void AppSettings::setLandlordPercentage(double value)
{
    if (qFuzzyCompare(landlordPercentage() + 1.0, value + 1.0))
        return;
    m_settings.setValue("platform/landlordPercentage", value);
    emit landlordPercentageChanged();
}
double AppSettings::landlordPercentage() const
{
    return m_settings.value("platform/landlordPercentage", 48.5).toDouble();
}

void AppSettings::setAgentPercentage(double value)
{
    if (qFuzzyCompare(agentPercentage() + 1.0, value + 1.0))
        return;
    m_settings.setValue("platform/agentPercentage", value);
    emit agentPercentageChanged();
}
double AppSettings::agentPercentage() const
{
    return m_settings.value("platform/agentPercentage", 48.5).toDouble();
}

void AppSettings::setAgentActive(bool value)
{
    m_settings.setValue("agent/isActive", value);
}
bool AppSettings::agentActive() const
{
    return m_settings.value("agent/isActive", false).toBool();
}

// LANDLORD

void AppSettings::setLandlordId(const QString &value)
{
    m_settings.setValue("landlord/id", value);
}
QString AppSettings::landlordId() const
{
    return m_settings.value("landlord/id").toString();
}

void AppSettings::setLandlordName(const QString &value)
{
    m_settings.setValue("landlord/name", value);
}
QString AppSettings::landlordName() const
{
    return m_settings.value("landlord/name").toString();
}

void AppSettings::setLandlordPhone(const QString &value)
{
    m_settings.setValue("landlord/phone", value);
}
QString AppSettings::landlordPhone() const
{
    return m_settings.value("landlord/phone").toString();
}

// APP

void AppSettings::setTheme(const QString &value)
{
    if (theme() == value)
        return;
    m_settings.setValue("app/theme", value);
    emit themeChanged();
}
QString AppSettings::theme() const
{
    return m_settings.value("app/theme", "System").toString();
}

void AppSettings::setCurrentVersion(const QString &value)
{
    if (m_currentVersion == value)
        return;
    m_currentVersion = value;
    m_settings.setValue("app/version", value.isEmpty() ? QStringLiteral("1.0.0") : value);
}
QString AppSettings::currentVersion() const
{
    if (m_currentVersion.isEmpty())
        return m_settings.value("app/version", QStringLiteral("1.0.0")).toString();
    return m_currentVersion;
}

void AppSettings::setLastCheckedVersion(const QString &value)
{
    if (m_lastCheckedVersion == value)
        return;
    m_lastCheckedVersion = value;
    m_settings.setValue("app/lastCheckedVersion", value);
}
QString AppSettings::lastCheckedVersion() const
{
    if (m_lastCheckedVersion.isEmpty())
        return m_settings.value("app/lastCheckedVersion", QString()).toString();
    return m_lastCheckedVersion;
}


void AppSettings::setLanguage(const QString &value)
{
    if (language() == value)
        return;
    m_settings.setValue("app/language", value);
    emit languageChanged();
}
QString AppSettings::language() const
{
    return m_settings.value("app/language", "en").toString();
}

void AppSettings::setFirstLaunch(bool value)
{
    m_settings.setValue("app/firstLaunch", value);
}
bool AppSettings::firstLaunch() const
{
    return m_settings.value("app/firstLaunch", true).toBool();
}

void AppSettings::setRememberLogin(bool value)
{
    m_settings.setValue("app/rememberLogin", value);
    if (!value)
        clearRememberedCredentials();
}
bool AppSettings::rememberLogin() const
{
    return m_settings.value("app/rememberLogin", true).toBool();
}

// REMEMBERED CREDENTIALS

void AppSettings::rememberCredentials(const QString &email, const QString &password)
{
    m_settings.setValue("auth/rememberedEmail", email);

    if (password.isEmpty()) {
        m_settings.remove("auth/rememberedSecret");
        return;
    }

    const QString secret = CredentialStore::encrypt(password);
    if (secret.isEmpty()) {
        // No crypto backend available: keep the email only, never the clear
        // password.
        m_settings.remove("auth/rememberedSecret");
        return;
    }

    m_settings.setValue("auth/rememberedSecret", secret);
}
QString AppSettings::rememberedEmail() const
{
    return m_settings.value("auth/rememberedEmail").toString();
}
QString AppSettings::rememberedPassword() const
{
    const QString secret = m_settings.value("auth/rememberedSecret").toString();
    if (secret.isEmpty())
        return QString();
    return CredentialStore::decrypt(secret);
}
bool AppSettings::hasRememberedCredentials() const
{
    return !rememberedEmail().isEmpty();
}
void AppSettings::clearRememberedCredentials()
{
    m_settings.remove("auth/rememberedEmail");
    m_settings.remove("auth/rememberedSecret");
}

// FILTERS

void AppSettings::setFilterLocation(const QString &value)
{
    m_settings.setValue("filters/location", value);
}
QString AppSettings::filterLocation() const
{
    return m_settings.value("filters/location").toString();
}

void AppSettings::setMinPrice(double value)
{
    m_settings.setValue("filters/minPrice", value);
}
double AppSettings::minPrice() const
{
    return m_settings.value("filters/minPrice", 0.0).toDouble();
}

void AppSettings::setMaxPrice(double value)
{
    m_settings.setValue("filters/maxPrice", value);
}
double AppSettings::maxPrice() const
{
    return m_settings.value("filters/maxPrice", 0.0).toDouble();
}

void AppSettings::setPropertyType(const QString &value)
{
    m_settings.setValue("filters/propertyType", value);
}
QString AppSettings::propertyType() const
{
    return m_settings.value("filters/propertyType").toString();
}

void AppSettings::setSortOrder(const QString &value)
{
    m_settings.setValue("filters/sortOrder", value);
}
QString AppSettings::sortOrder() const
{
    return m_settings.value("filters/sortOrder").toString();
}

// FAVORITES

void AppSettings::setFavoritePropertyIds(const QStringList &value)
{
    m_settings.setValue("favorites/propertyIds", value);
    emit favoritePropertyIdsChanged();
}
QStringList AppSettings::favoritePropertyIds() const
{
    return m_settings.value("favorites/propertyIds").toStringList();
}

bool AppSettings::isPropertyFavorite(const QString &propertyId) const
{
    if (propertyId.isEmpty())
        return false;
    return favoritePropertyIds().contains(propertyId);
}

void AppSettings::toggleFavoriteProperty(const QString &propertyId)
{
    if (propertyId.isEmpty())
        return;

    QStringList ids = favoritePropertyIds();
    if (ids.contains(propertyId))
        ids.removeAll(propertyId);
    else
        ids.append(propertyId);

    m_settings.setValue("favorites/propertyIds", ids);
    emit favoritePropertyIdsChanged();
}

// FAVORITES — ROOMS / QUARTERS

namespace
{
    constexpr auto kRoomIdsKey = "favorites/roomIds";
    constexpr auto kRoomCacheKey = "favorites/roomCache"; // JSON: { id : { snapshot } }
}

QStringList AppSettings::favoriteRoomIds() const
{
    return m_settings.value(kRoomIdsKey).toStringList();
}

bool AppSettings::isRoomFavorite(const QString &quarterId) const
{
    if (quarterId.isEmpty())
        return false;
    return favoriteRoomIds().contains(quarterId);
}

void AppSettings::toggleFavoriteRoom(const QString &quarterId)
{
    if (quarterId.isEmpty())
        return;

    QStringList ids = favoriteRoomIds();
    const bool wasFav = ids.contains(quarterId);

    if (wasFav)
    {
        ids.removeAll(quarterId);

        // Drop the cached snapshot alongside the id so the Saves screen
        // never shows an orphaned card.
        QJsonObject cache = QJsonDocument::fromJson(
                                m_settings.value(kRoomCacheKey).toByteArray())
                                .object();
        cache.remove(quarterId);
        m_settings.setValue(kRoomCacheKey,
                            QJsonDocument(cache).toJson(QJsonDocument::Compact));
    }
    else
    {
        ids.append(quarterId);
    }

    m_settings.setValue(kRoomIdsKey, ids);
    emit roomFavoritesChanged();
}

void AppSettings::saveRoomSnapshot(const QString &quarterId,
                                   const QVariantMap &data)
{
    if (quarterId.isEmpty())
        return;

    QJsonObject cache = QJsonDocument::fromJson(
                            m_settings.value(kRoomCacheKey).toByteArray())
                            .object();
    cache.insert(quarterId, QJsonObject::fromVariantMap(data));
    m_settings.setValue(kRoomCacheKey,
                        QJsonDocument(cache).toJson(QJsonDocument::Compact));
    emit roomFavoritesChanged();
}

QVariantMap AppSettings::favoriteRoomSnapshot(const QString &quarterId) const
{
    const QJsonObject cache = QJsonDocument::fromJson(
                                  m_settings.value(kRoomCacheKey).toByteArray())
                                  .object();
    if (!cache.contains(quarterId))
        return {};
    return cache.value(quarterId).toObject().toVariantMap();
}

// NOTIFICATIONS

void AppSettings::setNotificationsEnabled(bool value)
{
    if (notificationsEnabled() == value)
        return;
    m_settings.setValue("notifications/enabled", value);
    emit notificationPreferencesChanged();
}
bool AppSettings::notificationsEnabled() const
{
    return m_settings.value("notifications/enabled", true).toBool();
}

void AppSettings::setBookingNotifications(bool value)
{
    if (bookingNotifications() == value)
        return;
    m_settings.setValue("notifications/bookings", value);
    emit notificationPreferencesChanged();
}
bool AppSettings::bookingNotifications() const
{
    return m_settings.value("notifications/bookings", true).toBool();
}

void AppSettings::setPromotionNotifications(bool value)
{
    if (promotionNotifications() == value)
        return;
    m_settings.setValue("notifications/promotions", value);
    emit notificationPreferencesChanged();
}
bool AppSettings::promotionNotifications() const
{
    return m_settings.value("notifications/promotions", true).toBool();
}

void AppSettings::setSystemNotifications(bool value)
{
    if (systemNotifications() == value)
        return;
    m_settings.setValue("notifications/system", value);
    emit notificationPreferencesChanged();
}
bool AppSettings::systemNotifications() const
{
    return m_settings.value("notifications/system", true).toBool();
}

// RECENT

void AppSettings::setRecentPropertyId(const QString &value)
{
    m_settings.setValue("recent/propertyId", value);
}
QString AppSettings::recentPropertyId() const
{
    return m_settings.value("recent/propertyId").toString();
}

void AppSettings::setRecentRoomId(const QString &value)
{
    m_settings.setValue("recent/roomId", value);
}
QString AppSettings::recentRoomId() const
{
    return m_settings.value("recent/roomId").toString();
}

// REGISTRATION DRAFT

namespace
{
    qint64 nowMs()
    {
        return QDateTime::currentMSecsSinceEpoch();
    }
} // namespace

void AppSettings::saveRegistrationDraft(const QString &firstName,
                                        const QString &lastName,
                                        const QString &location,
                                        const QString &phone,
                                        const QString &email,
                                        const QString &password,
                                        int step)
{
    m_settings.beginGroup(QStringLiteral("registrationDraft"));
    m_settings.setValue(QStringLiteral("firstName"), firstName);
    m_settings.setValue(QStringLiteral("lastName"), lastName);
    m_settings.setValue(QStringLiteral("location"), location);
    m_settings.setValue(QStringLiteral("phone"), phone);
    m_settings.setValue(QStringLiteral("email"), email);
    m_settings.setValue(QStringLiteral("password"), password);
    m_settings.setValue(QStringLiteral("step"),
                        qBound(0, step, registrationDraftStepCount - 1));
    m_settings.setValue(QStringLiteral("savedAt"), nowMs());
    m_settings.endGroup();
}

bool AppSettings::registrationDraftIsFresh() const
{
    const QVariant savedAt =
        m_settings.value(QStringLiteral("registrationDraft/savedAt"));
    if (!savedAt.isValid())
        return false;

    bool ok = false;
    const qint64 stamp = savedAt.toLongLong(&ok);
    if (!ok || stamp <= 0)
        return false;

    const qint64 age = nowMs() - stamp;
    // A clock moved backwards (or a hand-edited store) yields a negative age;
    // treat that as stale rather than keeping the draft alive forever.
    return age >= 0 && age < registrationDraftTtlMs;
}

// Expired drafts are unreadable, not merely un-offered. hasRegistrationDraft()
// is the gate QML asks first, but the field getters are Q_INVOKABLE and can be
// called directly, so the TTL is enforced on the read path too.
QString AppSettings::registrationDraftField(const QString &field) const
{
    if (!registrationDraftIsFresh())
        return {};
    return m_settings.value(QStringLiteral("registrationDraft/") + field).toString();
}

bool AppSettings::hasRegistrationDraft() const
{
    if (!registrationDraftIsFresh())
        return false;

    // Any single recovered field is worth offering back, so a sign-up that
    // stalled part-way through still saves the user their typing.
    static const QStringList fields{
        QStringLiteral("firstName"),
        QStringLiteral("lastName"),
        QStringLiteral("location"),
        QStringLiteral("phone"),
        QStringLiteral("email")};
    for (const QString &field : fields)
    {
        if (!m_settings.value(QStringLiteral("registrationDraft/") + field)
                 .toString()
                 .isEmpty())
        {
            return true;
        }
    }
    return false;
}

void AppSettings::clearRegistrationDraft()
{
    m_settings.remove(QStringLiteral("registrationDraft"));
}

QString AppSettings::registrationDraftFirstName() const
{
    return registrationDraftField(QStringLiteral("firstName"));
}

QString AppSettings::registrationDraftLastName() const
{
    return registrationDraftField(QStringLiteral("lastName"));
}

QString AppSettings::registrationDraftLocation() const
{
    return registrationDraftField(QStringLiteral("location"));
}

QString AppSettings::registrationDraftPhone() const
{
    return registrationDraftField(QStringLiteral("phone"));
}

QString AppSettings::registrationDraftEmail() const
{
    return registrationDraftField(QStringLiteral("email"));
}

QString AppSettings::registrationDraftPassword() const
{
    return registrationDraftField(QStringLiteral("password"));
}

int AppSettings::registrationDraftStep() const
{
    if (!registrationDraftIsFresh())
        return 0;
    const int step =
        m_settings.value(QStringLiteral("registrationDraft/step")).toInt();
    return qBound(0, step, registrationDraftStepCount - 1);
}

int AppSettings::registrationDraftSecondsRemaining() const
{
    if (!registrationDraftIsFresh())
        return 0;
    const qint64 stamp =
        m_settings.value(QStringLiteral("registrationDraft/savedAt")).toLongLong();
    const qint64 left = registrationDraftTtlMs - (nowMs() - stamp);
    return static_cast<int>(qMax<qint64>(0, left / 1000));
}

// CAMERA (transient, in-memory)

void AppSettings::setCapturedPhotoPath(const QString &value)
{
    if (m_capturedPhotoPath == value)
        return;
    m_capturedPhotoPath = value;
    emit capturedPhotoPathChanged();
}
QString AppSettings::capturedPhotoPath() const
{
    return m_capturedPhotoPath;
}

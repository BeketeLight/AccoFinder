#include "githubreleaseclient.h"
#include "core/utils/appsettings.h"
#include <QNetworkRequest>
#include <QNetworkReply>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonValue>
#include <QDebug>

namespace {

QString normalizeVersion(const QString &value)
{
    QString result = value.trimmed();
    if (result.startsWith(QLatin1Char('v')) || result.startsWith(QLatin1Char('V')))
        result.remove(0, 1);
    return result;
}

int leadingNumber(const QString &segment)
{
    int number = 0;
    for (const QChar &ch : segment) {
        if (!ch.isDigit())
            break;
        number = number * 10 + ch.digitValue();
    }
    return number;
}

} // namespace

GithubReleaseClient::GithubReleaseClient(AppSettings *settings, QObject *parent)
    : QObject(parent), m_settings(settings)
{
}

GithubReleaseClient::~GithubReleaseClient()
{
}

bool GithubReleaseClient::isNewerVersion(const QString &candidate, const QString &current)
{
    const QString latest = normalizeVersion(candidate);
    const QString installed = normalizeVersion(current);
    if (latest.isEmpty() || installed.isEmpty())
        return false;

    const QStringList latestParts = latest.split(QLatin1Char('.'));
    const QStringList installedParts = installed.split(QLatin1Char('.'));
    const int count = qMax(latestParts.size(), installedParts.size());
    for (int i = 0; i < count; ++i) {
        const int latestNumber = leadingNumber(latestParts.value(i));
        const int installedNumber = leadingNumber(installedParts.value(i));
        if (latestNumber != installedNumber)
            return latestNumber > installedNumber;
    }

    // Same numeric version: a pre-release (e.g. 1.0.1-beta) is not newer than
    // a stable build, while a stable build is newer than a pre-release.
    const bool latestIsPre = latest.contains(QLatin1Char('-'));
    const bool installedIsPre = installed.contains(QLatin1Char('-'));
    return installedIsPre && !latestIsPre;
}

void GithubReleaseClient::checkForUpdate()
{
    QNetworkRequest request;
    request.setUrl(QUrl(QStringLiteral("https://api.github.com/repos/BeketeLight/AccoFinder/releases/latest")));
    request.setAttribute(QNetworkRequest::HttpPipeliningAllowedAttribute, false);
    request.setAttribute(QNetworkRequest::Http2AllowedAttribute, false);
    request.setTransferTimeout(15000);
    request.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("AccoFinder"));
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/vnd.github+json"));

    QNetworkReply *reply = m_network.get(request);
    QObject::connect(reply, &QNetworkReply::finished, this, [this, reply]()
    {
        const bool ok = reply->error() == QNetworkReply::NoError;
        const bool statusOk = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt() == 200;

        QString updateVersion;
        QString downloadUrl;

        if (ok && statusOk)
        {
            const QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
            const QJsonObject root = doc.object();
            if (root.contains(QStringLiteral("tag_name")) && root.value(QStringLiteral("tag_name")).isString())
            {
                updateVersion = root.value(QStringLiteral("tag_name")).toString();
                const QJsonArray assets = root.value(QStringLiteral("assets")).toArray();
                for (const QJsonValue &asset : assets)
                {
                    const QJsonObject obj = asset.toObject();
                    const QString browserUrl = obj.value(QStringLiteral("browser_download_url")).toString();
                    if (!browserUrl.isEmpty())
                    {
                        downloadUrl = browserUrl;
                        break;
                    }
                }
                if (downloadUrl.isEmpty())
                    downloadUrl = QStringLiteral("https://github.com/BeketeLight/AccoFinder/releases/latest");
            }
        }

        if (updateVersion.isEmpty())
        {
            emit checkFailed(QStringLiteral("Could not read the latest release from GitHub"));
        }
        else if (m_settings && !isNewerVersion(updateVersion, m_settings->currentVersion()))
        {
            // Installed build is already at or above the latest published release.
            qDebug() << "AccoFinder is up to date:" << m_settings->currentVersion()
                     << "(latest:" << updateVersion << ")";
        }
        else if (m_settings &&
                 !normalizeVersion(m_settings->lastCheckedVersion()).isEmpty() &&
                 normalizeVersion(m_settings->lastCheckedVersion()) == normalizeVersion(updateVersion))
        {
            // The user already chose "Later" for this exact release.
        }
        else
        {
            emit updateAvailable(updateVersion, downloadUrl);
        }
        reply->deleteLater();
    });
}

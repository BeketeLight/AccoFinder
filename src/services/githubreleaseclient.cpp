#include "githubreleaseclient.h"
#include <QNetworkRequest>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QJsonValue>
#include <QDebug>

GithubReleaseClient::GithubReleaseClient(QObject *parent)
    : QObject(parent)
{
}

GithubReleaseClient::~GithubReleaseClient()
{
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
        else
        {
            emit updateAvailable(updateVersion, downloadUrl);
        }
        reply->deleteLater();
    });
}

#ifndef GITHUBRELEASECLIENT_H
#define GITHUBRELEASECLIENT_H

#include <QObject>
#include <QNetworkAccessManager>

class AppSettings;

// Minimal GitHub Releases reader for the AccoFinder client.
//
// The app ships as a native binary, so it cannot shell out to `git` on device.
// The git-version source of truth for released builds is the GitHub Releases
// API of the public repository (BeketeLight/AccoFinder); the tag of the latest
// release plus its APK asset URL are returned so the UI can compare against the
// locally installed version and offer an in-app update.
class GithubReleaseClient : public QObject
{
    Q_OBJECT
public:
    explicit GithubReleaseClient(AppSettings *settings = nullptr, QObject *parent = nullptr);
    ~GithubReleaseClient() override;

    Q_INVOKABLE void checkForUpdate();

    // Numeric dotted-version comparison, ignoring a leading "v" (e.g.
    // "v1.0.1" > "1.0.0"). Pre-releases of the same version are not newer.
    static bool isNewerVersion(const QString &candidate, const QString &current);

signals:
    // Emitted only when a strictly newer release is found and the user has
    // not already dismissed it: `version` is the tag (e.g. "v1.0.1") and
    // `downloadUrl` a downloadable APK asset.
    void updateAvailable(const QString &version, const QString &downloadUrl);

    // Emitted when the check could not be completed (offline, rate limited,
    // no release yet). The UI should simply stay silent in that case.
    void checkFailed(const QString &error);

private:
    QNetworkAccessManager m_network;
    AppSettings *m_settings = nullptr;
};

#endif // GITHUBRELEASECLIENT_H

#include "Credentials.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>

Credentials Credentials::loadFromDefaultLocation()
{
    Credentials creds;

    // Look next to the executable first (installed/bundled layout), then fall
    // back to the source tree layout used while developing.
    const QStringList candidates = {
        QDir(QCoreApplication::applicationDirPath()).filePath("config/credentials.json"),
        QDir(QCoreApplication::applicationDirPath()).filePath("../Resources/config/credentials.json"),
        QDir(QCoreApplication::applicationDirPath()).filePath("../../../../config/credentials.json"),
    };

    QString path;
    for (const QString &candidate : candidates) {
        if (QFile::exists(candidate)) {
            path = candidate;
            break;
        }
    }

    if (path.isEmpty()) {
        creds.m_error = QStringLiteral(
            "config/credentials.json not found. Copy config/credentials.json.example to "
            "config/credentials.json and fill in the OAuth client_id/client_secret from "
            "Google Cloud Console (see README.md).");
        return creds;
    }

    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        creds.m_error = QStringLiteral("Could not open %1: %2").arg(path, file.errorString());
        return creds;
    }

    QJsonParseError parseError;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &parseError);
    if (parseError.error != QJsonParseError::NoError || !doc.isObject()) {
        creds.m_error = QStringLiteral("Invalid JSON in %1: %2").arg(path, parseError.errorString());
        return creds;
    }

    const QJsonObject obj = doc.object();
    creds.m_clientId = obj.value("client_id").toString();
    creds.m_clientSecret = obj.value("client_secret").toString();

    if (!creds.isValid()) {
        creds.m_error = QStringLiteral("%1 is missing client_id or client_secret").arg(path);
    }

    return creds;
}

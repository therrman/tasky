#pragma once

#include <QString>

// Loads the Google OAuth client_id/client_secret for a Desktop-app OAuth
// client from config/credentials.json (see config/credentials.json.example).
class Credentials
{
public:
    static Credentials loadFromDefaultLocation();

    bool isValid() const { return !m_clientId.isEmpty() && !m_clientSecret.isEmpty(); }
    const QString &clientId() const { return m_clientId; }
    const QString &clientSecret() const { return m_clientSecret; }
    const QString &errorString() const { return m_error; }

private:
    QString m_clientId;
    QString m_clientSecret;
    QString m_error;
};

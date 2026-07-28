#pragma once

#include <QObject>
#include <QString>

// Persists the Google OAuth refresh token in the platform's secure credential
// store (macOS Keychain / Windows Credential Manager / Linux Secret Service)
// via QtKeychain. Only the refresh token is ever persisted to disk; access
// tokens live in memory only.
class TokenStore : public QObject
{
    Q_OBJECT

public:
    explicit TokenStore(QObject *parent = nullptr);

    // Asynchronously reads the stored refresh token, if any, and invokes
    // the callback with it (empty string if none is stored or on error).
    void readRefreshToken(std::function<void(const QString &)> callback);

    void saveRefreshToken(const QString &refreshToken);
    void clear();

private:
    static constexpr auto kService = "Tasky";
    static constexpr auto kKey = "google_refresh_token";
};

#pragma once

#include <QObject>
#include <QOAuth2AuthorizationCodeFlow>
#include <QString>

#include "Credentials.h"
#include "TokenStore.h"

// Wraps Google's OAuth 2.0 Desktop-app flow (authorization-code grant with a
// loopback redirect) using Qt's QOAuth2AuthorizationCodeFlow. Exposed to QML
// so the sign-in view can trigger the interactive flow and react to state
// changes.
class GoogleAuthenticator : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool signedIn READ isSignedIn NOTIFY signedInChanged)
    // statusKey/statusDetail (instead of a pre-formatted message) so QML can
    // render the text with qsTr() as a live binding that stays correct if
    // the UI language changes later.
    Q_PROPERTY(QString statusKey READ statusKey NOTIFY statusChanged)
    Q_PROPERTY(QString statusDetail READ statusDetail NOTIFY statusChanged)

public:
    explicit GoogleAuthenticator(Credentials credentials, QObject *parent = nullptr);

    bool isSignedIn() const { return m_signedIn; }
    QString statusKey() const { return m_statusKey; }
    QString statusDetail() const { return m_statusDetail; }
    QString accessToken() const;

    // Attempts to restore a previous session from the refresh token stored
    // in the platform keychain, without opening a browser.
    Q_INVOKABLE void trySilentSignIn();
    Q_INVOKABLE void startSignIn();
    Q_INVOKABLE void signOut();

signals:
    void signedInChanged();
    void statusChanged();
    void signInFailed(const QString &message);

private:
    void setSignedIn(bool signedIn);
    void setStatus(const QString &key, const QString &detail = QString());

    Credentials m_credentials;
    TokenStore m_tokenStore;
    QOAuth2AuthorizationCodeFlow *m_flow = nullptr;
    bool m_signedIn = false;
    QString m_statusKey = QStringLiteral("not_signed_in");
    QString m_statusDetail;
};

#include "GoogleAuthenticator.h"

#include <QDesktopServices>
#include <QOAuthHttpServerReplyHandler>
#include <QUrl>
#include <QVariantMap>

GoogleAuthenticator::GoogleAuthenticator(Credentials credentials, QObject *parent)
    : QObject(parent)
    , m_credentials(std::move(credentials))
    , m_tokenStore(this)
{
    auto *replyHandler = new QOAuthHttpServerReplyHandler(this);

    m_flow = new QOAuth2AuthorizationCodeFlow(this);
    m_flow->setAuthorizationUrl(QUrl(QStringLiteral("https://accounts.google.com/o/oauth2/v2/auth")));
    m_flow->setTokenUrl(QUrl(QStringLiteral("https://oauth2.googleapis.com/token")));
    m_flow->setRequestedScopeTokens({"https://www.googleapis.com/auth/tasks"});
    m_flow->setClientIdentifier(m_credentials.clientId());
    m_flow->setClientIdentifierSharedKey(m_credentials.clientSecret());
    m_flow->setReplyHandler(replyHandler);

    // Google only issues a refresh_token when access_type=offline is
    // requested; prompt=consent ensures we get one even on re-authorization.
    m_flow->setModifyParametersFunction([](QAbstractOAuth::Stage stage, QMultiMap<QString, QVariant> *params) {
        if (stage == QAbstractOAuth::Stage::RequestingAuthorization) {
            params->insert(QStringLiteral("access_type"), QStringLiteral("offline"));
            params->insert(QStringLiteral("prompt"), QStringLiteral("consent"));
        }
    });

    connect(m_flow, &QOAuth2AuthorizationCodeFlow::authorizeWithBrowser, this, [](const QUrl &url) {
        QDesktopServices::openUrl(url);
    });

    connect(m_flow, &QAbstractOAuth::granted, this, [this]() {
        if (!m_flow->refreshToken().isEmpty()) {
            m_tokenStore.saveRefreshToken(m_flow->refreshToken());
        }
        setStatus(QStringLiteral("signed_in"));
        setSignedIn(true);
    });

    connect(m_flow,
            &QAbstractOAuth2::serverReportedErrorOccurred,
            this,
            [this](const QString &error, const QString &description, const QUrl &) {
                const QString message = description.isEmpty() ? error : description;
                setStatus(QStringLiteral("sign_in_failed"), message);
                setSignedIn(false);
                emit signInFailed(message);
            });
}

QString GoogleAuthenticator::accessToken() const
{
    return m_flow ? m_flow->token() : QString();
}

void GoogleAuthenticator::trySilentSignIn()
{
    if (!m_credentials.isValid()) {
        setStatus(QStringLiteral("credentials_error"), m_credentials.errorString());
        return;
    }

    m_tokenStore.readRefreshToken([this](const QString &refreshToken) {
        if (refreshToken.isEmpty()) {
            setStatus(QStringLiteral("not_signed_in"));
            return;
        }
        setStatus(QStringLiteral("signing_in"));
        m_flow->setRefreshToken(refreshToken);
        m_flow->refreshTokens();
    });
}

void GoogleAuthenticator::startSignIn()
{
    if (!m_credentials.isValid()) {
        emit signInFailed(m_credentials.errorString());
        return;
    }
    setStatus(QStringLiteral("opening_browser"));
    m_flow->grant();
}

void GoogleAuthenticator::signOut()
{
    m_tokenStore.clear();
    m_flow->setToken(QString());
    m_flow->setRefreshToken(QString());
    setSignedIn(false);
    setStatus(QStringLiteral("not_signed_in"));
}

void GoogleAuthenticator::setSignedIn(bool signedIn)
{
    if (m_signedIn == signedIn)
        return;
    m_signedIn = signedIn;
    emit signedInChanged();
}

void GoogleAuthenticator::setStatus(const QString &key, const QString &detail)
{
    if (m_statusKey == key && m_statusDetail == detail)
        return;
    m_statusKey = key;
    m_statusDetail = detail;
    emit statusChanged();
}

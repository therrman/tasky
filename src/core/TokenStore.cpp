#include "TokenStore.h"

#include <qt6keychain/keychain.h>

TokenStore::TokenStore(QObject *parent)
    : QObject(parent)
{
}

void TokenStore::readRefreshToken(std::function<void(const QString &)> callback)
{
    auto *job = new QKeychain::ReadPasswordJob(kService, this);
    job->setKey(kKey);
    connect(job, &QKeychain::ReadPasswordJob::finished, this, [callback](QKeychain::Job *job) {
        auto *readJob = qobject_cast<QKeychain::ReadPasswordJob *>(job);
        if (readJob->error() == QKeychain::NoError) {
            callback(readJob->textData());
        } else {
            callback(QString());
        }
        job->deleteLater();
    });
    job->start();
}

void TokenStore::saveRefreshToken(const QString &refreshToken)
{
    auto *job = new QKeychain::WritePasswordJob(kService, this);
    job->setKey(kKey);
    job->setTextData(refreshToken);
    connect(job, &QKeychain::WritePasswordJob::finished, job, &QObject::deleteLater);
    job->start();
}

void TokenStore::clear()
{
    auto *job = new QKeychain::DeletePasswordJob(kService, this);
    job->setKey(kKey);
    connect(job, &QKeychain::DeletePasswordJob::finished, job, &QObject::deleteLater);
    job->start();
}

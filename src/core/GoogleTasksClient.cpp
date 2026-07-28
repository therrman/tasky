#include "GoogleTasksClient.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QUrlQuery>

#include "GoogleAuthenticator.h"

namespace {
constexpr auto kTaskListsUrl = "https://tasks.googleapis.com/tasks/v1/users/@me/lists";
constexpr auto kTasksUrlTemplate = "https://tasks.googleapis.com/tasks/v1/lists/%1/tasks";
}

GoogleTasksClient::GoogleTasksClient(GoogleAuthenticator *authenticator, QObject *parent)
    : QObject(parent)
    , m_authenticator(authenticator)
{
}

QNetworkRequest GoogleTasksClient::buildRequest(const QUrl &url) const
{
    QNetworkRequest request(url);
    request.setRawHeader("Authorization", "Bearer " + m_authenticator->accessToken().toUtf8());
    return request;
}

void GoogleTasksClient::beginRequest()
{
    if (++m_pendingRequests == 1)
        emit busyChanged();
}

void GoogleTasksClient::endRequest()
{
    if (--m_pendingRequests == 0)
        emit busyChanged();
}

void GoogleTasksClient::fetchTaskLists()
{
    fetchTaskListsPage(QString(), {});
}

void GoogleTasksClient::fetchTaskListsPage(const QString &pageToken, QVariantList accumulated)
{
    QUrl url(kTaskListsUrl);
    QUrlQuery query;
    query.addQueryItem("maxResults", "100");
    if (!pageToken.isEmpty())
        query.addQueryItem("pageToken", pageToken);
    url.setQuery(query);

    beginRequest();
    QNetworkReply *reply = m_network.get(buildRequest(url));
    connect(reply, &QNetworkReply::finished, this, [this, reply, accumulated]() mutable {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit requestFailed(reply->errorString());
            return;
        }

        const QJsonObject obj = QJsonDocument::fromJson(reply->readAll()).object();
        for (const QJsonValue &value : obj.value("items").toArray()) {
            const QJsonObject item = value.toObject();
            accumulated.append(QVariantMap{
                {"id", item.value("id").toString()},
                {"title", item.value("title").toString()},
            });
        }

        const QString nextPageToken = obj.value("nextPageToken").toString();
        if (!nextPageToken.isEmpty()) {
            fetchTaskListsPage(nextPageToken, accumulated);
        } else {
            emit taskListsReady(accumulated);
        }
    });
}

void GoogleTasksClient::fetchTasks(const QString &taskListId)
{
    fetchTasksPage(taskListId, QString(), {}, [this, taskListId](const QVariantList &tasks) {
        emit tasksReady(taskListId, tasks);
    });
}

void GoogleTasksClient::fetchAllTasks(const QStringList &taskListIds)
{
    if (taskListIds.isEmpty()) {
        emit allTasksReady({});
        return;
    }

    auto remaining = std::make_shared<int>(taskListIds.size());
    auto collected = std::make_shared<QVariantList>();

    for (const QString &taskListId : taskListIds) {
        fetchTasksPage(taskListId, QString(), {}, [this, collected, remaining](const QVariantList &tasks) {
            collected->append(tasks);
            if (--(*remaining) == 0)
                emit allTasksReady(*collected);
        });
    }
}

void GoogleTasksClient::setTaskStatus(const QString &taskListId, const QString &taskId, bool completed)
{
    QJsonObject body;
    body["status"] = completed ? QStringLiteral("completed") : QStringLiteral("needsAction");
    if (!completed)
        body["completed"] = QJsonValue();
    patchTask(taskListId, taskId, body);
}

void GoogleTasksClient::updateTask(const QString &taskListId, const QString &taskId, const QString &title,
                                    const QString &notes, const QString &due)
{
    QJsonObject body;
    body["title"] = title;
    body["notes"] = notes;
    body["due"] = due.isEmpty() ? QJsonValue() : QJsonValue(due);
    patchTask(taskListId, taskId, body);
}

void GoogleTasksClient::createTask(const QString &taskListId, const QString &title, const QString &notes,
                                    const QString &due, const QString &status)
{
    QJsonObject body;
    body["title"] = title;
    body["notes"] = notes;
    if (!due.isEmpty())
        body["due"] = due;
    if (status == QStringLiteral("completed"))
        body["status"] = status;

    const QUrl url(QString(kTasksUrlTemplate).arg(taskListId));
    QNetworkRequest request = buildRequest(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    beginRequest();
    QNetworkReply *reply = m_network.post(request, QJsonDocument(body).toJson());
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit taskSaveFailed(QString(), reply->errorString());
            return;
        }
        const QJsonObject obj = QJsonDocument::fromJson(reply->readAll()).object();
        emit taskSaveSucceeded(obj.value("id").toString());
    });
}

void GoogleTasksClient::deleteTask(const QString &taskListId, const QString &taskId)
{
    const QUrl url(QString("https://tasks.googleapis.com/tasks/v1/lists/%1/tasks/%2").arg(taskListId, taskId));
    beginRequest();
    QNetworkReply *reply = m_network.deleteResource(buildRequest(url));
    connect(reply, &QNetworkReply::finished, this, [this, reply, taskId]() {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit taskSaveFailed(taskId, reply->errorString());
            return;
        }
        emit taskSaveSucceeded(taskId);
    });
}

void GoogleTasksClient::createTaskList(const QString &title)
{
    QJsonObject body;
    body["title"] = title;

    QNetworkRequest request = buildRequest(QUrl(kTaskListsUrl));
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    beginRequest();
    QNetworkReply *reply = m_network.post(request, QJsonDocument(body).toJson());
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit taskListSaveFailed(reply->errorString());
            return;
        }
        emit taskListSaveSucceeded();
    });
}

void GoogleTasksClient::renameTaskList(const QString &taskListId, const QString &title)
{
    QJsonObject body;
    body["title"] = title;

    const QUrl url(QString("https://tasks.googleapis.com/tasks/v1/users/@me/lists/%1").arg(taskListId));
    QNetworkRequest request = buildRequest(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    beginRequest();
    QNetworkReply *reply = m_network.sendCustomRequest(request, "PATCH", QJsonDocument(body).toJson());
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit taskListSaveFailed(reply->errorString());
            return;
        }
        emit taskListSaveSucceeded();
    });
}

void GoogleTasksClient::deleteTaskList(const QString &taskListId)
{
    const QUrl url(QString("https://tasks.googleapis.com/tasks/v1/users/@me/lists/%1").arg(taskListId));
    beginRequest();
    QNetworkReply *reply = m_network.deleteResource(buildRequest(url));
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit taskListSaveFailed(reply->errorString());
            return;
        }
        emit taskListSaveSucceeded();
    });
}

void GoogleTasksClient::patchTask(const QString &taskListId, const QString &taskId, const QJsonObject &body)
{
    const QUrl url(QString("https://tasks.googleapis.com/tasks/v1/lists/%1/tasks/%2").arg(taskListId, taskId));
    QNetworkRequest request = buildRequest(url);
    request.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");

    beginRequest();
    QNetworkReply *reply = m_network.sendCustomRequest(request, "PATCH", QJsonDocument(body).toJson());
    connect(reply, &QNetworkReply::finished, this, [this, reply, taskId]() {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit taskSaveFailed(taskId, reply->errorString());
            return;
        }
        emit taskSaveSucceeded(taskId);
    });
}

void GoogleTasksClient::fetchTasksPage(const QString &taskListId, const QString &pageToken, QVariantList accumulated,
                                        const TasksCallback &onDone)
{
    QUrl url(QString(kTasksUrlTemplate).arg(taskListId));
    QUrlQuery query;
    query.addQueryItem("maxResults", "100");
    query.addQueryItem("showCompleted", "true");
    query.addQueryItem("showHidden", "true");
    if (!pageToken.isEmpty())
        query.addQueryItem("pageToken", pageToken);
    url.setQuery(query);

    beginRequest();
    QNetworkReply *reply = m_network.get(buildRequest(url));
    connect(reply, &QNetworkReply::finished, this, [this, reply, taskListId, accumulated, onDone]() mutable {
        reply->deleteLater();
        endRequest();
        if (reply->error() != QNetworkReply::NoError) {
            emit requestFailed(reply->errorString());
            return;
        }

        const QJsonObject obj = QJsonDocument::fromJson(reply->readAll()).object();
        for (const QJsonValue &value : obj.value("items").toArray()) {
            const QJsonObject item = value.toObject();
            accumulated.append(QVariantMap{
                {"id", item.value("id").toString()},
                {"title", item.value("title").toString()},
                {"notes", item.value("notes").toString()},
                {"due", item.value("due").toString()},
                {"status", item.value("status").toString()},
                {"listId", taskListId},
            });
        }

        const QString nextPageToken = obj.value("nextPageToken").toString();
        if (!nextPageToken.isEmpty()) {
            fetchTasksPage(taskListId, nextPageToken, accumulated, onDone);
        } else {
            onDone(accumulated);
        }
    });
}

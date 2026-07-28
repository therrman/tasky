#pragma once

#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkRequest>
#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QVariantList>
#include <functional>
#include <memory>

class GoogleAuthenticator;

// Client for the Google Tasks API v1 (tasks.googleapis.com): reads task
// lists/tasks, and writes status/title/notes/due changes back.
class GoogleTasksClient : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ isBusy NOTIFY busyChanged)

public:
    explicit GoogleTasksClient(GoogleAuthenticator *authenticator, QObject *parent = nullptr);

    bool isBusy() const { return m_pendingRequests > 0; }

    Q_INVOKABLE void fetchTaskLists();
    Q_INVOKABLE void fetchTasks(const QString &taskListId);

    // Fetches the tasks of every list in taskListIds and emits allTasksReady()
    // once with the combined result, for the cross-list smart filters.
    Q_INVOKABLE void fetchAllTasks(const QStringList &taskListIds);

    Q_INVOKABLE void setTaskStatus(const QString &taskListId, const QString &taskId, bool completed);
    Q_INVOKABLE void updateTask(const QString &taskListId, const QString &taskId, const QString &title,
                                 const QString &notes, const QString &due);
    Q_INVOKABLE void createTask(const QString &taskListId, const QString &title, const QString &notes,
                                 const QString &due, const QString &status = QStringLiteral("needsAction"));
    Q_INVOKABLE void deleteTask(const QString &taskListId, const QString &taskId);

    Q_INVOKABLE void createTaskList(const QString &title);
    Q_INVOKABLE void renameTaskList(const QString &taskListId, const QString &title);
    Q_INVOKABLE void deleteTaskList(const QString &taskListId);

signals:
    void taskListsReady(const QVariantList &taskLists);
    void tasksReady(const QString &taskListId, const QVariantList &tasks);
    void allTasksReady(const QVariantList &tasks);
    void requestFailed(const QString &message);

    void taskSaveSucceeded(const QString &taskId);
    void taskSaveFailed(const QString &taskId, const QString &message);

    void taskListSaveSucceeded();
    void taskListSaveFailed(const QString &message);

    void busyChanged();

private:
    using TasksCallback = std::function<void(const QVariantList &)>;

    void fetchTaskListsPage(const QString &pageToken, QVariantList accumulated);
    void fetchTasksPage(const QString &taskListId, const QString &pageToken, QVariantList accumulated,
                         const TasksCallback &onDone);
    void patchTask(const QString &taskListId, const QString &taskId, const QJsonObject &body);
    QNetworkRequest buildRequest(const QUrl &url) const;
    void beginRequest();
    void endRequest();

    GoogleAuthenticator *m_authenticator = nullptr;
    QNetworkAccessManager m_network;
    int m_pendingRequests = 0;
};

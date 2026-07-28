#include <QDebug>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#include "core/Credentials.h"
#include "core/GoogleAuthenticator.h"
#include "core/GoogleTasksClient.h"
#include "core/TaskListModel.h"
#include "core/TaskModel.h"
#include "core/TranslationManager.h"
#include "platform/DockBadgeController.h"

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    app.setApplicationName("Tasky");
    app.setOrganizationName("Tasky");

    Credentials credentials = Credentials::loadFromDefaultLocation();

    GoogleAuthenticator authenticator(credentials);
    GoogleTasksClient tasksClient(&authenticator);
    TaskListModel taskListModel;
    TaskModel taskModel;
    DockBadgeController dockBadge;

    QQmlApplicationEngine engine;
    TranslationManager translationManager(&engine);

    QQmlContext *context = engine.rootContext();
    context->setContextProperty("translationManager", &translationManager);
    context->setContextProperty("authenticator", &authenticator);
    context->setContextProperty("tasksClient", &tasksClient);
    context->setContextProperty("taskListModel", &taskListModel);
    context->setContextProperty("taskModel", &taskModel);
    context->setContextProperty("dockBadge", &dockBadge);
    context->setContextProperty("allTasksRaw", QVariantList());
    context->setContextProperty("listTasksRaw", QVariantList());

    QObject::connect(&authenticator, &GoogleAuthenticator::signedInChanged, &app, [&]() {
        if (authenticator.isSignedIn())
            tasksClient.fetchTaskLists();
    });

    QObject::connect(&tasksClient, &GoogleTasksClient::taskListsReady, &app, [&, context](const QVariantList &lists) {
        taskListModel.setTaskLists(lists);

        QStringList ids;
        for (const QVariant &list : lists)
            ids << list.toMap().value("id").toString();
        tasksClient.fetchAllTasks(ids);
    });

    QObject::connect(&tasksClient, &GoogleTasksClient::tasksReady, &app,
                      [context](const QString &, const QVariantList &tasks) {
                          context->setContextProperty("listTasksRaw", tasks);
                      });

    QObject::connect(&tasksClient, &GoogleTasksClient::allTasksReady, &app,
                      [context](const QVariantList &tasks) { context->setContextProperty("allTasksRaw", tasks); });

    QObject::connect(&tasksClient, &GoogleTasksClient::requestFailed, &app,
                      [](const QString &message) { qWarning() << "Google Tasks API request failed:" << message; });

    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        []() { QCoreApplication::exit(-1); }, Qt::QueuedConnection);

    engine.loadFromModule("Tasky", "Main");

    authenticator.trySilentSignIn();

    return app.exec();
}

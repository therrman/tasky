#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QVariantMap>

class TaskModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        TitleRole,
        NotesRole,
        DueRole,
        StatusRole,
        ListIdRole,
    };

    explicit TaskModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE QVariantMap get(int row) const;

public slots:
    void setTasks(const QVariantList &tasks);

private:
    QVariantList m_tasks;
};

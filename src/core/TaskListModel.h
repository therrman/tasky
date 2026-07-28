#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QVariantMap>

class TaskListModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum Roles {
        IdRole = Qt::UserRole + 1,
        TitleRole,
    };

    explicit TaskListModel(QObject *parent = nullptr);

    Q_INVOKABLE int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE QVariantMap get(int row) const;

public slots:
    void setTaskLists(const QVariantList &taskLists);

private:
    QVariantList m_taskLists;
};

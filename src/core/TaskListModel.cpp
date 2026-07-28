#include "TaskListModel.h"

TaskListModel::TaskListModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int TaskListModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;
    return m_taskLists.size();
}

QVariant TaskListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_taskLists.size())
        return {};

    const QVariantMap item = m_taskLists.at(index.row()).toMap();
    switch (role) {
    case IdRole:
        return item.value("id");
    case TitleRole:
        return item.value("title");
    default:
        return {};
    }
}

QHash<int, QByteArray> TaskListModel::roleNames() const
{
    return {
        {IdRole, "id"},
        {TitleRole, "title"},
    };
}

QVariantMap TaskListModel::get(int row) const
{
    if (row < 0 || row >= m_taskLists.size())
        return {};
    return m_taskLists.at(row).toMap();
}

void TaskListModel::setTaskLists(const QVariantList &taskLists)
{
    beginResetModel();
    m_taskLists = taskLists;
    endResetModel();
}

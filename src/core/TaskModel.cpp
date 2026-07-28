#include "TaskModel.h"

#include <QSet>
#include <QStringList>

TaskModel::TaskModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int TaskModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;
    return m_tasks.size();
}

QVariant TaskModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_tasks.size())
        return {};

    const QVariantMap item = m_tasks.at(index.row()).toMap();
    switch (role) {
    case IdRole:
        return item.value("id");
    case TitleRole:
        return item.value("title");
    case NotesRole:
        return item.value("notes");
    case DueRole:
        return item.value("due");
    case StatusRole:
        return item.value("status");
    case ListIdRole:
        return item.value("listId");
    default:
        return {};
    }
}

QHash<int, QByteArray> TaskModel::roleNames() const
{
    return {
        {IdRole, "id"},
        {TitleRole, "title"},
        {NotesRole, "notes"},
        {DueRole, "due"},
        {StatusRole, "status"},
        {ListIdRole, "listId"},
    };
}

QVariantMap TaskModel::get(int row) const
{
    if (row < 0 || row >= m_tasks.size())
        return {};
    return m_tasks.at(row).toMap();
}

void TaskModel::setTasks(const QVariantList &tasks)
{
    // Applies the new list as a series of proper insert/remove/dataChanged
    // signals (instead of a blanket reset) so QML's ListView can animate
    // additions, removals, and reordering instead of hard-cutting to the
    // new state. Reordering is done as remove+insert of the moved row
    // rather than QAbstractItemModel::moveRow, which keeps the index
    // bookkeeping simple and safe at the cost of a fade instead of a slide.
    QStringList newOrder;
    newOrder.reserve(tasks.size());
    for (const QVariant &t : tasks)
        newOrder.append(t.toMap().value("id").toString());

    const QSet<QString> newIds(newOrder.cbegin(), newOrder.cend());

    for (int i = m_tasks.size() - 1; i >= 0; --i) {
        const QString id = m_tasks.at(i).toMap().value("id").toString();
        if (!newIds.contains(id)) {
            beginRemoveRows(QModelIndex(), i, i);
            m_tasks.removeAt(i);
            endRemoveRows();
        }
    }

    for (int target = 0; target < tasks.size(); ++target) {
        const QVariantMap newItem = tasks.at(target).toMap();
        const QString id = newItem.value("id").toString();

        if (target < m_tasks.size() && m_tasks.at(target).toMap().value("id").toString() == id) {
            if (m_tasks.at(target).toMap() != newItem) {
                m_tasks[target] = newItem;
                emit dataChanged(index(target), index(target));
            }
            continue;
        }

        int existingIndex = -1;
        for (int i = target + 1; i < m_tasks.size(); ++i) {
            if (m_tasks.at(i).toMap().value("id").toString() == id) {
                existingIndex = i;
                break;
            }
        }

        if (existingIndex != -1) {
            beginRemoveRows(QModelIndex(), existingIndex, existingIndex);
            m_tasks.removeAt(existingIndex);
            endRemoveRows();
        }

        beginInsertRows(QModelIndex(), target, target);
        m_tasks.insert(target, newItem);
        endInsertRows();
    }
}
